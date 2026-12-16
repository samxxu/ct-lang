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
# 2. 抓串口：
cat /dev/cu.usbmodem* > test/hardware/p0/uart.raw
# 3. 复跑夹具：证据在时自动比对
sh test/hardware/p0/run.sh <ct-ast>
```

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

## ⛔ 暂停：D-29 打回未闭合前不要烧录

**当前固件没有 USB CDC 接口。** `run.sh` 的 CMakeLists 只有
`pico_enable_stdio_uart(p0 1)`；ELF 实测 **USB 符号为 0**。而下面「板上一步」用的是
`cat /dev/cu.usbmodem*`——该设备不会出现，**照此烧录会浪费 D-28 上板预算的一次**。

[task-dispatch](../../../docs/planning/task-dispatch-2026-12-13.md) **D-29** 已打回，
要求 DEV 加 `pico_enable_stdio_usb(p0 1)` 并重跑四道检查。

### DEV 进展（2026-12-17）：一行修复**未生效**，缺口仍在

按 D-29 加了 `pico_enable_stdio_usb(p0 1)` 后实测：

```console
$ arm-none-eabi-nm build_check/b/p0.elf | grep -ciE "stdio_usb|tud_"
0                       # 仍为 0
$ tr ' ' '\n' < CMakeFiles/p0.dir/link.txt | grep stdio
.../pico_stdio/stdio.c.o
.../pico_stdio_uart/stdio_uart.c.o     # 只有 uart，没有 stdio_usb
```

已排除的假设：

| 尝试 | 结果 |
| --- | --- |
| `pico_enable_stdio_usb` 置于 `target_link_libraries` **前** | USB 符号 0 |
| 置于**后** | USB 符号 0 |
| 加 `-DPICO_STDIO_USB=1` | USB 符号 0 |
| 显式 `target_link_libraries(p0 pico_stdlib pico_stdio_usb)` | 链接失败（`collect2`，未见 undefined reference，原因未定位） |

**SDK 侧事实**（`~/pico-sdk/src/rp2_common/pico_stdio/CMakeLists.txt`）：
`pico_enable_stdio_usb` 只是 `set_target_properties(... PICO_TARGET_STDIO_USB ...)`；
真正生效靠 `:67` 的生成器表达式 `$<IF:$<BOOL:$<TARGET_PROPERTY:PICO_TARGET_STDIO_USB>...>,pico_stdio_usb,>`
挂在 `pico_stdio` 的 **INTERFACE** 上。`PICO_STDIO_USB` 选项默认 **0**（`:4`）。

### 根因已定位：pico-sdk 的 `lib/tinyusb` submodule **未初始化**

`cmake --trace-expand` 显示属性**确实设上了**：

```text
pico_stdio/CMakeLists.txt(42):  set_target_properties(p0 PROPERTIES PICO_TARGET_STDIO_USB 1 )
```

但它没有传导，因为 `pico_stdio_usb` 目标**根本没被创建**——
`src/rp2_common/pico_stdio_usb/CMakeLists.txt:1` 的门是：

```cmake
if (TARGET tinyusb_device_unmarked)
    pico_add_library(pico_stdio_usb)
```

而 `tinyusb_device_unmarked` 只有在 TinyUSB submodule 完整时才建。实测：

```console
$ git -C ~/pico-sdk submodule status lib/tinyusb
-86ad6e56c1... lib/tinyusb        # 前导 '-' = 未初始化
$ ls ~/pico-sdk/lib/tinyusb/hw/bsp/rp2040
（不存在）
```

SDK 自己的 CMakeLists 也警告这条路：「TinyUSB submodule has been initialized, but does
not contain hw/bsp/rp2040; **USB support will be unavailable**」。

**因此**：问题**不在** `run.sh` 的 CMakeLists，也不在 `pico_enable_stdio_usb` 的写法——
在**本机的 pico-sdk 装得不完整**。换任何写法都不会有 USB 符号。

### 解除条件（需在本仓之外操作，DEV 无权限）

```sh
git -C ~/pico-sdk submodule update --init lib/tinyusb
```

本会话尝试该命令被沙箱拒绝（`~/pico-sdk` 不在工作区内）：

```text
fatal: could not open '/Users/samxx/pico-sdk/lib/tinyusb/.git' for writing: Operation not permitted
```

初始化后 `pico_stdio_usb` 才会被创建，`pico_enable_stdio_usb(p0 1)` 才能生效。
**在此之前 D-29 无法闭合，不要烧录。**

**在闭合前，任何人不要烧录**（上板预算 ≤3 次，D-28）。
