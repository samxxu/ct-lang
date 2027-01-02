---
id: SH-179
title: "B6b-2：LowerSession 方法 160 > pinned 159（type-cap 红 + kind 待重分类）"
status: verified
area: selfhost
severity: P1
opened: 2026-12-12
confirmed-by: REV `review-p42`（S0-07）
---

# SH-179 · `LowerSession` 方法数超出 pin

## 来源

B6b 三条容量红之一：[oo-pre-reds.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md) #3、[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md) S0-07。
决定口径：结构拆分 / companion，不接受 baseline 放宽。

## 复现（HEAD `c38f415f7`）

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=160 baseline=159 delta=+1

$ python3 tools/type_cap_report.py --check; echo rc=$?
type_cap_report: FAIL: lir/LowerSession: methods 160 > pinned 159 (only-down)
...
type_cap_report: FAIL (5 violation(s), 71 pinned type(s))
rc=1
```

## 计数与位置

| 项 | 值 |
| --- | --- |
| 定义 | `selfhost/ct-ast/lir/LowerSession.h.ct:248` `pub struct LowerSession` |
| 当前 / pinned | methods **160** / **159**；fields 7 |
| baseline 行 | `tools/gates/type-cap-baseline.tsv:55`：`lir	LowerSession	row	7	159` |
| type-spec 目标 | kind_before `row` → kind_after `session`（`keep-instance`） |

160 个方法跨 6 个单元（`p85_inventory` 按 owner 统计）：

| 文件 | 方法数 |
| --- | ---: |
| `selfhost/ct-ast/lir/LowerExpr.h.ct` | 41 |
| `selfhost/ct-ast/lir/LowerTypes.h.ct` | 35 |
| `selfhost/ct-ast/lir/LowerSession.h.ct` | 29 |
| `selfhost/ct-ast/lir/LowerStmt.h.ct` | 29 |
| `selfhost/ct-ast/lir/CleanupPlanner.h.ct` | 21 |
| `selfhost/ct-ast/lir/Lower.h.ct` | 5 |

## 增长来源（pin 之后、合法 fix）

`lw_value_drop_local`（`LowerTypes.h.ct:1239`）由 `35b53d06a`（SH-156，局部 use-Drop 出口自动 drop）加入，
晚于 pin `e44dbb24a` → 159 + 1 = 160。与 SH-178 同型：fix 扩大方法面，`only-down` 无出口。

## 拆分建议（推荐）

把 hoist 三张表的读写整体提取为 companion `HoistTables`（9 方法 ≤ CAP 12）：

- 现 `LowerTables`（`LowerSession.h.ct:159`，`row`，6 字段）拆出 `hrefs` / `hoist` / `into` 三个字段到
  `HoistTables`（value，3 字段，9 方法）；
- 迁入（`LowerSession.h.ct`）：`href_table_new`:273、`lw_hoist_add`:321、`lw_hoist_at`:333、
  `lw_hoist_count`:350、`lw_hoist_entry`:357、`lw_hoist_into_add`:373、`lw_hoist_into_cat`:386、
  `lw_hoist_into_lookup`:397、`lw_hoist_lookup`:408；
- **不迁** `lw_hoist_clear`:341（它还写 `self->walk.bypass_te`，属于 session 状态）；
- 结果：`LowerSession` 160 − 9 = **151 ≤ 159**；`HoistTables` 3 字段 / 9 方法，均 ≤12；
- 调用点从 `self->lw_hoist_*(…)` 改为 `self->hoist.*(…)`，涉及 `LowerSession.h.ct` 与 lir 各单元。

备选（更小切口）：只迁 `into` 系列 3 个（`into_add`/`into_cat`/`into_lookup`）+ `href_table_new`，
`LowerSession` 156 ≤159，companion 4 方法；但 hoist 与 into 同属一张表的生命周期，一并迁更符合 owner 语义。

## kind 重分类依赖（本 issue 不能单独清零）

`LowerSession` 在 baseline 里是 `row`，type-spec 的目标是 `session`。一旦改 `selfhost/types.tsv` 完成重分类：

- `--check` 会报 `pinned type must not escape the cap by re-classification`
  （`tools/type_cap_report.py:188`）；
- `--write-baseline` **拒绝** kind 变更（`tools/type_cap_report.py:234`），也拒绝 pin 新债（`:227`）。

因此清零需要两步，且第二步是独立决定：

1. 本 issue：结构拆分（方法 ≤159）；
2. 独立决定：签字的 baseline kind amend（`row` → `session`）。当前没有 `--amend --decision` 机制
   （[排期](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §11 已列为缺口），不得用手改 TSV 绕过。

## 验收（清零后）

```sh
python3 tools/type_cap_report.py --type LowerSession  # methods <= 159，delta <= 0
python3 tools/type_cap_report.py --check              # 不再有 lir/LowerSession 行（在 kind amend 之后）
bash selfhost/check-ast.sh                            # 0 failed
bash test/ir/run.sh <ct-ast>                          # 0，影子不变
```

## 依赖与风险

- 6 个单元、跨文件调用点，是 B6b 三件里冲突面最大的一件；必须单提交、可单独 `git revert`。
- 只搬方法与字段，不改 lowering 行为；`test/ir/run.sh` 与 `check-ast` 是回归判据。
- kind amend 与拆分分开提交：只拆不改 kind，`--check` 在 amend 前仍会因 kind 不同而红，**不得把这条红算到本拆分头上**。

## 关联

- 同族：[SH-152](sh152-type-level-oo-gate.md)、[SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-180](sh180-pkginstall-type-cap.md)（同型）。
- 上游：[D-087](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-087.md) §9.2、[pre-reds](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-pre-reds.md)、[任务板](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md)。
- 来源修复：`35b53d06a`（SH-156）。

## 处置（DEV，2026-12-15/16）—— LowerSession 容量从 160 降到 86

按 battle 裁定的「有状态 → companion / 无状态 → 既有命名空间 static /
递归 → 显式栈」三分，与「`use Trait` 的 proto 充当前向声明」的 host 形态，
分四批推进（每批独立红/绿提交 + 全量门禁 + seed 重签）：

| 批 | 内容 | LowerSession | 提交 |
| --- | --- | --- | --- |
| 1 | `CleanupPlanner` 21 方法：11 有状态 → `LwCleanupOps`；8 无状态 → `CleanupPlanner` static；2 递归查询 → 新单元 `LwCleanupWalk`（显式栈） | 160 → 139 | `7c1ae4859`（红 `78142bfbe`） |
| 2 | `LwExprRec` 26 方法 → `LwStep`（trait proto 作前向声明） | 139 → 113 | `57c157362`（红 `b4fa68f15`） |
| 3 | `LwTypesRec` 8 方法 → `LwTypesStep` | 113 → 105 | `39618cbd4` |
| 4 | `LwStmtRec` 19 方法 → `LwStmtStep` | 105 → **86** | `d5a88d2ca` |

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ python3 tools/type_cap_report.py --check
type_cap_report: OK (84 pinned type(s), ... 0 removed)
$ bash selfhost/check-ast.sh
== summary: 1898 passed, 0 failed, 6 skipped ==
```

pin 160 未动（D-090 只降不升）。ARCH 备料文档的 M0 目标为「4 批后约 100」，
**实测 86，超额完成**。

DDR：`LwCleanupOpsRows1.md`、`LwStepRows1.md`、`LwTypesStepRows1.md`、
`LwStmtStepRows1.md`。过程中立案并关闭 **SH-214**（`use Trait` 要求实现全部
proto，导致只迁部分方法时报「trait method not implemented」）。

**未做**：`LowerSession` 余下 86 个方法（`LowerTypes` 27 / `LowerSession` 29 /
`Lower` 5 等）不再强推——备料文档明确「不追求 160→0」，余量登记任务板滚动窗。

## REV 复核（2026-12-16）

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ bash test/gates/s702_lower_session_batch1.sh   # rc=0
ok   8 stateless helpers are CleanupPlanner statics
ok   LowerSession methods 86 <= 139
$ bash test/gates/s702_lower_session_batch2.sh   # rc=0, 7/7 ok
ok   LowerSession methods 86 <= 113
$ bash test/gates/s702_lower_session_batch3.sh   # rc=0, 6/6 ok
ok   LowerSession methods 86 <= 105
$ bash test/gates/s702_lower_session_batch4.sh   # rc=0, 6/6 ok
ok   LowerSession methods 86 <= 86
```

四批提交 `7c1ae4859` / `57c157362` / `39618cbd4` / `d5a88d2ca` 均在，路径命中
`lir/Lower*.h.ct` + `selfhost/types.tsv` + 各批 batch 夹具；`baseline=160` 未动。

判定：`verified`。**未核**：批 2 红证 sha（DEV 正文写作 `4fa...`）未定位到提交，
批 2 的「曾单独变红」无独立证据；全量 `check-ast` 未由 REV 重跑（DEV-recorded）。

## 补记（2026-12-16）：第二步 kind amend 经 D-101 落地

结构拆分（四批，160→86）完成后 kind 仍为 `row`；这是分类滞后，不是容量问题。
按 D-100 / SH-180 建立的唯一合法路径 `--amend --decision` 完成第二步：

- 决定 [D-101](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-101.md)（沿用 ARCH 2026-12-12 预签的
  `row→session` / `keep-instance`）；
- `python3 tools/type_cap_report.py --amend --decision D-101` → 两处 TSV 的 kind
  均 `row→session`，pin 数值 **7 / 160 未动**；
- 夹具 `test/gates/sh179_lowersession_kind.sh` 4/4 绿；红证 `7ac5a7c14`；
- 落地时发现 `--amend` 拒绝前态的工具缺陷，已立案并修复 **SH-215**
  （selftest 红 `b5f1e68f4`）。

批 2 红证 sha 前记 `4fa...` 已定位为 `b4fa68f15`（见
[REV 报告](../../docs/reviews/2026-12-16-rev-issue-queue.md) §6）。

## REV 复核（2026-12-16）

独立复核（不引用 DEV 正文）：kind amend 步骤已按 D-101 落地。

```console
$ python3 tools/type_cap_report.py --type LowerSession
LowerSession fields=7 methods=86 baseline=160 delta=-74
$ awk -F'\t' '$1=="lir" && $2=="LowerSession" {print FILENAME": "$0}' selfhost/types.tsv tools/gates/type-cap-baseline.tsv
selfhost/types.tsv: lir	LowerSession	session
tools/gates/type-cap-baseline.tsv: lir	LowerSession	session	7	160
$ bash test/gates/sh179_lowersession_kind.sh
ok   types.tsv labels LowerSession a session
ok   baseline row labels LowerSession a session
ok   LowerSession methods 86 <= 160
ok   type-cap --check green
rc=0
```

`D-101`（`lir/LowerSession`，`row→session`，signer ARCH）经
`--amend --decision D-101` 由提交 `f78f96ae8` 落地，提交正文含两行
`amended ... kind row -> session (D-101)`；两处 TSV 的 kind 均已是 `session`，
pin 7 / 160 未变；`--check` rc=0。判定：kind-amend 步骤成立。
本次仅复核 kind 落地与上述夹具，未重跑 `selfhost/check-ast.sh`。
