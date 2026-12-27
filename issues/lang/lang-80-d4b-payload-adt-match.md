---
id: LANG-80
title: "D4b 载荷 ADT/match 语义债（SH-195 分层收口）：synthetic cast 63→0、payload enum≥6/arm≥50"
status: open
area: lang
severity: P1
opened: 2026-12-27
confirmed-by: battle sh195-d4-caliber C′ + D-109（2026-12-27，REQ+EDITOR 签收；排期/编号由 planning 于 02-03 复核确认）
window: 02-03 锁形复核时定窗（D-104 M2–M5 / D-78 Wave 1/2）
---

# LANG-80 · D4b 载荷 ADT/match 语义债

## 背景

[battle `sh195-d4-caliber`](../../battle/sh195-d4-caliber/verdict.md) 判 C′：SH-195
D4 必须拆成 **D4a 源码形态**（16 域 `switch=0`、`match` 判别已落地）与 **D4b 载荷
ADT/match 语义**。D4a 不是语义完成；当前实测：

- `switch=0`（16 域）；`match=75`，其中 `synthetic_match_cast=63`、非合成构造 12
  （75−63；12 不等于 `payload_match_arms`，后者为 0）；
- `payload_adt_enums=0`、`payload_match_arms=0`（SH-230 目标 ≥6 / ≥50）；
- SH-230 五信号 pin：`63/32/2156/0/0`，只降/只升方向不变，**本卡不重钉**。

本卡是 D4b 的**单一 carrier**，承接 63 个 synthetic cast 的清除路径、payload
enum/arm 目标与 M2–M5 / Wave 1/2 / E6a 的交叉依赖；不进入 SH-195 当前窗的必须
完成集合，也不并入 D2 的 18 处 B/C 挂账（D2 已按 [D-84](../../docs/planning/task-dispatch-2026-12-13.md)
与 D-84 附表收口）。

## 范围

- 清除 `match ((Enum){ .tag = ... })` 合成 cast：建立 63 处清单（`tools/dogfood_metrics.py
  --print` 的 `synthetic_match_cast` per-domain）与逐处替代路径；目标 `0`。
- payload ADT/match 语义：`payload_adt_enums≥6`、`payload_match_arms≥50`；
  与 [D-104](../../docs/decisions/D-104.md) (a)/(b) 的 AST Node 冻结、TIR/LIR
  六行载荷 ADT、M2–M5，以及 [D-78](../../docs/planning/task-dispatch-2026-12-13.md)
  Wave 1/2、E6a、[LANG-79](lang-79-adt-match-ergonomics-wave0.md)、
  [LANG-15](lang-15-qualified-enum-member-value.md) 对齐。
- 度量口径：SH-230/tools 线维护五信号与 pin；本卡不改 63/32/2156/0/0。

## Owner / 到期

- **实施 owner**：D-104 M2–M5 / LANG-79 的 owner（02-03 锁形复核后按实际窗口指派）。
- **度量 owner**：SH-230 / tools 线（`tools/dogfood_metrics.py`、`dogfood-adt-baseline.json`）。
- **验收签收**：REQ + EDITOR。
- **复核点**：02-03 锁形复核确认 D4b 插窗与 owner；此后在 M2–M5 / Wave 1/2 对应
  里程碑报告 `synthetic_match_cast`、`payload_adt_enums`、`payload_match_arms`。
- 02-03 前本卡停在“carrier 登记”；不关闭，不改变 SH-195 当前窗的 D4a 验收。

## 验收（后续）

- [ ] `synthetic_match_cast` 63→0（SH-230 pin 只降；不得借重置 pin 规避）；
- [ ] `payload_adt_enums≥6`、`payload_match_arms≥50`（按 D-104 M2–M5 / D-78 Wave）；
- [ ] 每项替代路径的行为、seed/p88 与对应门禁证据；
- [ ] 02-03 复核点与 owner 记录在卡/排期。
