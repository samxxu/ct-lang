# test/hardware/p1-dma — REQ-HW-020 P1 / A4 冒烟

> 中文 · P1 模拟器侧的前置验证（12-22～01-08 窗口正式开展）

## 这一层证明什么

**DMA 流能跑完，且 payload 每个字节都到了 USART2。**

载体复用 TEST-22-S 的 DMA1 Stream6 → USART2_TX 模型，不需要新平台模型。

## 不证明什么

A4 的正式内容是「buffer 生命周期、对齐、缓存维护、关闭竞争无 UAF/越界」，
本用例只钉住其中最小的一条：**等 `dma_tx_busy()` 清零再离开作用域**，
并证明传输真的发生。其余在 P1 窗口做。

## 运行

```sh
sh test/hardware/p1-dma/run.sh <ct-ast>
# 0 绿 / 1 红 / 77 skip
```

四道检查：emit → 交叉编译零警告 → Renode 跑出 UART → `dma:boot`/`dma:done` 齐、
无 `dma:timeout`、**payload 完整出现在 USART2**。

## 红绿实测（2026-12-17，Renode）

```console
$ sh test/hardware/p1-dma/run.sh <ct-ast>
ok   ct build --freestanding emitted prog.c
ok   the firmware cross-compiles for Cortex-M4
ok   the firmware ran under Renode
ok   the transfer completed after 0 busy-poll(s); payload ABCD arrived
p1dma: OK                                                            rc=0
```

红证（`dma_start_tx` 不执行）：

```console
FAIL p1dma: missing dma:done in the UART output                        rc=1
```

## 一个已澄清的误判（2026-12-17 复盘）

**先说结论：不存在丢字节。** 曾被记为「栈数组当 DMA 源会丢最后一个字节」，
那是**我的检查写错了**，不是载体或固件的问题。

| 时点 | 判断 | 依据 |
| --- | --- | --- |
| 首次实测 | 「`ABC` 到了，`D` 丢了」 | `grep '^ABCD$'` 未匹配 |
| 复盘实测 | **`ABCD\n` 4 字节全到** | `od -c` 显示 `A B C D \n` |

原因：payload 写在数据流中间，`ABCD` 后面**没有独立换行**，
紧跟的是 `dma:waited=0`。锚定式 `^ABCD$` 要求整行只有 `ABCD`，永远匹配不上。

**已修**：判据改为子串匹配 `grep -q 'ABCD'`。

**教训**：用 `grep '^...$'` 断言一段**嵌在流中间**的输出，是错的。
凡是要证明字节到达，应当看 `od -c` 的原始字节，而不是正则的行边界。

## 与 TEST-22-S 的关系

TEST-22-S 验证「DMA 通道指向 USART2 且方向正确」（DIR 位）；
本用例验证「传输完成后 payload 完整」。两者互补，不重复。
