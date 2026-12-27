判决：条件通过（C′）——采 C 的 D4a/D4b 分层方向，但 A 现文本、B、C 现文本均不通过。D4a「源码形态」可在正式口径与当前 HEAD 证据齐备后收口；D4b「载荷 ADT/match 语义」必须另立单一 carrier/owner 并挂后续批次。SH-195 当前窗仍不关闭。

# battle/sh195-d4-caliber 裁判判决（EDITOR）

- HEAD：`732218dc3`；依据：`question.md`、`claim.md`（DEV）、`counter.md`（REV）、`verify.json`（E-1…E-10；本席复核见 §6）。
- 三席：proposer=DEV、opposition=REV、judge=EDITOR。本席只写本文件；未改源码、卡、主规范、claim、counter、verify，未 commit/push。
- 结论：**C′ 条件通过**。D4 拆为 D4a（源码形态：`switch=0` + `match` 判别）与 D4b（载荷 ADT/match 语义：synthetic cast 归零、payload enum/arm 目标）。D4a 不是语义完成；D4b 不在 SH-195 当前窗完成。C′ 仍需 REQ+EDITOR（或 USER）的正式 ADR/决定、D4b 单一 carrier/owner、D3 命名逐字节夹具，以及当前 HEAD CI 证据。

## 0 数字与证据边界（先纠正）

| 口径 | 实测/证据 | 判定 |
| --- | --- | --- |
| 16 域 `switch` | `0`（`dogfood_metrics.py --print-main`，16 域） | 成立 |
| `match` 总构造 | **75** | 成立 |
| `synthetic_match_cast` | **63**（pin 63；SH-230 目标 0） | 成立 |
| 非合成 `match` 构造 | **12**（Mode 3 扫描：75−63；分布于 9 个文件） | 必须替代题面 A 选项的「17 个真实臂」（claim 的 E1 未给出该数） |
| `payload_adt_enums` / `payload_match_arms` | **0 / 0**（目标 ≥6 / ≥50） | 不满足 |
| `tag_elseif_chains` / `tag_define_copies` | 32 / 2156（pin 不变） | 成立 |
| 19 个 `d4_*.sh` / 聚合 | 19/19、73/73 | 成立 |
| 分支 CI `52010003795` | **headSha `14f077d00`**，workflow_dispatch，三作业 success | 只能证明该分支提交，不是当前 HEAD 的全量证据 |
| main CI `52025573570` | **headSha `732218dc3`**，本席检查时 in_progress（三作业未收口） | 当前 HEAD 的全量 CI 证据尚未成立，须补 |

- **J-1**：**不成立（按现题面 A 选项；claim E1 需补正）**。`75 / 63 / 12` 正确；题面的「17 个真实 `match` 臂」无命令支撑且实测非合成构造为 12。改为「75 match 构造 = 63 synthetic + 12 non-synthetic constructs（12 不是已证明的 payload arm；payload_match_arms=0）」后，核心事实成立。
- **J-2**：**不成立（现文本）；C′ 条件成立**。D-104 (a) 冻结 AST `Node`、D-104 (b) 把 TIR/LIR 载荷 ADT 排到 M2–M5，D-78 把 Wave 1（≥6 payload ADT）/Wave 2 排为缓行；这些支持分层，但没有任何现存 ADR 明文授权「63 个 synthetic cast 可算 D4 完成」。claim 自认「需本 battle/EDITOR 裁定」，故 C 的正式口径仍缺 REQ+EDITOR（或 USER）决定。
- **J-3**：**条件成立（行为证据成立；current-HEAD CI 与 D4a 验收文本待补）**。19 个 D4 夹具、73/73、seed 两轮、p88 9/9 支持行为不变；但 claim 以 `52010003795` success 证明当前 HEAD 不成立（该 run headSha 为 `14f077d00`），`732218dc3` 的 main CI 仍 in_progress。C′ 以「当前 HEAD CI 绿」为收口前置。
- **J-4**：**条件成立**。C′ 成本最低（文书 + 正式决定，无代码/seed/p88/门禁变更）；D4b 的 `synthetic=0 / enum≥6 / arm≥50` 不能在当前窗完成（D-104 M2–M5 的插窗在 02-03 复核、D-78 Wave 1/2 缓行）。B 不是当前窗可执行方案，但在没有正式分层决定时是严格退路。
- **J-5**：**不成立（现文本）**。claim 的落盘清单没有 D4b 单一 carrier/owner/到期复核，也未把 D3 命名逐字节夹具列为 SH-195 关闭的显式前置；C′ 必须补齐，否则不得把 D4a 的名称当成整体 D4 完成。

## 1 A/B/C 明确裁定

- **A（把 D4 整体标完成）：不通过。** 63 个 synthetic cast 与 payload 0/0 不能证明「载荷 ADT/match 语义」完成，直接违反 checker-sh195（D4 口径未澄清、不建议关闭）与 SH-230 目标（synthetic=0、payload ≥6/≥50）。A 还把题面错误的「17 个真实臂」当成事实；必须纠正为 75/63/12。
- **B（D4 当前必须以真实载荷 ADT 或 synthetic=0 为门槛）：不采为当前窗门槛；作为严格退路保留。** B 的语义要求成立，但当前实现的载荷 ADT 已被 D-104 排到 M2–M5、D-78 Wave 1/2 排到后续；当前窗直接要求 0→≥6/≥50 会把已批准分期推翻并阻塞 SH-195。若 C′ 的正式 ADR、D4b carrier 与当前 HEAD 证据未成立，本席的严格退路是 **B：D4 当前不完成**。
- **C（分层收口）：采 C′ 条件通过。** C 的方向正确，但现文本缺正式口径、D4b 载体/owner、D3 前置与正确数字；补齐后才是可执行的 D4a/D4b 记账。
- **本判决不是对未实现 D4b 的绿灯。** 本判决只承认「源码形态迁移」可作为当前窗的 D4a 验收事件；它是技术裁定，不是对 SH-195 整卡的关闭许可。

## 2 C′ 必做合同（可执行）

### 2.1 正式口径（先授权，后改文书）

1. 由 **REQ+EDITOR（必要时 USER）** 出一份新的正式决定/ADR（下一可用编号；不得复用 D-84；编号由 REQ/EDITOR 分配），载明：
   - SH-195 D4 拆为 **D4a 源码形态** 与 **D4b 载荷 ADT/match 语义**；
   - 正确的当前账：`switch=0`（16 域）、`match=75`、`synthetic=63`、非合成构造 **12**（不是 17 臂）、`payload enum/arm=0/0`；
   - D4a 不包含任何「语义已完成」声明；D4b 目标 `synthetic_match_cast=0`、`payload_adt_enums≥6`、`payload_match_arms≥50` 不在当前窗达成；
   - D4a 当前窗验收、D4b 后续验收及其 carrier/owner/复核点；
   - D3 命名逐字节夹具仍为 SH-195 关闭的独立前置。
2. 本 battle 判决可作为该 ADR 的技术依据与建议文本；**仅凭本 `verdict.md` 不改卡顶验收、不关闭 D4/SH-195**。ADR 未签前，D4 口径保持原状，不得据 C′ 声称完成。
3. 正式 ADR 落盘后，DEV 只在同一提交/同批文书中改卡/排期/引用；不得在未签前把 D4a 写入已收口状态。

### 2.2 D4a 验收（当前窗可收口，但不等于 D4 全部）

D4a 的收口证据必须同时满足：

1. 16 域 `switch=0`（`dogfood_metrics.py --print-main`）；
2. 19 个 `d4_*.sh` 全绿 + `sh195_metrics_consumers.sh` 73/73；
3. 行为不变、seed 两轮逐字节、p88 9/9；
4. **当前 HEAD** 的完整 CI 绿（不是 `14f077d00` 分支 run）；若使用 GitHub CI，必须记录 headSha 与最终 conclusion；
5. 卡顶明确写「D4a 源码形态收口，D4b 未完成；synthetic=63/payload 0/0 保留为 Debt」；
6. `synthetic_match_cast=63` / payload 0/0 不得被改写成「已完成」；SH-230 pin **63/32/2156/0/0** 不得重钉；
7. D4a 文本不得再引用未经命令证明的「17 个真实臂」；使用「75=63+12 非合成构造」并注明 12 不等于 payload arms。

### 2.3 D4b 单一 carrier、owner、到期点（必须登记，否则 C′ 不成立）

- **carrier**：必须新增/指定 **一个** 明确的 D4b 卡或专责里程碑记录（不能只写「由 M2–M5/Wave 2 处理」）。建议由 REQ/planning 分配卡号/记录路径，并在 SH-195 卡、SH-230、LANG-79、D-104 M2–M5 入口互链。
- **owner**：实施 owner = D-104 M2–M5 / LANG-79 的 owner（按 02-03 锁形复核后的实际排期）；度量 owner = SH-230/tools 线；验收签收 = REQ+EDITOR。不得让 D4b 只归属其中一方而无人对 63 cast/0/6/50 的闭合负责。
- **内容**：63 个 synthetic cast 的清单/清除路径、`synthetic_match_cast=0`、`payload_adt_enums≥6`、`payload_match_arms≥50`、与 D-104 M2–M5 / D-78 Wave 1/2/E6a、LANG-79 的映射。
- **到期/复核点**：02-03 锁形复核时确认 D4b 插窗与 owner；实施在 M2–M5/Wave 1/2 对应里程碑；复核时报告三项指标与 D4b 进度。D4b 完成前不得关闭 D4b carrier。
- **不进入** SH-195 当前窗的必须完成集合；但 carrier 的登记与 owner 必须在本窗收口前完成，否则 D4b 会丢失。
- D4b 不得并入 D2 的 18 处 B/C 挂账；D2 已按 D-84 收口，D4b 是 ADT/match 语义债。

### 2.4 D3 前置（独立于 D4）

- D3 的 `snprintf=0` 已成立；但 checker 指出的 **“命名输出逐字节不变”专用对比夹具仍不存在**。它是 SH-195 当前窗关闭的独立前置，不得由 D4a 收口替代或掩盖。
- DEV 需要新增该夹具（红→绿），固定命名输出（unit/base/nsprefix/函数/类型名等）在 D3 重构前后逐字节不变；再与当前 HEAD CI/seed 证据一同验收。该夹具的落地和验收不在本 battle 范围内，但必须在 SH-195 关闭前完成。

### 2.5 SH-195 当前窗关闭判定

- **D2** 已按 D-84（USER 批）收口，不受本判决影响；本判决不重开 D2。
- **D4a** 在正式 ADR、D4b carrier 登记、D3 夹具、当前 HEAD CI 全绿后可收口；**D4b 不在本窗完成**。
- **SH-195 整卡当前窗仍不能关闭**，直到：(a) 正式 D4a/D4b ADR 签收；(b) D4b carrier/owner/目标/复核点登记；(c) D3 命名逐字节夹具落地并通过；(d) 当前 HEAD 完整 CI/seed/p88 绿；(e) 卡顶、排期、SH-230 的 D4b 引用与目标同步（只引用，不重钉）。
- D4b 的实际实现完成不是 SH-195 当前窗关闭的前置；它由 carrier 后续验收。若上述 (a)–(e) 任一未完成，SH-195 保持 open；若正式 ADR 被拒或 D4b 无 carrier，则按严格退路 **B：D4 当前未完成**。

## 3 执行/验证清单（owner）

| 动作 | owner | 验收 |
| --- | --- | --- |
| 正式 D4a/D4b 决定/ADR（含 75/63/12、目标、D3 前置、D4b carrier 要求） | REQ+EDITOR（必要时 USER） | ADR 签收；引用本判决与 D-104/D-78；不改 D-84/D2 |
| 卡顶 D4 验收/“D4 收口”节/checker 注记改为 D4a/D4b；明确 D4b 未完成 | DEV | 卡面不再声称 D4 语义完成；保留 checker 不利证据 |
| `master-schedule.md:133` D4 栏拆 D4a/D4b 并挂 carrier owner | DEV | 排期不改变 D2/D3 行；D4a 当前窗、D4b 后续 |
| SH-230 备注加 D4b 引用；pin 保持 63/32/2156/0/0 | DEV/tools | `dogfood_adt_check.py` 输出与 pin 一致；不重钉 |
| D4b 单一 carrier | REQ/planning 分配、D4b owner | 有卡/记录、owner、目标、02-03 复核点；不得仅引用 M2–M5 |
| D3 命名逐字节夹具 | DEV | 红→绿夹具；当前 HEAD CI/seed 证据 |
| 当前 HEAD main CI | DEV/CI | `732218dc3` 或后续 HEAD 的 run headSha 匹配且三平台/硬门禁 green；不能用 `14f077d00` 替代 |

## 4 本席复核（证据边界）

- 本席独立复核：`git rev-parse` HEAD `732218dc3`；`dogfood_metrics --print-main` 16 域 `switch=0`、`match=75`；`--print` TOTAL `63/32/2156/0/0`；`dogfood_adt_check.py` OK；`19` 个 D4 夹具全绿；聚合 73/73；`payload_adt_enums=0`、`payload_match_arms=0`。
- 本席按 Mode 3 计数得到 `synthetic=63`、`non_synthetic=12`（75−63），并确认 12 个非合成构造分布在 `SourceScan/Diag/LirPrint/Expr/ExprTypeParse/StmtSwitch/LModule/OwnershipPlanner/TModule`；12 是构造数，不是 payload arm 数（payload arm=0）。题面 A 选项的「17 个真实臂」不成立（claim E1 未给出该数，须以 75/63/12 补正）。
- CI 边界：`52010003795` 的 headSha 是 `14f077d00`（workflow_dispatch，分支 `issue/sh195-d2-tagging`）——不能作为 `732218dc3` 的 current-HEAD 全量证据；`52025573570` 的 headSha 是 `732218dc3`，本席检查时仍 in_progress（三作业未完成）。本判决的 D4a 收口以当前 HEAD CI 绿为条件；未等待或伪造该结果。
- 本席未运行完整 `check-all`（CI 负责）；未修改源码/卡/排期/claim/counter/verify。D-3/D4 代码行为无本判决引入的变化。
- 若主会话/REQ 认为应直接采 A 或 B，本判决的 C′ 条件分别把结论退回「D4 语义完成不成立」或「D4 当前未完成」；本判决不授予跳过正式决定或 D4b carrier 的权限。
