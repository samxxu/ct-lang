---
id: sh195-d4-caliber
head: 732218dc3
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh195-d4-caliber —— SH-195 D4「判定核心改 match」的验收口径：switch=0 是否已算完成

## 争点

SH-195 卡顶对 D4 的验收是「判定核心改 `match`，行为不变；seed 两轮逐字节；
`check-all` 绿」。当前树实测：

- 16 个域 `switch=0`（`dogfood_metrics.py --print-main`，D4 已声称收口）；
- `match` 共 **75** 处，其中 **63** 处是合成类型转换
  `match ((Enum){ .tag = ... })`（SH-230 `synthetic_match_cast=63`，只降 pin）；
- payload ADT `payload_adt_enums=0`、`payload_match_arms=0`（D-78/SH-230 目标是
  ≥6 enum / ≥50 arm）；
- D-104 裁定 AST `Node` 池保持扁平冻结（(a)），TIR/LIR 六个行授权内嵌非 owning
  载荷 ADT，走 **M2–M5** 阶梯；D-78 的 Wave 1/2 是后续批次；SH-230 卡自身把
  synthetic cast 目标写为 0，但当前 pin 63；
- `checker-sh195`（2026-12-26）在结论中明确写：D4「`switch=0`，16 域满足；但
  `match` 共 75 处，63 处是合成 cast，payload ADT 仍 0/0；『判定核心 match 化』
  的验收口径未澄清」，因此**不建议关闭**。

三个方案：

- **A（源码形态收口）**：把 D4 当前收口口径定为「16 域 `switch=0`、17 个
  `match` 真实臂 + 63 个合成 cast 为迁移脚手架」；认为“判定核心”已由 `switch`
  改成 `match`，合成 cast 的去向由 SH-230 只降 pin 与后续 M2–M5/Wave 2 跟踪，
  D4 在 SH-195 当前窗可标完成；卡/排期注明残留 63。
- **B（语义深度收口）**：D4 不以 `switch=0` 为准，要求判定核心使用**真实载荷
  ADT match**（或至少 synthetic cast 归零）；因此当前 D4 未完成，必须在
  M2–M5/Wave 2 落地后重新验收，SH-195 当前窗不能关闭 D4。
- **C（分层收口）**：拆成「D4a 源码形态：`switch=0`，已完成」与「D4b 载荷
  ADT/match 语义：payload enum/arm 与 synthetic cast，挂 M2–M5/Wave 2」；
  当前只收 D4a，D4b 另卡/另窗；SH-195 是否可关闭由 REQ/EDITOR 按此拆分裁定。

## 背景与触发

- 触发：B-5（USER 要求遇不确定即 battle）。
- 当前 HEAD：`732218dc3`。
- 相关：[SH-195 卡](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md)、
  [D-78](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)、
  [D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md)、
  [SH-230](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md)、
  `tools/dogfood_metrics.py`、`tools/gates/dogfood-adt-baseline.json`、checker-sh195
  结论（卡内 2026-12-26「复核」节）。
- 现状：卡/排期把 D3/D4 都标为待收口，D2 已于 2026-12-27 按 D-84 收口；D4 是
  SH-195 当前窗关闭的最后一个验收口径争点。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前 D4 事实准确：16 域 `switch=0`、`match=75`、`synthetic_match_cast=63`、payload enum/arm=0/0、SH-230 pin 与 checker-sh195 原文 | `python3 tools/dogfood_metrics.py --print`/`--print-main`、`dogfood_adt_check.py`、卡内 checker 节 |
| J-2 | D4 验收文本与 D-78/D-104 的关系：`switch=0`、合成 cast、payload ADT 各代表什么；是否存在授权把 63 合成 cast 视为 D4 完成 | 卡顶第 27 行、D-78/SH-230 目标、D-104 (a)/(b)、既有 ADR/battle；逐条引用 file:line |
| J-3 | 行为不变/可回归：当前 D4 形态是否已有行为、seed/p88 与 check-all 证据；改变口径是否要求新代码或仅文书 | 现有 D4 夹具、seed 两轮、p88、check-all/CI 运行 |
| J-4 | 方案 A/B/C 的代价与排期影响：后续 M2–M5/Wave 2、synthetic cast 归零、payload enum/arm 目标的可行日期与 owner；是否阻塞 SH-195/D3/D4 | M2–M5 的 02-03 锚点、D-78 Wave 1/2 范围、LANG-79、SH-230/SH-195 卡与排期行 |
| J-5 | 若 A/C：D4 残留如何记账（新卡/指标/卡面注记），SH-195 整卡与当前窗如何写；若 B：需要哪些新增/重开 ticket，现有 D2/D3 结论是否受影响 | 卡/排期/SH-230、D-84 后当前状态；可执行的更新清单 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/**, test/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
