# test/hardware/p1-nested — REQ-HW-020 P1 / A3 嵌套中断

> 中文 · P1 窗口 A3 的嵌套中断补充

## 这一层证明什么

**高优先级中断能抢占正在执行的低优先级中断。**

`SysTick` 保持复位后的默认高优先级，`WWDG` IRQ0 被设成低优先级 `0x80`。
主流程触发 IRQ0；低优先级 handler 自旋等待 `tick_count()` 变化，只有
**SysTick 在 handler 执行期间抢占它**，handler 才会返回并打印 `nest:done`。
如果模型不支持抢占，固件会停在 handler 里，运行在 `sleep 6` 后以缺字失败。

## 证据

```console
$ sh test/hardware/p1-nested/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the firmware cross-compiles for Cortex-M4
ok   the firmware ran under Renode
ok   SysTick preempted the low-priority IRQ (ticks 0 -> 1, low=1)
p1nest: OK                                                           rc=0
```

UART 原始行（`tick_count` 的绝对值可能随 Renode 调度时刻变化，判据只要求
`after > before`、`low=1`、`nested=1`）：

```text
nest:low=1
nest:before=0
nest:after=1
nest:nested=1
nest:done
```

## 载体改动

`test/baremetal-renode/startup.c` 给向量表 IRQ0 增加了一个弱别名
`WWDG_IRQHandler`（默认仍指向 `Default_Handler`）；本夹具用强定义覆盖。
这对其它夹具无影响。

## 不证明什么

- 中断延迟（A7，USER 2026-12-17 裁定延后）；
- DMA 与 ISR 的交互（当前 Renode 的 DMA 模型同步，见 `p1-dma`）；
- 嵌套下的栈高水位（栈机制见 `p1-stack`；嵌套栈水位尚未采样）。
