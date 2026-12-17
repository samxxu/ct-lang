# Pico（RP2040）硬件开发示范

> 中文 · 示范样例
>
> **适用对象**：用 Ct 写 RP2040 固件的开发者；想了解「Ct 生成的 C 如何进入厂商工具链」
> 的人。**不覆盖**：Ct 语言本身（见 [语言规范](language-spec.md)）、C 边界细则
> （见 [C Shim 契约](c-shim-contract.md)）。
>
> **本文件的全部内容来自一次真实的 P0 交付**
> （[test/hardware/p0](../test/hardware/p0/README.md)，2026-12-17，真板验收通过）。
> 每一步都踩过坑，下面记录的是**踩过之后的做法**，不是理想流程。

## 1 五层结构

一件 Pico 固件从 Ct 源码到板子上跑起来，要过五道关。**每一关都会失败，且失败方式不同**：

| # | 层 | 产出 | 典型失败 |
| --- | --- | --- | --- |
| 1 | Ct 源码 | `.ct` | 语法/类型错误 |
| 2 | `ct --emit-c` | `.c` | C 边界错误、缺 shim |
| 3 | ARM 工具链 | `.elf` / `.bin` | 缺 newlib、缺 SDK 外设 |
| 4 | UF2 打包 | `.uf2` | **块几何错误**（见 §5） |
| 5 | USB CDC / 烧录 | 串口字节 | **固件提前退出**（见 §6） |

**关键认知：第 3 层通过不代表第 4、5 层没问题。** 我们的 P0 在 `.bin` 生成成功后，
又花了四轮才让字节真正到达主机。

---

## 2 环境准备

### 2.1 ARM 工具链：必须是容器

Homebrew 的 `arm-none-eabi-gcc` **不含 newlib**，链接报
`cannot find -lc: No such file or directory`。按 AGENTS §8.3 用 Podman：

```sh
podman pull --platform linux/amd64 docker.io/wischner/gcc-arm-none-eabi
```

容器内是 `arm-none-eabi-gcc 10.3.1` + newlib + cmake，完整可用。

### 2.2 Pico SDK：子模块必须初始化

```console
$ git -C ~/pico-sdk submodule status lib/tinyusb
-86ad6e56c1... lib/tinyusb        # 前导 '-' = 未初始化
```

`lib/tinyusb` 是 **USB CDC 的前提**。未初始化时 `pico_stdio_usb` 目标**根本不会被创建**，
此时无论 CMakeLists 怎么写都不会有 USB 符号。修复：

```sh
git -C ~/pico-sdk submodule update --init lib/tinyusb
```

### 2.3 picotool：打包与烧录都用它

`picotool`（本项目实测 v2.3.1）同时负责**打包 UF2** 和**烧录**。
不要自己写打包器（见 §5）。

---

## 3 写固件

### 3.1 最小固件（Ct 源码）

```ct
#include "pico/stdio.h"
#include "pico/stdlib.h"
#include "pico/stdio_usb.h"
#include "hardware/gpio.h"

int main(void)
{
    int i;

    stdio_init_all();                 /* 不是 stdio_uart_init()，见 §6.1 */

    /* 等主机打开 CDC 端口，见 §6.3 */
    for (i = 0; i < 500 && !stdio_usb_connected(); i++) sleep_ms(10);

    gpio_init(PICO_DEFAULT_LED_PIN);
    gpio_set_dir(PICO_DEFAULT_LED_PIN, GPIO_OUT);
    stdio_puts("boot\n");

    for (;;) {                        /* 绝不 return，见 §6.1 */
        gpio_put(PICO_DEFAULT_LED_PIN, 1);
        sleep_ms(250);
        gpio_put(PICO_DEFAULT_LED_PIN, 0);
        sleep_ms(750);
    }
}
```

> **Ct 与 C 长得很像，但不是 C。** 这段是 `.ct` 源码：变量在块首声明（C99 之前的形态）、
> 没有隐式转换、`for (;;)` 是 Ct 的无限循环写法。上板前必须经 `ct --emit-c` 生成 `.c`
> 再交给 ARM 工具链——见 §4。手写的 C 不能直接替代 `.ct`，`uart.generated.c` 才是产物。
> **单文件模式不支持 `import`**，要抽成可复用单元须改走 `ct build` 多文件模式：

```text
ct build --c-boundary=allow --emit-c -I test/hardware/p0 test/hardware/p0/uart.ct -o <dir>/
```

> 产出 `uart.c` + `p0_logic.c` + `p0_logic.h` + `ct_runtime.{c,h}` 全部进厂商构建（漏
> `ct_runtime.c` 会 `undefined reference`）；板端与主机侧跑**同一份状态机**，不会漂移。

### 3.2 三个必写项

| 项 | 写法 | 不做会怎样 |
| --- | --- | --- |
| 初始化 | `stdio_init_all()` | 只起 UART，**USB CDC 从不启动** |
| 等连接 | `stdio_usb_connected()` 轮询 | 启动瞬间的输出**被丢弃** |
| 别返回 | `for (;;)` | 进程退出 → **TinyUSB 停摆 → 设备消失** |

这三条都不是风格问题，是本项目实际踩到并修掉的缺陷。

---

## 4 构建

### 4.1 CMakeLists

```cmake
cmake_minimum_required(VERSION 3.13)
include($ENV{PICO_SDK_PATH}/external/pico_sdk_import.cmake)
project(fw C CXX ASM)
set(CMAKE_C_STANDARD 11)
pico_sdk_init()

add_executable(fw uart.c)
target_link_libraries(fw pico_stdlib)
pico_enable_stdio_uart(fw 1)
pico_enable_stdio_usb(fw 1)        # 缺这行就没有 USB CDC
```

### 4.2 容器内构建

```sh
podman run --rm --platform linux/amd64 \
  -v "$PWD:/w" -v "$HOME/pico-sdk:/pico-sdk:ro" -w /w \
  -e PICO_SDK_PATH=/pico-sdk docker.io/wischner/gcc-arm-none-eabi \
  sh -c 'cmake -S . -B build -DPICO_BOARD=pico -DPICO_NO_PICOTOOL=1 &&
         cmake --build build -j2 &&
         arm-none-eabi-objcopy -O binary build/fw.elf fw.bin'
```

`PICO_NO_PICOTOOL=1` 跳过可选的宿主工具（它在容器里会 OOM）；`-j2` 而不是 `-j4`，
否则 `cc1plus` 被 OOM kill。

### 4.3 必做的符号检查

**构建成功不等于功能存在。** 必须查 ELF：

```console
$ arm-none-eabi-nm build/fw.elf | grep stdio_usb
00000000 T stdio_usb_init
```

没有 `stdio_usb_init` 就说明 CDC 没进去——此时烧上去，`/dev/cu.usbmodem*` 不会出现。

---

## 5 打包 UF2：不要自己写

我们手写了两次 UF2 打包器，**两次都错**：

| 版本 | 块长 | 结果 |
| --- | --- | --- |
| 第一次 | 292 字节（32+256+4） | bootrom 静默拒收 |
| 第二次 | 512 字节但 payload 476 | bootrom 静默拒收 |
| **正解** | **512 字节 = 32 头 + 256 载荷 + 4 尾 + 220 填充** | picotool 产出 |

**第二次的错误尤其值得记**：校验函数复用了同一个错误常量，所以「结构合法」的绿是
**自己验证自己**。这是 docstring 里刚警告过的失败模式，换个常数又犯了一遍。

正确做法只有一个：

```sh
picotool uf2 convert fw.bin fw.uf2 --family rp2040
```

若要自己校验，判据必须**独立于生成器**：块 512 字节、payload 256、地址
`0x10000000 + i*256`、family `0xE48BFF56`、尾魔数 `0x0AB16F30`。

---

## 6 烧录与取数

### 6.1 用 picotool，不要拖 MSC

macOS 的 fskit 挂载 + 缓存让 `cp` / `sync` / 强制卸载**都不可靠**——
两次拖拽实际未写入 flash（`picotool info` 显示 `Program Information: none`）。

```sh
picotool reboot -f -u            # 强制进 BOOTSEL
picotool load fw.uf2 -fx         # 强制加载并执行
```

若板子无响应，**按住 BOOTSEL 再插 USB**——这是芯片硬件行为，不依赖固件。

### 6.2 抓串口

固件等连接后才输出，所以先挂读取再重启：

```sh
cat /dev/cu.usbmodem* > board.raw &
picotool reboot -f
```

**注意**：CDC 设备在重启时会断开重连，单个 `cat` 的句柄会失效。要跨重启抓取，
需要循环重开端口。

### 6.3 真板换行是 `\r\n\r\n`

实测（`od -c`）：

```text
p 0 : b o o t \r \n \r \n
```

固件写 `\n`，stdio 的 CRLF 转换把它展开成 `\r\n`，`puts` 自身再加一次。
**期望文件要按实测形态固定**，不要把真板输出改造成以为的样子。

---

## 7 降低上板依赖：主机侧等价验证

Renode **没有 RP2040 平台**（64 个板级模型里没有，也没有 USB 控制器），
所以「用模拟器回归固件」这条路当前不通。

替代方案：**把不依赖硬件的逻辑抽出来，在主机上跑**。

逻辑放在 `.h.ct` 单元里，不含任何 SDK 头：

```ct
pub struct Machine {
    int phase;
    int ticks;
}

/* Idle -> Armed -> Fired -> Idle。返回转移后的相位。 */
pub int machine_step(Machine *m)
{
    if (m->phase == 0) {
        m->phase = 1;
    } else if (m->phase == 1) {
        m->phase = 2;
    } else {
        m->phase = 0;
    }
    m->ticks = m->ticks + 1;
    return m->phase;
}

/* 转移要打印的那一行。与 LED 电平同源，两者不会各自漂移。 */
pub char *transition_label(int phase)
{
    if (phase == 1) return "p0:arm";
    if (phase == 2) return "p0:fire";
    return "p0:reset";
}
```

主机侧用 `ct build` 编译同一份逻辑并比对输出：

```sh
ct build -I . host_check.ct -o bin && ./bin > got.txt
diff host_check_expected.out got.txt
```

**能证明**：状态机、分支、标签、计数，以及 lowering 这些的整条编译路径。
**不能证明**：USB 传输本身——那只能靠真板，但**只需一次性验证**，不必每轮上板。

本仓实现见 [host_check.sh](../test/hardware/p0/host_check.sh)，
`run.sh` 每次先跑它，通过了才编译 ARM。

## 8 检查清单

提交前逐条确认：

- [ ] `stdio_init_all()`（不是 `stdio_uart_init`）
- [ ] 输出前轮询 `stdio_usb_connected()`
- [ ] `main` 以 `for (;;)` 结尾，不返回
- [ ] CMakeLists 有 `pico_enable_stdio_usb(fw 1)`
- [ ] `lib/tinyusb` 子模块已初始化
- [ ] ELF 里有 `stdio_usb_init`（`nm` 查）
- [ ] UF2 用 `picotool uf2 convert` 生成，payload 256
- [ ] 烧录用 `picotool load -fx`，不用拖 MSC
- [ ] 期望输出按真板实测形态（`\r\n\r\n`）固定
- [ ] 硬件无关逻辑有主机侧检查

---

## 9 参考实现

[test/hardware/p0](../test/hardware/p0/README.md)：`uart.ct` / `p0_logic.h.ct`（源码）·
`*.generated.c`（入库产物）· `host_check.*` · `run.sh` · `uart.raw`。
文档：DEV（2026-12-17，基于 P0 真板交付的实际经验）
