# test/hardware/p1-stack — REQ-HW-020 P1 栈高水位

> 中文 · A3「栈不越界」与 A5「栈用量可解释」的共同前置

## 这一层证明什么

**栈的峰值用量是测出来的，不是从「跑通了」推出来的。**

A3 要求栈不越界，A5 要求用量可解释。两者都不能靠「固件输出了正确字节」回答——
**栈溢出的固件照样能输出正确字节**，只是踩坏了别的东西。

## 做法

1. 在 `_ebss` 到 `_estack` 之间填已知图案（`0x5A5A5A5A`）；
2. 跑工作负载；
3. 从底部向上扫描，找到第一个**不再等于图案**的字——那是负载到达过的最低地址；
4. `_estack - 最低地址` 即高水位。

链接器符号 `_ebss` / `_estack` 留在 **C 侧**（`stackshim.c`），Ct 源码只管调
`stack_paint()` / `stack_used()`，不直接命名链接符号。

## 不证明什么

**最坏情况深度**：本用例的工作负载比真实固件浅。A3 的正式判据应在 P1 窗口里
用**真实负载**复用同一机制。中断嵌套、递归上限也不覆盖。

## 运行

```sh
sh test/hardware/p1-stack/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

五道检查：emit → 交叉编译零警告 → Renode 出 UART → **高水位 > 0** →
**高水位 < 75% of 128 KiB**。

## 绿证（2026-12-17）

```console
$ sh test/hardware/p1-stack/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the firmware cross-compiles with no warnings
ok   the firmware ran under Renode
ok   high-water mark recorded: 24 bytes
ok   the high-water mark is inside the budget (< 75% of 128 KiB)
p1stk: OK                                                            rc=0
```

## 两个判据都是真的（实测）

**`0` 判红**：如果 paint/scan 坏了会报 0——脚本把 `0` 判为**失败**，
而不是当成「不用栈」。这比不检查更严。

**测量会随负载变化**：往 `main` 加一个 `char big[256]`，高水位从 **24 → 324 字节**。
说明它测的是真实用量，不是常量。

```console
ok   high-water mark recorded: 324 bytes
```

## 上下文

`test/baremetal-renode/link.ld`：STM32F407，128 KiB SRAM（`0x20000000`），
`_estack = ORIGIN(RAM) + LENGTH(RAM)` = `0x20020000`。
