# battle/sh195-d4-caliber 主张席（DEV）· claim

- 仓库 `/Users/samxx/dsh-ws/ct-lang`，HEAD `732218dc3`。
- 本席只写本文件；未修改源码、卡、主规范、其他 battle 文件。
- 主张：**C（分层收口）**——D4a「源码形态：`switch=0` + `match` 判别」当前可收口；
  D4b「载荷 ADT/match 语义：payload ADT 目标与 synthetic cast 归零」另挂
  `D-104 M2–M5` / `D-78 Wave 1/2/E6a` / LANG-79，另窗验收。A（把 D4 整体标完成）
 与 B（以 true payload ADT 为 D4 当前门槛）都不如 C 诚实：A 会把 63 个合成 cast 当作
  语义完成；B 会把一项已授权给 M2–M5/Wave 2 的未来任务强行塞进当前窗。

## E1 — 当前事实（命令 + 原始输出）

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

$ gh run view 52010003795 --json status,conclusion --jq '"\(.status) \(.conclusion)"'
completed success
```

补充事实（卡面既有证据，非本席新命令）：SH-195 卡 `512`–`524` 行记录 D4 收口 CI
`51335375405` 三 job 全绿；D4 的 19 个夹具、D3/D4+SH-230 聚合 73/73 均已在当前
HEAD/分支上通过。当前 16 域 `switch=0`、`match=75` 中 `synthetic_match_cast=63`，
payload ADT `0/0`；这些数字与 checker-sh195 复核节一致。

## E2 — 锚点（支持 + 不利）

**支持 C 分层：**

- `docs/decisions/D-104.md:25`：`### (a) AST Node 池保持扁平存储冻结`——
  AST `Node` 扁平布局在 `EmitWriters` 存活期间冻结，不能把 AST 判别符整体改成
  载荷 ADT，故「D4a 源码形态」与「D4b 载荷 ADT」必须分层。
- `docs/decisions/D-104.md:33`–`40`：`### (b) TIR/LIR 明确授权内嵌非 owning 载荷 ADT`；
  `实施走 M2–M5 阶梯`（Lblock → Lstmt → Lexpr → TIR 三行）。载荷 ADT 是已授权的
  **后续**阶梯，不是当前窗的 D4 验收前提。
- `docs/planning/task-dispatch-2026-12-13.md:47`（D-78）：`范围=Wave 0 先行
  (E1+E2+E3)`，`Wave 1（6 试点 payload ADT）/Wave 2（Lstmt 拆分…）缓行`；
  E6a 才计划「一次消灭 2,784 份 `#define` 副本 + 63 处合成 cast」。63 个 synthetic
  cast 是已登记的后续批目标，而不是 0 已实现的声明。
- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:26`–`27`：D4 卡顶验收原文
  是「判定核心改 `match`，行为不变；seed 两轮逐字节；`check-all` 绿」；D3 是
  「`snprintf` 归零…命名输出逐字节不变」。文本本身没有要求 `payload_adt_enums≥6`。
- `docs/decisions/D-104.md:85`（A3）：M2–M5 逐片要求 `synthetic_match_cast` /
  `tag_define_copies` **只降不升**；当前 pin 63/2156 属于受控存量，不是新增债务。

**不利 C（必须正视）：**

- `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md:1164`–`1166`（checker-sh195）：
  「D4：`switch=0`，16 域满足；但 `match` 共 75 处，63 处是合成类型转换，
  payload ADT 仍 0 enum/0 arm；『判定核心 match 化』的验收口径未澄清」，并「不建议
  关闭或标记为 verified」。C 必须把这项风险显式转为 D4b，而不是用 D4a 名称吞掉。
- `issues/selfhost/sh230-dogfood-metrics-adt-signals.md:23`–`29`：五信号目标表中
  `synthetic_match_cast` 最终目标 **0**，`payload_adt_enums` ≥6，`payload_match_arms`
  ≥50；同卡 `56`–`60` 行实测 pin 仍为 **63 / 0 / 0**。因此不能声称语义目标已达成。
- `docs/decisions/D-104.md:40`：M2–M5 仍被描述为「实施走…阶梯」；当前 HEAD 未完成
  这些切片，D4b 的验收不能提前。checker 的 adverse 证据因此成立，C 必须保留它。

## E3 — 可证伪预测

1. 若 C 被采纳且只做文书改动：当前树运行
   `python3 tools/dogfood_metrics.py --print-main` 的 `switch_total` 仍为 0、
   `match_total` 仍为 75；`dogfood_adt_check.py` 仍为 `63/32/2156/0/0`；
   `sh test/gates/sh195_metrics_consumers.sh .` 仍为 73/73；D4 的 19 个
   `d4_*.sh` 夹具全绿；seed/p88 不需要重签。上述任一项因“本次文档改动”变化，
   C 的事实主张就不成立。
2. 若 A（D4 整体完成）成立，应当能证明 `payload_adt_enums`/`payload_match_arms`
   不再被 SH-230 的“Wave 1/2 缓行”约束，或 `synthetic_match_cast` 为 0；当前实测
   为 63/0/0，故 A 的“语义完成”预测与实测相反。
3. 若 B（D4 当前未完成）成立，应当能指出一个当前 D4a 夹具或行为回归；但现有
   19 个 D4 夹具与 73/73 聚合全绿，A/B 的差别只剩验收语义而非代码行为。

## E4 — 代价量化

- **C（本席主张）**：只改文书，无源码/seed/p88/门禁变更。预计改
  `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md` 的 D4 验收/收口节与
  `docs/planning/master-schedule.md:133` 的 D4 栏（约 10–30 行），并可在 SH-230/
  LANG-79 注记 D4b 引用；回退就是 revert 该文书提交，无运行时影响。
- **A**：同样基本是文书，但错误地把 63 个 synthetic cast 与 0/0 payload ADT 标为
  D4 完成，未来 M2–M5/Wave 1/2 还要重新开口径；返工与审计成本更高。
- **B**：要求 D4 现在达到载荷 ADT 语义或 synthetic cast=0。D-104 的 M2–M5 是
  4 个阶梯切片（D-104:40；D-79/D-80 任务派发显示需在 02-03 复核后定窗），
  D-78 Wave 1/2 仍缓行（task-dispatch:47）；这会把 SH-195 当前窗的收口拖到
  后续架构批次之后，且需要新调度/可能新代码，非本窗可完成。
- 三方案对 D2（已按 D-84 收口）与 D3（snprintf=0；仅剩命名逐字节夹具）均不改
  代码行为；C 不阻塞 D3，B 会把 D4 作为额外前置条件。

## E5 — 对最强反对论点的 steelman 回应

反对席最强论点（以 checker / SH-230 原文为准）：

> 「D4：`switch=0`，16 域满足；但 `match` 共 75 处，63 处是合成类型转换，
> payload ADT 仍 0 enum/0 arm；『判定核心 match 化』的验收口径未澄清，不建议
> 关闭或标记为 verified。」（SH-195 卡 1164–1166 行）
> `synthetic_match_cast` 目标 0，`payload_adt_enums` ≥6、`payload_match_arms` ≥50
> （SH-230 卡 23–29 行）。

Steelman 成立的部分：**A 不成立**——把 63 个 synthetic cast 和 0/0 payload ADT
说成“D4 已完整达成”是过度声明，本席不主张 A。C 的回应是：不把 synthetic cast
伪装成载荷 ADT，不把 D4b 目标从 SH-230 删除；反而把 SH-230 pin `63/0/0` 与
D-104 M2–M5、D-78 Wave 1/2/E6a 作为 D4b 的未完成验收，保留 checker 的全部不利
证据。B 的强处是坚持真语义，但它与 D-104 已裁定的“AST Node 冻结 + TIR/LIR
M2–M5”时间表冲突：若要求当前窗完成 payload ADT，就必须违反 D-104 的分期或把
D4 无限延期；C 不放弃语义目标，只把它放在正确的批次和门槛上。

## J-1…J-5 自评

| 判据 | 本席回答 |
| --- | --- |
| J-1 | **通过**：E1 实测 `switch_total=0`、`match_total=75`、`synthetic=63`、payload `0/0`；checker 原文与 SH-230 pin 一致。 |
| J-2 | **条件通过**：D-104:25/33–40 与 D-78:47 将载荷 ADT/M2–M5/Wave 1/2 明确放到后续；但没有一份现有 ADR 明文说“63 synthetic 可算 D4 完成”。C 以**分层授权**补足，需本 battle/EDITOR 裁定；这是争点本身。 |
| J-3 | **通过**：当前 D4 的 19 个夹具、聚合 73/73、D4 收口记录与分支 CI `52010003795` success 均有证据；C 只改文书，不改行为，不需新代码。 |
| J-4 | **通过**：C 成本为 2 个文档文件的小改；D4b 由 D-104 M2–M5（02-03 后定窗）与 D-78 Wave 1/2/E6a 承担；A 过度声明，B 将阻塞当前窗并与分期冲突。 |
| J-5 | **通过（按下列落盘清单）**：C 的残留记账、owner、验收条件见下；不新增运行门禁、不改 SH-230 pin。 |

## 落盘清单（若 EDITOR 判 C）

1. `issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md` 卡顶 D4 验收行改为：
   - **D4a 源码形态**：16 域 `switch=0`、19 个 D4 夹具与 73/73 聚合通过；
     判定核心的 `switch` 已改成 `match`，行为不变、seed 两轮、CI 绿；
     本项在 SH-195 当前窗收口。
   - **D4b 载荷 ADT/match 语义**：`synthetic_match_cast`（当前 pin 63）目标 0、
     `payload_adt_enums` ≥6、`payload_match_arms` ≥50；按 `D-104` M2–M5 与
     `D-78` Wave 1/2/E6a、LANG-79 后续窗验收；本窗不把 D4b 记为完成。
   卡内「D4 收口」节和 checker 复核节加一行指向 D4b，避免旧“D4 已完成”与
   SH-230 目标混淆。
2. `docs/planning/master-schedule.md:133` 的 D4 栏拆成 D4a/D4b；D4a 标当前窗，
   D4b 指向 M2–M5/Wave 1/2；不改变 D2/D3 行。
3. `issues/selfhost/sh230-dogfood-metrics-adt-signals.md` 的备注加一行 D4b 引用
   （只引用、不重钉 63/32/2156/0/0）；不新增 D2/D4 机器信号，不改 pin。
4. D3 的「命名输出逐字节」缺口仍单独留在 SH-195（不在本 battle 裁 D4 时顺手
   关闭 D3）；REQ/EDITOR 可在 D3 夹具落地后再收 SH-195 整卡。
5. Owner：DEV 写上述三份文书；REQ/EDITOR 签 D4a/D4b 口径；D4b 由 LANG-79 /
   D-104 M2–M5 owner 执行。无源码/seed/门禁变更，回退为 revert 该文档提交。

> 本席只提交本 claim；落盘清单须等 EDITOR 判决后由 DEV 执行。若 EDITOR 认为
> C 的分层本身需要新 ADR，本席同意把该口径写入 D-109 之后的下一号。
