# battle/sh195-d4-caliber 反对席（REV）· counter

- 仓库 `/Users/samxx/dsh-ws/ct-lang`，HEAD `732218dc3`。
- 本席只写本文件；未改源码、卡、主规范、claim、verify，未 commit/push。
- 结论先行：**不支持 claim 的 C 现文本原样通过；支持附条件的 C′**。A 反对；B 在没有正式分层决定时是严格解释下可成立的退路，但会把 D4 推到 M2–M5/Wave 1/2，当前窗不能完成。C′ 必须补上正式口径授权、D4b 单一承载/owner、排除 D3 与 SH-195 整卡关闭的连带结论。

## 结论与立场

| 方案 | 立场 | 理由摘要 |
| --- | --- | --- |
| A（把 D4 整体标完成） | **反对** | 63 个 synthetic cast、payload ADT 0/0 不足以证明“载荷 ADT/match 语义”完成；把搬运脚手架说成语义完成，与 checker-sh195、SH-230 目标冲突。 |
| B（要求真实载荷 ADT/至少 synthetic=0） | **仅作为无正式分层决定时的严格退路** | 语义上更诚实，但把已由 D-104/D-78 排到后续批次的 M2–M5/Wave 1/2/E6a 当作当前窗门槛；在无新调度/新 ADR 前会把 SH-195 当前窗拖住。 |
| C（D4a/D4b 分层） | **有条件支持，采 C′** | 分层符合 D-104 的 AST 冻结与 M2–M5 分期、D-78 的 Wave 0 先行；但 claim 现文本缺正式授权、D4b 承载、SH-195 整卡与 D3 连带条件。 |
| claim 现文本 | **不通过** | 事实主体正确，但 J-1 的“17 个真实臂”前提未证明；J-2 的拆分只是“需本 battle/EDITOR 裁定”；J-5 缺 D4b 单一卡/owner 与 D3 未闭的显式阻断。 |

## 失效条件（F-1…F-7）

- **F-1（授权缺失）**：若没有 **REQ+EDITOR（或 USER）** 对 D4a/D4b 拆分及 D4 验收文本的正式决定/ADR，只在卡面改口径，则 C 不成立；D4 只能按原验收文本判 B。
- **F-2（D4b 无承载）**：若 D4b 只写成 SH-230 / D-104 / D-78 / LANG-79 的引用，而没有明确的 D4b carrier、owner、验收目标与到期/复核点，则 63 个 synthetic cast 和 payload 目标会在后续批次丢失；C 不成立。
- **F-3（过度声明）**：若 D4a 被表述为“D4 已完整完成”或“判定核心语义已完成”，而不是“源码形态迁移完成、语义/载荷 ADT 尚待 D4b”，则 C 伪装成 A，反对。
- **F-4（D3 连带）**：D3 仍缺“命名输出逐字节”专用对比夹具（`issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1162-1163`、`:1196`）；D4a 收口不得连带宣称 SH-195 整卡可关闭。
- **F-5（证据错位）**：claim E1 引用 CI `52010003795` 的 success，但该 run 的 headSha 是 **`14f077d00`**（workflow_dispatch），不是 HEAD `732218dc3`；`732218dc3` 的 main CI 在本席检查时仍 in_progress。把旧分支 CI 当作当前 HEAD 的全量绿证据，证据链不成立。当前 D4 结论只能依赖本席复核的 19 个 D4 夹具和 73/73 聚合，或等 main CI。
- **F-6（口径数字漂移）**：若把 `synthetic_match_cast` pin 63、payload `0/0` 或 SH-230 目标 `0/≥6/≥50` 重钉/降格，或把 D4b 并入 D2 的 B/C 18 处台账，D4b 的语义目标会被吞掉；C 不成立。
- **F-7（题面数字未证）**：claim E1 只证明 `match` 总构造 75、synthetic 63；实际非合成 `match` 构造为 **12**（本席 Mode 3 扫描）。题面/claim 中的“17 个真实臂”没有给出臂级计数命令，不能直接作为 J-1 的验证事实；必须改为可复核的口径（臂数或非合成构造数）并给命令。

## E1 — 当前事实（本席实跑，命令 + 原始输出）

```console
$ git rev-parse --short HEAD
732218dc3

$ python3 tools/dogfood_metrics.py --print-main | awk 'NR==1{for(i=1;i<=NF;i++) h[i]=$i} NR>1{for(i=1;i<=NF;i++) if(h[i]=="switch"||h[i]=="match") s[h[i]]+=$i} END{printf "switch_total=%d match_total=%d\n",s["switch"],s["match"]}'
switch_total=0 match_total=75

$ python3 tools/dogfood_metrics.py --print | grep '^TOTAL'
TOTAL                                    63                   32                 2156                    0                    0

$ python3 tools/gates/dogfood_adt_check.py .
dogfood-adt: OK (synthetic_match_cast=63 tag_elseif_chains=32 tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)

$ sh test/gates/sh195_metrics_consumers.sh .
sh195_metrics_consumers: OK (73 fixtures)

$ ls test/gates/d4_*.sh | wc -l
19
$ for f in test/gates/d4_*.sh; do sh "$f" . >/tmp/d4c.out 2>&1 || { echo "FAIL $f"; tail -3 /tmp/d4c.out; }; done; echo "d4 fixtures done"
d4 fixtures done

$ gh run view 52010003795 --json headSha,headBranch,event,conclusion
{"conclusion":"success","event":"workflow_dispatch","headBranch":"issue/sh195-d2-tagging","headSha":"14f077d005592e4fbdde9f6af14873fa78a3afb9"}

$ gh run view 52025573570 --json status,conclusion,headSha
{"conclusion":"","headSha":"732218dc307a866ac3571b62a61cedf26602e1f7","status":"in_progress"}
```

补充：本席用 Mode 3 扫描得到 `match` 总构造 75、synthetic 63、非合成构造 **12**。`payload_match_arms=0`，因此这 12 个非合成构造不是可证明的 payload ADT match；其中可列的计算位置包括 `selfhost/ct-ast/grammar/Expr.h.ct:1753`、`selfhost/ct-ast/grammar/ExprTypeParse.type.ct:705`、`selfhost/ct-ast/tir/TModule.type.ct:780` 等。该计数不直接等于“臂数”，但足以证明 claim 的 E1 没有建立“17 个真实臂”这一 J-1 事实。

## E2 — 锚点（支持与不利证据）

**支持 C（以及 C′ 的必要性）：**

- `docs/decisions/D-104.md:25`（(a) AST `Node` 池保持扁平存储冻结）：AST 判别符整体载荷 ADT 化在 `EmitWriters` 存活期间被冻结，所以 D4 不能要求当前树把 AST 所有判别核心改成真实 payload ADT；必须区分源码形态与语义深度。
- `docs/decisions/D-104.md:33`–`:40`（(b) TIR/LIR 内嵌非 owning 载荷 ADT；“实施走 M2–M5 阶梯”）：载荷 ADT 已授权但按 M2–M5 分期；D-104 的 A3（`:85`）还要求 M2–M5 期间 `synthetic_match_cast`、`tag_define_copies` 只降不升，说明 63 是受控存量而非可宣称已完成的目标。
- `docs/planning/task-dispatch-2026-12-13.md:47`（D-78）：范围是 **Wave 0 先行**；Wave 1（6 试点 payload ADT）/Wave 2（Lstmt 拆分）**缓行**；E6a 一次消灭 2,784 `#define` 副本 + 63 处合成 cast 也只是后续规划，不是当前树已实现。`payload_adt_enums` 目标 ≥6 也写在该行。
- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:26`–`:27`：卡顶验收的 D4 文本是“判定核心改 `match`，行为不变；seed 两轮逐字节；`check-all` 绿”，没有明文要求 payload ADT 目标；这支持 C 的分层解释，但同时说明该文本没有授权把 63 个 cast 称为语义完成。

**不利于 C 现文本（本席必须承认）：**

- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1155`–`:1166`（checker-sh195）：明确写 **D4 部分通过、D2 未通过、不建议关闭或标记 verified**；D4 “`switch=0`，16 域满足；但 `match` 共 75 处，63 处是合成类型转换，payload ADT 仍 0 enum/0 arm；‘判定核心 match 化’的验收口径未澄清”。这是对 A 的直接否定，也要求 C 必须把语义目标保留为未完成，而不是用 D4a 名称覆盖。
- `issues/selfhost/sh230-dogfood-metrics-adt-signals.md:23`–`:29`：五信号目标表给 `synthetic_match_cast` 目标 **0**、`payload_adt_enums` **≥6**、`payload_match_arms` **≥50**；同卡 `:56`–`:60` 实测 pin 仍为 `63/0/0`。当前不满足这些语义目标，因此 C 只能作为“把未完成目标显式记账”的方案，不能作为“D4 语义已完成”的证明。
- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1196`：除 D4 口径外，**D3 命名逐字节专测仍待补**；所以“D4 是最后一个验收口径争点”不等于 SH-195 可以关闭。checker 的 D3 结论在 `:1162`–`:1163` 也有原文。
- `battle/sh195-d4-caliber/question.md:32` 的“17 个 `match` 真实臂”没有在 claim 的 E1 命令中被证明；本席 E1 只复现了 75 个 match 构造 / 63 个 synthetic / 12 个非合成构造。J-1 的“事实准确”必须修正该数字口径，否则只能算未完成验证。

## E3 — 可证伪预测

1. **若 C′ 只做文书/ADR 改动**：当前 HEAD 的 `switch_total` 仍 0、`match_total` 仍 75、`synthetic_match_cast` 仍 63、payload 仍 0/0、19 个 D4 夹具与 73/73 聚合仍通过、seed/p88 无需重签；但 **D3 命名逐字节夹具仍不存在**。若以上任一计数或夹具状态改变，说明有人偷偷改了代码或验证范围，C′ 的事实基础不成立。
2. **若 A 成立**：必须能给出当前树 `synthetic_match_cast=0`，或说明 SH-230 的目标 0/≥6/≥50 已被用户/REQ 授权撤销/延后且当前语义已满足。当前实测为 63/0/0，与 A 相反。
3. **若 B 成立**：应能指出当前 D4a 的一个行为回归或 D4 验收夹具失败。本席实跑 19 个 D4 夹具与 73/73 聚合均通过；B 的差别在语义目标，不在当前行为。
4. **若 D4b 没有单一 carrier/owner**：后续 M2–M5/Wave 1/2 批次可以合法地只处理架构目标，而 63 synthetic cast、payload 0/6/50 无卡负责；这是可检验的账目丢失风险。
5. **若把 CI `52010003795` 当作 `732218dc3` 的 current-HEAD 证据**：`gh run view` 已返 headSha `14f077d00`，而 `732218dc3` 的 main CI `52025573570` 在本席运行时仍 in_progress；这一证据主张可被直接证伪。

## E4 — 代价量化

- **C′**：预期只改 3 份文书（SH-195 卡、主排期、SH-230 引用）并新增/引用一份正式口径决定；无源码、seed、p88、门禁改动。成本约 10–30 行文档 + 一次 REQ/EDITOR（或 USER）签收。D4b 不在当前窗执行；其目标 `synthetic=0 / enum≥6 / arm≥50` 由 M2–M5、D-78 Wave 1/2/E6a、LANG-79 承担，需要 **单独的 D4b carrier** 和到期复核。
- **A**：文书成本近 C，但结果是错误地宣称语义完成；未来 M2–M5/Wave 1/2 还要重新开口径，返工/审计成本高于 C′，且与 checker 的不建议关闭结论冲突。
- **B**：要求 D4 当前达到 payload ADT 语义或 synthetic=0。它不只是“多写几行代码”：E6a 的 63 处合成 cast 清除、Wave 1 的 6 个 payload ADT 试点、M2–M5 的 TIR/LIR 阶梯都尚未在当前窗完成；D-78 的 Wave 1/2 仍缓行，M2–M5 的窗口在 02-03 后复核（`docs/planning/task-dispatch-2026-12-13.md:45` D-80 行）。B 会把 D4 推过当前窗，并需要新的排期/可能新的 ADR；这是真实的进度成本，不能由 claim 单方面忽略。
- **D3 残余**：即使 C′ 接受 D4a，D3 的命名逐字节夹具仍是一个独立验收缺口；不得把它计入 D4 的代价或借 D4a 收口顺带关闭。

## E5 — 对最强反对论点的 steelman 回应

**最强反对论点（支持 B、反对 C）**：

> 卡顶写的是“判定核心改 `match`”，不是“仅把 `switch` 拼成 `match ((Enum){...})` 的语法搬运”。当前 63/75 是 synthetic cast、payload ADT 0/0；checker-sh195 明确不建议关闭，SH-230 目标仍是 0/≥6/≥50。若接受 C/D4a，团队会在没有真实载荷 ADT 语义的情况下把 SH-195 的 D4 记为完成，造成验收口径漂移。因此 D4 未完成，应坚持 B。

**回应**：Steelman 的语义要求完全成立；本席不支持 A，也不允许 D4a 被描述为“语义完成”。但用 B 直接否决 C 的前提是“当前窗必须完成载荷 ADT”，而 D-104 已把 AST Node 判为扁平冻结、把 TIR/LIR 载荷 ADT 排在 M2–M5，D-78 又明确 Wave 1/2 缓行；当前窗内要求 payload 0→≥6/≥50 既无已批准排期，也无代码基础。C′ 因此不是降低目标，而是把 **D4a（已可验证的源码形态迁移）** 与 **D4b（尚待的语义目标）** 分开，并把 63/0/0 原样保留为未完成债；若没有 REQ/EDITOR 的正式分层和 D4b carrier，本席宁可退回 B，也不接受把 C 现文本当作完成声明。

## J-1…J-5 逐条

| ID | 本席判定 | 依据 |
| --- | --- | --- |
| J-1 | **条件成立（核心数字）** | 本席复现 16 域 `switch=0`、match 75、synthetic 63、payload 0/0、19 个 D4 夹具、73/73；但题面“17 个真实臂”未由 E1 证明，实际非合成 match 构造为 12；claim 的 E1 需要修正数字口径。 |
| J-2 | **不成立（现文本）/ 条件成立（C′）** | D-104/D-78 的分期支持分层；但没有现存 ADR 明文授权“63 synthetic 可作为 D4a 完成”，claim 自己也写“需本 battle/EDITOR 裁定”。必须由 REQ+EDITOR（最好含 USER）以正式决定/ADR 明确 D4a/D4b 验收文本；单靠卡面修改不足。 |
| J-3 | **成立（行为）但不完全** | 19 个 D4 夹具与 73/73 通过；C′ 仅文书、无新代码。但 claim 用 `52010003795` success 证明 current HEAD 不成立：该 run headSha 为 `14f077d00`，current HEAD `732218dc3` 的 main CI 当时仍 in_progress；需以当前树命令或新 CI 补证。 |
| J-4 | **条件成立** | C′ 成本最低，符合 D-104/D-78 分期；但 B 的代价不能只归为“与 M2–M5 冲突”：E6a（消灭 63 cast）也在未来；D4b 需要新 carrier/owner，否则 M2–M5 的 A3 只保证“只降不升”，不会自动兑现 payload 目标。 |
| J-5 | **不成立（现文本）** | claim 的落盘清单没有 D4b 单一卡/owner/到期验收；D3 命名逐字节夹具仍未补；SH-195 整卡不能因 D4a 关闭。需要把 D4b carrier（SH-230/LANG-79/D-104 之外至少一条专责记录）和 D3 夹具列为显式前置，并在卡/排期写明。 |

## 本席要求的 C′ 修正（可裁决）

1. **正式口径**：由 REQ+EDITOR（或 USER）出具下一号 ADR/决策，明确：SH-195 D4 拆为 **D4a（源码形态迁移）** 与 **D4b（载荷 ADT/match 语义）**；D4a 不包含任何语义完成声明；D4a 可在当前窗验收，D4b 不在当前窗完成。
2. **D4a 验收原文**：16 域 `switch=0`、19 个 D4 夹具、73/73 聚合、行为不变、seed 两轮、CI 绿；**明确排除** `synthetic_match_cast=63` 与 payload `0/0` 的“完成”含义，并列出“非合成 match 构造”口径（当前实测 12，不允许用未经证明的“17 臂”）。
3. **D4b 单一载体**：新增/指定一个明确 owner 的 D4b 记录（卡或独立 milestone），至少承载 `synthetic_match_cast=0`、`payload_adt_enums≥6`、`payload_match_arms≥50`、63 个 cast 的清单与清除路径，并挂到 D-104 M2–M5、D-78 Wave 1/2/E6a、LANG-79 的具体里程碑；不得仅以“M2–M5 会处理”作 owner。
4. **SH-195 关闭条件**：D4a 收口不关闭 SH-195；D3 命名输出逐字节夹具、D4b carrier 的登记和 SH-230 目标核对均完成前，卡保持 open。
5. **指标不重钉、不漂移**：保留 SH-230 pin `63/32/2156/0/0`；D4b 的目标应写为未来目标，不得把当前 pin 当作已完成；不得把 D4b 并入 D2 的 18 处 B/C 挂账。
6. **证据修正**：claim 的 `52010003795` 只能作为 `14f077d00` 分支证据；`732218dc3` 需当前树命令或 main CI 完成后再引用；题面“17 个真实臂”改为有命令的数字。

> 若 EDITOR 不采纳上述正式口径/D4b carrier 条件，本席的严格立场退回 **B**：D4 当前不完成，不能以 A/C 现文本关闭。若采纳，则本席接受 **C′**，但 D2/D3/D4 整卡的 open/close 状态必须按上述第 4 条处理。
