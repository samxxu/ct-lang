# TEST-22 · DMA 真实搬运（hardware-gated）

| 项 | 值 |
| --- | --- |
| 模块 | test（v0-PH-67-R4） |
| 类型 | 测试缺口：只验了寄存器面 |
| 严重度 | Medium |
| 状态 | verified |
| 窗口 | **真板窗 12-25～12-31，2026-12-25 收口（D-74）**；T22-S 已于 v1.3.5（2026-12-07）收口（Renode 软件模拟） |
| 处置证据 | **T22-S 通过（Renode 软件模拟，2026-12-07，见文末）；T22-H 回冻结（2026-12-19，USER 指令，D-52）→ 解冻（2026-12-24，D-71）→ **收口 verified（2026-12-25，D-74：32/32 逐字节 MATCH，见文末收口节）**** |

## T22-H 解冻与回冻（2026-12-19）

- **解冻**（D-50②）：STM32F4 真板到货接入，真板窗 12-19～24 开启。
- **尝试未通过**（2026-12-19）：真板测试反复不通过（USER 观察；细节日志未归档——若 USER 手头有串口/烧录日志可后续补进本节）。
- **回冻结**（USER 2026-12-19 指令"停止安排、跳过、回到之前状态"）：deferred 恢复，真板线清退；D-51 全局原则继续适用（不常规、不自动复测）。
- **再触发条件**：届时由 USER 显式提出，且建议附失败日志或换板/换环境方案再议；无新输入不重启。

## 解冻（2026-12-24，D-71，USER 提出）

**触发证据（2026-12-24 SWD 全链路验证）**：

- ST-Link V2 克隆到货：固件 `V2J48S35`、序列号 `AE5A5BB5…515F0`、USB 枚举正常（VID/PID `0x0483/0x374b`）
- SWD attach 成功：**STM32F401xB/C（chipid `0x423`）**，256 KiB flash + 64 KiB SRAM，16 KiB/页
- flash 可读：`0x08000000` 读出有效向量表（SP `0x20001ad0` / 复位向量 `0x080001ad`，12-19 旧实验固件，芯片未锁）
- 供电：ST-Link 3.3V 线供板（3320mV 稳定）；板载 USB 缺陷绕开——SWD 即冻结时等的替代通道
- 已知残留：NRST 未接（软复位 AIRCR 可用；建议补接以保留 under-reset 救援路径）

**DEV 执行方案（真板窗 12-25～12-31，队列首位：SH-195 收口后立即执行）**：

1. 现场取证：erase 前 dump 全 256 KiB 旧固件存档（`.temp/t22h/flash-dump.bin`）
2. 新夹具 `test/hardware/t22h/`：**F401CCU6 时钟初始化**（WeAct 板载 HSE 25 MHz，
   与 Renode F4Discovery 8 MHz 假设不同——RCC/PLL/USART 波特率须按 25 MHz 显式配，
   这是 12-19 真板失败的嫌疑面之一）；DMA1 Stream6 **CHSEL=4**（Renode 缺口，本卡补上；
   勘误：D-71 文案"CHSEL=6"系笔误，RM0368 实为 Stream6→Channel 4，寄存器回读确认）
   → USART2_TX（PA2）；`dma_start_tx()` 置 EN 发 `pre\nDMA\npost\n`（对齐 T22-S 口径）
3. 对端观测：PA2 → LA（fx2lafw + sigrok-cli，D-53② 验证伙伴仪器）捕获线上 UART 字节，
   `cmp` 逐字节比对 expected
4. TCIF 轮询置位计数 + TEIF 错误路径触发记录
5. 证据归档：LA 原始字节 dump + TCIF 计数 + 烧录/运行日志入卡；红→绿流程与 T22-S 同构
6. 不接入 CI（真板一次性，D-51 原则继续适用——解冻为一次性任务，非常设）

**验收**：

- A1：erase→烧录→运行全程经 SWD（日志）
- A2：LA 捕获 USART2 线上字节 == expected（逐字节 cmp）
- A3：TCIF 置位计数 + 错误路径触发记录
- A4：CHSEL=4 通道复用证据（Renode 无法证明的那层）
- A5：证据入本卡 → 状态 open→verified 一次性完成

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
     DMA1 Stream6（即 [REQ-HW-020](https://github.com/samxxu/ct-governance/blob/main/docs/planning/hardware-readiness-requirements.md)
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

USER 已购 RP2040 Pico（H0 冻结为 REQ-HW-020 pilot 主板，[D-103](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-103.md)）。
**T22-H 保持 `deferred`**：到货板非 STM32F4 等价板，`dma.c` 的 DMA1 Stream6 寄存器模型
无法在 RP2040 上原样验收——不移植 scope、不伪造证据。可选收口路径：补购 STM32F4
Discovery（约 ¥100～150）后按原夹具原样验收（触发条件 1 即满足）。REQ-HW-020 的
DMA 通道验收（P1）与 T22-H 相互独立：前者在 RP2040 HAL 上走 A1–A10，后者保持
STM32F4 原样口径。

## T22-H 执行进展（DEV，2026-12-25）

夹具 `test/hardware/t22h/`（`board/` F401CCU6 板级 + `prog.ct` + `run.sh` + `README.md`）落地；
真板经 SWD 在机：ST-Link V2（V2J48S35，chipid 0x423，3.32 V）+ fx2lafw LA。

已取证（原始产物 `.temp/t22h/`）：

- **A1（SWD 全程）**：旧固件 256 KiB dump `flash-dump.bin`（向量表 SP 0x20001ad0 / reset
  0x080001ad，与 D-71 记录一致）；`openocd program fw.bin 0x08000000 verify`
  → **Verified OK**；`reset run` 后测到 PC=0x080001d2（Reset_Handler 收尾），主流程跑到末尾。
  本机 st-flash 在此 clone 上 `write` 校验失败/`read` 有 16 字节偏移，改用 **openocd SWD**
  完成 dump/program/verify/reset（已写进 `run.sh`）。
- **时钟（真板修正 Renode 没有的两步）**：RCC 实测 HSE 25 MHz ready、PLL 锁（PLLCFGR M=25/N=336/P=4/Q=7/PLLSRC=HSE）、
  CFGR SWS=PLL、APB1/2 → **SYSCLK 84 MHz / APB1 42 MHz**。首次上板 84 MHz 取指即 HardFault：
  补 **FLASH_ACR=2 wait states**（先升 latency 再切 PLL）；DMA 不搬：补 **USART_CR3.DMAT**（bit7）。
- **A4（CHSEL）**：运行后寄存器回读 `S6CR=0x08000450` → **CHSEL=4**、DIR=1、MINC=1；
  `S6PAR=0x40004404`、`S6M0AR=0x60000000`（错误路径缓冲）、USART2 `BRR=0x16D`、`CR1=0x200C`、`CR3=0x80`。
  注：RM0368 中 USART2_TX 在 DMA1 **Stream6** 上是 **Channel 4（CHSEL=4）**；D-71 文案里的
  「CHSEL=6」应读作「Stream6 的 CHSEL」——夹具按 RM 用 4，寄存器回读确认。
- **A3**：正常传输 NDTR 归零（固件等待退出）；错误路径（M0AR 指未映射 FMC 址）
  实测 `DMA1_HISR=0x190000` → **TEIF6（bit19）=1**（并带 FEIF6/HTIF6）；TCIF6 由固件读后打印
  `TCIF=1`（字节待 A2 观测）。
- **A2（LA）**：4 s @2 MHz 捕获 LA 8 通道恒定高（无跳变）→ **PA2 尚未接到 LA 通道**；
  UART 字节比对待接线后执行：
  `T22H_LA_CHANNEL=Dx sh test/hardware/t22h/run.sh <ct-ast>`，
  期望 `expected.out` = `pre\nDMA\npost\nTCIF=1\nTEIF=1\ndone\n`。

状态维持 **open**：A2 待 PA2→LA 接线取证，A5 翻账待 A2 完成后一次性做。

## 收口（2026-12-25，D-74，USER 裁定"修完再收"）

**A2 完成（接线后三次上板，红→绿）**：

- R1/R2（修复前）：LA D0→A2 接线后解码 **31/32**——两轮**确定性**丢失 `pre\n` 的
  第 4 字节 `\n`，线上流水 `preDMA\npost\nTCIF=1\nTEIF=1\ndone\n`
- 定性：固件竞态——`uart_putc` 只等 TXE 即返回，`dma_start_tx` 置 EN 时 `\n` 仍在
  USART_DR，被 DMA 首字节 `D` 覆盖。Renode 时序模型不暴露此竞态（T22-S 绿、真板红
  两轮复现）——正是 D-51 保留真板一次性证据的兑现
- 修复（USER 指令"修完再收"）：`board.c` `uart_puts` 尾部补 TC（bit6）等待；
  同批修 run.sh 证据链两处：sigrok 通道绑定 `uart:rx=`→`uart:tx=`（绑定落空解不出字节），
  注释行过滤按 sigrok 0.5.2 实际格式 `uart-1: XX` 改为行尾 hex 匹配（原 `tx-data` 前缀过滤全丢）
- R3（修复后）：**32/32 逐字节 MATCH**——`pre\nDMA\npost\nTCIF=1\nTEIF=1\ndone\n`
  与 `expected.out` 完全一致；产物 `.temp/t22h/{la.sr,uart.txt,uart.bin,flash-dump.bin,fw.bin}`

**结论**：DMA→USART2 真板实传**可行**（CHSEL=4 寄存器回读实证）；A1～A5 全绿；
run.sh 端到端解码与手动验证同路径。**D-51 封存：真板证据会话结束，不再烧板**；
夹具与产物留存，不接 CI（一次性）。硬件线余量清零（仅 A7 ISR 延迟项挂 USER 触发）。
