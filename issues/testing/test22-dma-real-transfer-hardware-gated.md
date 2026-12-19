# TEST-22 · DMA 真实搬运（hardware-gated）

| 项 | 值 |
| --- | --- |
| 模块 | test（v0-PH-67-R4） |
| 类型 | 测试缺口：只验了寄存器面 |
| 严重度 | Medium |
| 状态 | open |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：T22-S 用 Renode 做软件模拟；T22-H 仍归 HW-1，无板不伪造 |
| 处置证据 | **T22-S 通过（Renode 软件模拟，2026-12-07，见文末）；T22-H 已解冻（2026-12-19，USER 到货通知，D-50②）**——STM32F4 真板已接入，owner DEV 真板窗 12-19～24 随批执行 |

## T22-H 解冻（2026-12-19，D-50②）

- **触发**：D-33 约定的"STM32F4 到货 USER 通知"达成；板已接入。
- **执行**：DEV 按本卡硬件门口径跑真板 DMA 实传；烧录走 picotool 同款纪律（P0 七缺陷教训链：uf2 256 字节/块、直写 MSC 不用）；与 P1 Renode 线并行，不占 selfhost 单写者。
- **验收**：DMA 实传逐字节证据入卡 + g6 归位 verified。
- **真板一次性口径不变**：本批测完回冻结；后续再测届时 USER 提出。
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
--- /Users/samxx/dsh-ws/ct-lang/.temp/wt-t22s/test/hardware/t22s/expected.out	2026-12-07 17:11:04
+++ /Users/samxx/dsh-ws/ct-lang/.temp/wt-t22s/.temp/t22s/out/uart.txt	2026-12-07 17:13:54
@@ -1,3 +1,2 @@
 pre
-DMA
 post
--- uart bytes ---
0000000    p   r   e  \n   p   o   s   t  \n
0000011
--- renode tail ---
[10:13:48.3901] [INFO] sysbus: Loading block of 8 bytes length at 0x800046A.
[10:13:48.4231] [INFO] cpu: Guessing VectorTableOffset value to be 0x8000000.
[10:13:48.4271] [INFO] cpu: Setting initial values: PC = 0x800018B, SP = 0x20020000.
[10:13:48.4279] [INFO] stm32f4: Machine started.
[10:13:48.4396] [WARNING] rcc: Unhandled write to offset 0x4. Unhandled bits: [29] when writing value 0x7005410. Tags: RESERVED (0x0).
[10:13:48.4423] [WARNING] dma1: Unhandled write to offset 0xA0. Unhandled bits: [27] when writing value 0x8000410. Tags: RESERVED (0x4).
[10:13:56.5777] [INFO] stm32f4: Machine paused.
[10:13:56.5952] [INFO] stm32f4: Disposed.
```

这是软件模拟下的红：Renode 执行了 DMA 引擎，但方向位缺失使字节没有写进
`USART2_DR`，所以 `DMA` 缺失；不是真板失败。

## 处置（2026-12-07，DEV · T22-S 通过）

**结论：T22-S 通过；T22-H 保持 `deferred`/HW-1，未伪造真板证据。**

- 红证提交：`43828e941`（夹具，`S6CR` 缺 DIR）。
- 绿证提交：本提交（`test(hardware): T22-S 绿 …`）。
- 修复点：`test/baremetal-renode/dma.c` 的 `S6CR` 补 DIR（bit 6）；
  `dma_setup_tx()` 仍保持 EN=0（PH-67 寄存器契约不变），
  `dma_start_tx()` 是唯一置 EN 的地方，`dma_tx_busy()` 读 NDTR。
- 夹具：`test/hardware/t22s/` 的 `prog.ct` 先 `uart_puts("pre\n")`，
  DMA 搬固定 4 字节 `DMA\n`，NDTR 归零后 `uart_puts("post\n")`；
  `run.sh` 用 `cmp` 逐字节比对 `expected.out`，产物写 `.temp/t22s/`。

绿证（本机 macOS + podman 内的 Linux portable Renode 1.17.0；CI 用同一
Linux 版直接跑）：

```console
$ RENODE_MODE=podman RENODE_LINUX_DIR=… sh test/hardware/t22s/run.sh <ct-ast>
OK t22s (DMA1 Stream6 -> USART2, 13 bytes)
$ echo $?
0

$ od -c .temp/t22s/out/uart.txt
0000000    p   r   e  \n   D   M   A  \n   p   o   s   t  \n
0000015

$ grep -E 'dma1|Machine started' .temp/t22s/renode.log
[10:14:39.5477] [INFO] stm32f4: Machine started.
[10:14:39.5628] [WARNING] dma1: Unhandled write to offset 0xA0. Unhandled bits: [27] when writing value 0x8000450. Tags: RESERVED (0x4).
[10:14:47.6897] [INFO] stm32f4: Machine paused.

# 旧寄存器探针仍绿（EN 保持 0，不声称搬运）
$ sh test/ast/p67_dma.sh <ct-ast>
OK p67/dma (DMA1 Stream6 descriptor registers)
```

`dma1` 的 `bit 27` 警告正是平台把 CHSEL 标成 RESERVED：**T22-S 不能证明
通道复用正确**，这一点和真实 USART2 对端、TCIF、DMA 错误路径一起仍归
T22-H/HW-1；无板不写成已验证。

回归（同机，`RENODE_MODE=podman`）：

```console
$ bash selfhost/check-ast.sh
  ok    t22s_dma_uart (Renode: DMA1 Stream6 -> USART2 bytes)
== summary: 1846 passed, 0 failed, 6 skipped ==
```

CI 接线：`selfhost/check-ast.sh` 新增 `t22s_dma_uart`（0 绿 / 1 红 /
77 skip）；`.github/workflows/ci.yml` 的 `ubuntu-gcc`（Renode 已装）在
hard gates 后断言该行必须是 `ok`（skip 即失败），并用 `if: always()`
上传 `.temp/t22s/out/uart.txt`、`renode.log`、`ct.log`、`cc.log`。
本地无 Linux 版时按 `test/hardware/t22s/README.md` 用 podman 或 CI。

范围：版本保持 `1.3.4`；不改 C ABI、不改诊断文本、不手改 bootstrap。

## 处置（2026-12-16，D-103）

USER 已购 RP2040 Pico（H0 冻结为 REQ-HW-020 pilot 主板，[D-103](../../docs/decisions/D-103.md)）。
**T22-H 保持 `deferred`**：到货板非 STM32F4 等价板，`dma.c` 的 DMA1 Stream6 寄存器模型
无法在 RP2040 上原样验收——不移植 scope、不伪造证据。可选收口路径：补购 STM32F4
Discovery（约 ¥100～150）后按原夹具原样验收（触发条件 1 即满足）。REQ-HW-020 的
DMA 通道验收（P1）与 T22-H 相互独立：前者在 RP2040 HAL 上走 A1–A10，后者保持
STM32F4 原样口径。
