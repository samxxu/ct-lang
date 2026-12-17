# test/hardware/p1-rtos — REQ-HW-020 P1 RTOS 候选

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**Ct 的 `main` 能把 CPU 交给真实 FreeRTOS，两个任务经队列交换数据，
字节输出完全正确。**

D-32 要求 P1 覆盖「ISR + DMA 通道 + RTOS 候选」，三者经 Renode STM32 模型承载。
RTOS 这一项载体里本来就有（`test/baremetal-renode/freertos/`），但**它的 runner
在非 Linux 上直接 skip**（`skip: FreeRTOS probe needs Linux Renode (CI)`）——
macOS 本地从来没跑过这条。

本夹具用同一份 `prog.ct` / `prog.expected.out`，只是换成容器，让两个平台都能拿到证据。

## 不证明什么

抢占延迟、优先级反转、每任务栈余量——属 A3/A4/A7 范畴。

## 运行

```sh
sh test/hardware/p1-rtos/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip（缺内核、Renode 或 podman）
```

四道检查：emit → **FreeRTOS 内核 + 固件在 ARM 容器里零警告链接** →
Renode 跑出 UART → **输出与 `prog.expected.out` 逐字节相同**。

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-rtos/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   FreeRTOS + firmware link with no warnings
ok   the firmware ran under Renode
ok   UART output matches prog.expected.out byte for byte
p1rtos: OK                                                           rc=0
```

实际输出（两个任务 + 队列）：

```console
boot ok
q=1
q=2
q=3
done
```

## 红证

往 `prog.expected.out` 追加一行错内容：

```console
FAIL p1rtos: UART output differs from prog.expected.out                rc=1
```

## 两个实现注意

**FreeRTOS 内核必须在 ARM 容器里编译**：宿主 `arm-none-eabi-gcc` 无 newlib，
内核的 `#include <stdlib.h>` 直接失败。容器 `wischner/gcc-arm-none-eabi` 里有。

**Renode 用 arm64 容器**：`.temp/renode-linux/renode` 是 aarch64 二进制。
构建用 amd64（ARM 工具链），运行用 arm64（Renode），两个容器各司其职。

## 依赖

| 项 | 路径 |
| --- | --- |
| FreeRTOS 内核 | `.temp/FreeRTOS-Kernel`（`FREERTOS_KERNEL` 可覆盖） |
| 载体夹具 | `test/baremetal-renode/freertos/` |
| Renode | `.temp/renode-linux/`（`RENODE_LINUX_DIR` 可覆盖） |
