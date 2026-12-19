# test/hardware/p1-isr — REQ-HW-020 P1 / A3 冒烟

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**SysTick 中断能被触发、主流程能看到它的效果、主流程没被卡死。**

载体复用 TEST-22-S 的 Renode STM32F4 模型（D-32：模拟器侧用 TEST-21/22-S 同款载体），
中断源是载体已有的 `SysTick_Handler`，**不需要新平台模型**。

## 不证明什么

- 中断延迟
- 嵌套中断下的栈余量（嵌套路径另见 `p1-nested`）
- DMA 与 ISR 的交互

这三项是 **A3/A4 正式内容**，在 12-22～01-08 的 P1 窗口做。本文只是「中断路径通」的冒烟。

## 运行

```sh
sh test/hardware/p1-isr/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip（无工具链或 Renode）
```

四道检查：

1. `ct build --freestanding --c-boundary=allow --emit-c` 产出 `prog.c`；
2. Cortex-M4 交叉编译**零警告**；
3. Renode 跑出 UART 输出；
4. **`isr:last > isr:first`**（ISR 确实跑了）且 `isr:done` 存在（主流程完成）。

## 红绿实测（2026-12-17，Renode 模拟器）

```console
$ sh test/hardware/p1-isr/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the firmware cross-compiles for Cortex-M4
ok   the firmware ran under Renode
ok   the ISR ran (ticks 0 -> 28) and the main flow completed
p1isr: OK                                                           rc=0
```

红证（注释掉 `systick_start`，中断永不启动）：

```console
FAIL p1isr: the tick count did not advance (first=0 last=0) -- ISR never ran   rc=1
```

## 两个实现注意

**工作目录必须在仓库内**（`.temp/p1-isr`）。Renode 容器只挂载 `$root`，
放在 `/tmp` 的 `mktemp` 目录容器看不见，`CreateFileBackend` 会**永久阻塞**
（本轮踩过一次，挂 10 分钟无输出）。

**不可以用 `--memory` 之外的方式限制**：Renode 需要写 `$work/home` 与 `$work/tmp`，
脚本已通过 `HOME` / `TMPDIR` 指过去。

## ISR 写法（REQ-HW-023 §2 的正例）

`prog.ct` 的 ISR 只做**一个 volatile 自增**，不分配、不释放、不阻塞：

```ct
void SysTick_Handler(void)
{
    g_ticks = g_ticks + 1;
}
```

这正是 [ISR/DMA/Cache 失效矩阵](../../../docs/isr-dma-cache-matrix.md) §2 三条硬规矩要求的形态。
