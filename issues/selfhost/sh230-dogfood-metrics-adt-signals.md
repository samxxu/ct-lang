---
id: SH-230
title: "dogfood_metrics 五信号升级：真实 ADT/match 质量度量（含注释剥离）"
status: open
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
