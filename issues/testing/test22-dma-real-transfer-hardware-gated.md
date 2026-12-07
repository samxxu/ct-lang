# TEST-22 · DMA 真实搬运（hardware-gated）

| 项 | 值 |
| --- | --- |
| 模块 | test（v0-PH-67-R4） |
| 类型 | 测试缺口：只验了寄存器面 |
| 严重度 | Medium |
| 状态 | deferred |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：T22-S 用 Renode 做软件模拟；T22-H 仍归 HW-1，无板不伪造 |
| 处置证据 | **deferred**（真板门控；触发：STM32F4 真板到位，或 REQ-HW-020 参考工程先落地；owner DEV） |
| 承诺出处 | [v0-PH-67 卡](../../docs/phases/v0-PH-67/card.md) R4 / E67-4 |

## 现状

`test/ast/p67_dma.sh` 只证明 DMA1 Stream6 的 PAR/M0AR/NDTR/CR 描述符写入与
回读一致（EN 保持 0，故意不触发搬运）。Renode 的 DMA 模型不保证真实数据流，
因此**没有**声称任何字节被搬走。

## 软件模拟可行性（2026-12-07）

Renode v1.17.0 的 STM32F4 平台包含 `DMA.STM32DMA`，会执行 memory→peripheral
的 `IssueCopy`，不是只读回寄存器。本机 PoC 已验证：

- 固件先 `dma_setup_tx("DMA\n", 4)`，再由测试启动函数写 `S6CR.DIR=1`（bit 6）
  和 `EN=1`；
- Renode 将 4 个字节写入 `USART2_DR`，UART 文件输出 `pre\nDMA\npost\n`。

因此可拆成两项：

| 编号 | 范围 | 能否在 v1.3.5 完成 |
| --- | --- | --- |
| T22-S | Renode 软件模拟：DMA 把固定字节搬到 USART2，比对 UART 输出 | ✅ 可以；不依赖真板 |
| T22-H | 真板：厂商 HAL + 真实 USART2 对端 + TCIF/错误路径 | ❌ 仍需 HW-1 真板 |

PoC 同时暴露一个真实缺陷：`dma.c` 的 `S6CR` 当前是
`(1<<4) | (1<<10) | (4<<25)`，其中 bit 4 是 TCIE、bit 10 是 MINC，
**DIR（bit 6）没有置 1**。真板一旦置 EN，方向会落到 peripheral→memory，
不会从内存搬到 USART2。T22-S 应先做一个红证（UART 收不到 `DMA`），再把
DIR 补进 `S6CR`，让软件模拟转绿。

Renode 不建模 CHSEL（平台把 bit 27 标为 RESERVED），所以 T22-S 不能证明
通道复用正确；这一层仍归 T22-H。

## 触发条件

拿到真实 STM32F4 板卡后：

1. 把 `dma_setup_tx` 的 EN 置 1，用 USART2_TX 发一段固定字节；
2. 串口侧对比收到内容；
3. 覆盖 DMA 传输完成中断（TCIF）与错误路径。

T22-H 在此之前保持 `deferred`，不并入任何"已验证"结论；T22-S 可按上方软件模拟路径独立完成。

## 处置（2026-11-22，REV/REQ）

**结论：`deferred`（真板门控）。** 验收要的是「字节真的被搬走」：EN 置 1、USART2_TX 发出固定
字节、串口侧比对、覆盖 TCIF 与错误路径。这需要真实 STM32F4 板卡加一个可观测的 USART2 对端；
Renode 的 DMA 模型不保证数据流，本机也没有真板，因此**不是本仓库能自证的**——按 §5.4 记
`deferred` 并写死触发条件，比长期挂 `open` 更准确（`open` 会让台账读成「随时可做」）。

- owner：DEV（测试线）；触发后由 REV 复核。
- 触发条件（任一即启动，先到先用）：
  1. **真板到位**：STM32F4 Discovery 或等价板 + 可编程 USART2 对端 + 厂商 HAL 能配
     DMA1 Stream6（即 [REQ-HW-020](../../docs/planning/hardware-readiness-requirements.md)
     的参考工程条件）；届时按下文「触发条件」三步落地，证据含串口原始字节与 TCIF 计数；
  2. **REQ-HW-020 参考工程先落地**：本条并入该工程的 E2E 用例，不再单列（届时转
     `superseded` 并指到参考工程的用例 id）。
- 在此之前：`test/ast/p67_dma.sh` 的寄存器面证据保持有效（EN 保持 0，只验 PAR/M0AR/NDTR/CR
  写入与回读，**不声称任何字节被搬走**），本条不并入任何「已验证」结论。

已核对的现状（离线可复核）：

```console
$ grep -n 'hardware-gated\|never claims bytes moved' test/ast/p67_dma.sh
4:# hardware-gated (registered separately), so this probe only checks the
5:# descriptor contract, never claims bytes moved.
$ grep -n 'CreateFileBackend' test/baremetal-renode/run.sh
105:        -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
119:        -e "sysbus.usart2 CreateFileBackend @/w/uart.txt" \
129:        -e "sysbus.usart2 CreateFileBackend @$work/out/uart.txt" \
```

三处 `CreateFileBackend` 都只把 **USART2** 写到文件，run.sh 里没有任何 DMA 数据流断言——
「DMA 真搬运」在这一层确实无从验证，defer 的边界即在此。

## 红证（2026-12-07，DEV · T22-S）

先落 `test/hardware/t22s/` 夹具与 `dma_start_tx()`，`dma.c` 的 `S6CR` 仍旧缺
DIR（bit 6）；置 EN 后 DMA 实际走 peripheral→memory，USART2 收不到 `DMA`：

- baseline: `1eadf6515`（本夹具提交的父提交，实现前）
- 命令: `RENODE_MODE=podman RENODE_LINUX_DIR=… sh test/hardware/t22s/run.sh <ct-ast>`
- 退出码: `1`

```console
FAIL t22s: the USART2 bytes differ from expected.out (mode=podman)
--- .../test/hardware/t22s/expected.out
+++ .../.temp/t22s/out/uart.txt
@@ -1,3 +1,2 @@
 pre
-DMA
 post
--- uart bytes ---
0000000    p   r   e  \n   p   o   s   t  \n
0000011
--- renode tail ---
[INFO] stm32f4: Machine started.
[WARNING] rcc: Unhandled write to offset 0x4. Unhandled bits: [29] when writing value 0x7005410. Tags: RESERVED (0x0).
[WARNING] dma1: Unhandled write to offset 0xA0. Unhandled bits: [27] when writing value 0x8000410. Tags: RESERVED (0x4).
[INFO] stm32f4: Machine paused.
[INFO] stm32f4: Disposed.
```

这是软件模拟下的红：Renode 执行了 DMA 引擎，但方向位缺失使字节没有写进
`USART2_DR`，所以 `DMA` 缺失；不是真板失败。
