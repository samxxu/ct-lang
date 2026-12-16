# test/hardware/p0 — REQ-HW-020 P0 工具链侧

> 中文 · REQ-HW-020 P0（[D-27](../../../docs/planning/task-dispatch-2026-12-13.md)）

## 这一层证明什么、不证明什么

**证明**：Ct 源经 `ct --emit-c` 产出的 C，能被**真实的 ARM 工具链**（`arm-none-eabi-gcc`
+ newlib + Pico SDK 的启动代码与链接脚本）完整编译并链接成 RP2040 镜像，且该镜像可转成
结构合法的 UF2。即编译器输出对一条它从未针对过的工具链是**可用的**。

**不证明**：固件在真板上跑出正确字节。那需要一次 BOOTSEL 烧录 + 串口抓取，见下面「板上一步」。

## 运行

```sh
sh test/hardware/p0/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip（无可用工具链）
```

四道检查：

1. `ct --emit-c` 能为 `uart.ct` 产出 C，且含 `pico/stdlib.h`；
2. 该 C 经 ARM 工具链编译链接，产出 `p0.bin`；
3. `p0.bin` 转成**结构合法**的 RP2040 UF2（魔数、块数、family id、地址、尾魔数逐项校验）；
4. `expected.out` 已固定（5 行）。

## 工具链

Homebrew 的 `arm-none-eabi-gcc` **不含 newlib**，链接会报 `cannot find -lc`。
按 AGENTS §8.3，验证用的工具链跑在 Podman 容器里：

```sh
podman pull --platform linux/amd64 docker.io/wischner/gcc-arm-none-eabi
```

容器内是 `arm-none-eabi-gcc 10.3.1` + newlib + cmake。`PICO_NO_PICOTOOL=1` 跳过
picotool（它只是 `picotool info` / `picotool uf2` 用；本夹具自行打包 UF2）。

`P0_MODE=host` 只在宿主工具链带 newlib 时可用；`P0_MODE=podman` 强制用容器。

## UF2 由本夹具自行打包

容器镜像不含 picotool，所以 `uf2.py` 把 ELF 转出的 `p0.bin` 打成 UF2。
打包不是「尽力而为」：`uf2.py` 写完会**回读并逐块校验**（16 个头部字段 + 尾魔数 +
无尾随字节），任何一处不符即失败——坏镜像在这里红，而不是在板上。

## 板上一步（USER，一次）

```sh
# 1. 按住 BOOTSEL 插入板子，拖入 run.sh 打印的 p0.uf2 路径
# 2. 拔插一次（不按 BOOTSEL）——UF2 烧完不会自动重启，
#    不拔插固件不跑，串口设备也不会出现
# 3. 抓串口（拔插后设备才在，开机 5 行随即输出，需立刻 cat）：
cat /dev/cu.usbmodem* > test/hardware/p0/uart.raw
# 4. 复跑夹具：证据在时自动比对
sh test/hardware/p0/run.sh <ct-ast>
```

> **必须拔插一次**（D-29）：BOOTSEL 拖文件后板子停在 bootloader，不会自动跳回固件。
> 不拔插则 `/dev/cu.usbmodem*` 不出现、`cat` 抓不到任何字节。

`run.sh` 对 `uart.raw` 有三态：

| 证据 | 结果 |
| --- | --- |
| 不存在 | `skip p0: no board evidence yet`（rc=0） |
| 与 `expected.out` 逐字节相同 | `p0: board verified`（rc=0） |
| 不同 | `FAIL`，打印 `diff` 与 **`od -c`**（rc=1） |

`uart.raw` **入库**（它是 P0 的证据物）。累计上板次数按 D-28 ≤3 次。

## 固件做了什么

`uart.ct` 是一个三态状态机（`Idle → Armed → Fired → Idle`），每步打印一行，共 5 行：

```text
p0:boot
p0:arm
p0:fire
p0:reset
p0:done
```

选状态机而非「hello world」，是因为它让每行都由**不同的控制流分支**产生：
任何一处 lowering 走错，字节序列就对不上，而不仅是少打印一行。

- 夹具：DEV（2026-12-17，本会话席位）

## D-29 已闭合：USB CDC 缺口修复

**背景**：D-29（planning 线预检）打回——旧固件只有 `pico_enable_stdio_uart`，
ELF 零 USB 符号，而板上步骤用 `cat /dev/cu.usbmodem*`：照烧会浪费 D-28 上板预算的一次。
该打回正确。

**三层根因**（缺一不可，逐层查出）：

| # | 层 | 现象 | 解决 |
| --- | --- | --- | --- |
| 1 | pico-sdk 环境 | `lib/tinyusb` submodule 未初始化 → `pico_stdio_usb` 目标不创建 | `git -C ~/pico-sdk submodule update --init lib/tinyusb` |
| 2 | CMake | 未启用 USB CDC | CMakeLists 加 `pico_enable_stdio_usb(p0 1)` |
| 3 | **固件源码** | 调的是 `stdio_uart_init()`（只起 UART），USB 驱动被 `--gc-sections` 回收 | 改为 `stdio_init_all()`（初始化所有已配置驱动） |

第 3 层是最隐蔽的：`pico_enable_stdio_usb` 只让**构建**包含 USB 代码，
而**运行**时是否初始化由固件自己决定。

**验证**（符号级，不是「能编译」）：

```console
# 修复前
$ arm-none-eabi-nm p0.elf | grep -c stdio_usb
0
# 修复后
$ arm-none-eabi-nm p0.elf | grep stdio_usb
T stdio_usb_init
T stdio_usb_in_chars
T stdio_usb_out_chars
...
```

`p0.bin` 8064 → **23084 字节**（TinyUSB 栈入列）。

**夹具已加断言防回归**：`run.sh` 现在 grep ELF 的 `T stdio_usb_init`；
缺失即 `FAIL p0: no stdio_usb_init in the ELF`（实测旧固件 rc=1、新固件 rc=0）。
CMake 标志对了但固件没调 `stdio_init_all()` 的情况，从此会被抓住。


**当前固件没有 USB CDC 接口。** `run.sh` 的 CMakeLists 只有
`pico_enable_stdio_uart(p0 1)`；ELF 实测 **USB 符号为 0**。而下面「板上一步」用的是
`cat /dev/cu.usbmodem*`——该设备不会出现，**照此烧录会浪费 D-28 上板预算的一次**。

[task-dispatch](../../../docs/planning/task-dispatch-2026-12-13.md) **D-29** 已打回，
要求 DEV 加 `pico_enable_stdio_usb(p0 1)` 并重跑四道检查。


**在闭合前，任何人不要烧录**（上板预算 ≤3 次，D-28）。
