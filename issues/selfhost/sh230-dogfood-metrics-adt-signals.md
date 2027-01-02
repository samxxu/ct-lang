---
id: SH-230
title: "dogfood_metrics 五信号升级：真实 ADT/match 质量度量（含注释剥离）"
status: verified
area: selfhost
severity: P2
opened: 2026-12-25
confirmed-by: USER（2026-12-25 D-78 采纳外部 proposal Wave 3）
---

# SH-230 · dogfood_metrics 五信号升级（随批清，tools 线）

## 背景

外部报告（快照 `e3d240ade`）指出 `tools/dogfood_metrics.py` 不剥注释/字符串、
只量裸 `switch (` vs `match (`——SH-195 D4 因此以 0 真 payload ADT + 63 合成
cast 达成 `switch = 0`。USER 采纳 Wave 3 度量增强（D-78）。

## 范围

`tools/dogfood_metrics.py` 加注释/字符串剥离 + 五信号（基线 `e3d240ade`）：

| 信号 | 方向 | 定义（净代码） | 基线 | 目标（Wave 2 后） |
|---|---|---|---|---|
| `synthetic_match_cast` | 只降 | `match ((Enum){ .tag = ... })` 合成 cast | 63（实测核验一致） | 0 |
| `tag_elseif_chains` | 只降 | `else if` 链（**≥3 分支**口径，D-78 统一）测 tag/kind/op/aux | 34 | ≤5 |
| `tag_define_copies` | 只降 | 跨文件重复 `#define N_*/LE_*/LS_*/TK_*/TS_*/B_*` 等 | 2,784（外部口径；本地 grep 护栏截断下限 611） | 0 |
| `payload_adt_enums` | 只升 | 含 ≥1 payload 字段的 enum 声明 | 0 | ≥6（D-78 修正：原 proposal ≥8 与 6 试点不符） |
| `payload_match_arms` | 只升 | 绑定 ≥1 payload 的 match 臂 | 0 | ≥50 |

## 验收

- A1：五信号进 `--print` 输出；口径注释写明（tag_elseif_chains=≥3 分支链）；
- A2：与 SH-194 libc 棘轮解耦（独立列），SH-195 D4 存量切片不计追溯红；
- A3：基线 pin 后挂棘轮（只降/只升方向见上表），负例注入验红。

## 备注

随批清（tools 线，不占 DEV 源码窗）。度量口径若与 LANG-79 实施冲突，
以实施时实测为准重 pin，卡片记录差额。

## 实施记录（DEV，2026-12-25）

落点：`tools/dogfood_metrics.py`（`--print` 五信号表 + 口径注释；`--check` 的
SH-126 S11 行不变）、`tools/gates/dogfood_adt_check.py`（棘轮判定 + 自测）、
`tools/gates/dogfood-adt-baseline.json`（独立 pin）、
`tools/check.sh adt-signals`、`selfhost/check-all.sh` 13i（`run_gate` 保持 11）、
`selfhost/check-ast.sh` gate 8。红证 `test/gates/sh230_adt_signals.sh`（红提交
`a27d1ca9b`，原 `ef5078849`；rebase 到 `bd71eca9e` 后 sha 重写，8 项失败）→
实现后转绿；接线负例 `test/gates/sh230_adt_wiring.sh`（13f）。

实测 pin（`dogfood-adt-baseline.json`，树 `94849f2fb`，注释/字符串已剥离）：

| 信号 | 卡面基线 | 实测 pin | 方向 |
|---|---|---|---|
| `synthetic_match_cast` | 63 | **63** | 只降 |
| `tag_elseif_chains` | 34 | **32** | 只降 |
| `tag_define_copies` | 2,784（外部口径）/ 611（本地 grep 下限） | **2,156** | 只降 |
| `payload_adt_enums` | 0 | **0**（7 个 enum 声明全 0 元变体） | 只升 |
| `payload_match_arms` | 0 | **0** | 只升 |

口径差额说明：

- `tag_elseif_chains`：卡面 34 是外部报告口径。本实现按「真实语句体」走
  `if/else if` 链（`{}` 平衡块或 `;` 语句），≥3 分支且条件含
  `tag|kind|op|aux`；当前树实测 32（子串匹配，`target_kind`/`ekind`/`opc`
  等派生词计入）。同法在快照 `e3d240ade` 上实测亦为 32，
  说明差 2 是口径差而非代码漂移。`match` 总数 75，其中 63 为合成 cast
  （84%，与外部报告一致）。
- `tag_define_copies`：定义为 `#define N_*/LE_*/LS_*/TK_*/TS_*/B_*` 中，
  同名宏「首个定义之外」的副本数（跨文件，按稳定扫描序；含同文件重复）。
  快照 `e3d240ade` 同法实测 2,156（2,391 定义 / 235 宏名），与当前树相同；
  外部 2,784 与本口径不可逐项对应，611 是局部 grep 护栏的截断下限，均只作
  参照，pin 以本口径为准。
- `payload_adt_enums`：`enum` 声明体含 ≥1 个带括号 payload 字段的变体
  （`Name(Type field)`；`Name()` 0 元不算）。当前 7 个 enum 全 0 元变体，
  故 0，与 D-78「7 个 enum 全无 payload」一致；Wave 1 的 6 试点落地后重 pin。
- `tag_define_copies` / `payload_*` 均由 `--print` 表首列 per-domain 归域，
  汇总行为 `TOTAL`；pin 是汇总值。

门禁行为：三降两升方向见上表；`--write-baseline` 拒绝把 down 信号抬高或把
up 信号压低（只接受改进与首次 onboard）。`--selftest` 覆盖五个方向负例
（新合成 cast / 新 ≥3 分支链 / 新重复 `#define` / 删 payload enum / 删
payload arm）与一个正例夹具，并证明注释/字符串不计数。

## 复核（2026-12-25）

Checker（`checker-sh230`，D-60②，上下文隔离 subagent）：**绿**——A1/A2/A3 逐项
满足。独立重跑：`sh230_adt_signals` OK、`sh230_adt_wiring` OK、
`dogfood_metrics --print` 五信号表与 ≥3 分支口径注释、`dogfood_adt_check.py --report`
pin 全匹配、`tools/check.sh adt-signals` OK、`tools/check.sh libc-ratchet` OK、
两侧 `--selftest` OK；自建临时树注入新合成 cast / 新 ≥3 分支链 / 新重复 `#define` /
删 payload enum / 删 payload arm 均转红，`--write-baseline` 两种回归均拒绝。确认
`tools/dogfood_baseline.json` 未动、`run_gate` 计数=11、check-all 13i 与 check-ast
gate 8 接线在位。全量 `check-all: OK (18 hard gates green)`（`.temp/sh230/checkall.out`）。

本地证据：`test/gates/sh230_adt_signals.sh`（红 `.temp/sh230/red.out`，8 失败 →
绿）、`test/gates/sh230_adt_wiring.sh`、`.temp/sh230/checkall.out`。

## 回归修复（2026-12-26）

`checker-sh195` 发现：SH-230 把五信号 ADT 表前置到 `--print` 输出，SH-195 的 31 个
D3/D4 切片夹具仍按「`--print` 只输出原 per-domain 主表」读取，因表序全部失效。

修复：`tools/dogfood_metrics.py` 新增 `--print-main`（只输出原主表）；`--print` 保持
SH-230 A1 的五信号 ADT 表在前不变的契约。31 个 `test/gates/d3_*.sh`/`d4_*.sh` 改读
`--print-main`；新增 `test/gates/sh195_metrics_consumers.sh`（逐个跑 D3/D4 + SH-230 A1，
32/32）并接入 `check-ast` gate 8。红提交 `5288e71c4`，修复提交 `0b585f9ff`；A1 口径
与 `--print` 五信号不变。
## D4b 语义债引用（2026-12-27）

- SH-195 D4b 的单一 carrier 为 [LANG-80](../../issues/lang/lang-80-d4b-payload-adt-match.md)；
  本卡五信号 pin 保持 `63/32/2156/0/0`，不因 D4b 登记而重钉。D2 的 18 处 B/C 挂账
  按 D-84 台账独立，不并入 D4b。

## 最终复核（2026-12-27）

Checker（`checker-sh230`）对当前 main 终态复核：**绿**——A1/A2/A3 仍成立。
复核对象：code HEAD `1de36700d`，main HEAD `1b9698540`（仅 docs：D-106 指针 +
SH-218/219 两张卡）；复核期间未改源码或其他卡。

- A1：`--print` 仍输出五信号表（`synthetic_match_cast`/`tag_elseif_chains`/
  `tag_define_copies`/`payload_adt_enums`/`payload_match_arms`）与「≥3 分支」
  口径注释；`--print-main` 回归修复未改变该契约。
- A2：独立 pin `tools/gates/dogfood-adt-baseline.json`（63/32/2156/0/0）、独立
  裁判 `tools/gates/dogfood_adt_check.py`；`tools/dogfood_baseline.json` 相对
  `94849f2fb` 未动；`bash tools/check.sh libc-ratchet` OK。
- A3：`dogfood_adt_check.py . --report` 五行 pin 全匹配；两侧 `--selftest` OK；
  用当前 main 脚本自建临时树复验——新合成 cast / 新 ≥3 分支链 / 新重复 `#define` /
  删 payload enum / 删 payload arm 均转红，`--write-baseline` 抬 down / 压 up 均拒绝。
- 接线/门禁：`sh230_adt_signals` OK、`sh230_adt_wiring` OK、`tools/check.sh
  adt-signals` OK；check-all `run_gate`=11、13i 调 `adt-signals`、13f 含
  `sh230_adt_wiring`；`check-ast.sh` gate 8 调 `dogfood_adt_check.py` 与其 selftest；
  `sh195_metrics_consumers.sh` OK（73 fixtures）。
- D4b 语义债已明确由 [LANG-80](../../issues/lang/lang-80-d4b-payload-adt-match.md)
  承接；五信号 pin 保持 `63/32/2156/0/0`，本卡不重钉。

## 基线复测（2026-12-31，计划线 REV 核对）

源码面剧变（LANG-74 methods 全库迁移 `94bf84394`、DG-09 阶段 II 收口 `b:130→1`（[D-129](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-129.md)）、首次锁形 LOCK-SHAPE1）之后实测：五信号**零漂移**，pin `63/32/2156/0/0` 不变、无需重钉。

- 实测：`tools/gates/dogfood_adt_check.py . --report` 五行 live=pin，判定 OK；
- 交叉核验：独立 `grep -rE 'match \(\([A-Z][A-Za-z]*\)\{' selfhost --include='*.ct'` = 63，与 `synthetic_match_cast` 一致；扫描对象为当前树（selfhost 最新提交 = CI-HEAD-FIX `a93a40c0b`）；
- 解读：methods 迁移仅重命名 `impl X {` → `methods X {`，DG-09 只清文件级可变定义，均不触碰合成 cast / ≥3 分支 elseif 链 / 宏副本三类形态；预计首个移动信号的是 LANG-79 Wave 0 / LANG-80（payload ADT + E2 switch 发射）落地批，届时按上方备注以实施时实测重钉并记录差额。

