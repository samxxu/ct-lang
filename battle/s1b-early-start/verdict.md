---
id: s1b-early-start
head: 982985d41
round: 1
---

# battle/s1b-early-start 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点与关键判断

两席都承认：S1b 是 S2 的硬输入（`nodes`/`globals`），12-18～24 源码线仍空。
分歧只在**前置条件**：REQ 要求 S1a 先有验收登记；DEV 主张 S1a 核心已完成。
本席接受 REQ 的治理条件，同时用记录解决它：**在本裁定内登记 S1a 核心验收**，
然后允许 S1b 提前开工。

## 2 裁定

### 裁定一：S1a 核心验收登记（截至 `982985d41`）

按 `battle/s1a-core-fields` 的范围，S1a 核心 = units / types（struct、union、
enum、trait 含方法）/ 字段可见性 / 自由函数 / 显式 `features: {}`。

- 输入：`battle/s1-facts-scope`、`s1a-core-fields`；实现提交 `b2986e845`；
- 证据：131/131 单元、708 types（181 trait）、182 functions；`check-all` 15 hard
  gates green；`check-seed`、goldens 通过；
- **性能缺口**：全量 ~48s 未达 D-069 的 <5s——按 s1-facts-scope 裁定三，这是
  **S1 的未达标项**（需报告 + 优化项），不阻止 S1a 核心登记。

### 裁定二：允许 S1b 自 12-18 起在空窗提前开工

- 范围：`globals` / `nodes` / `imports` / `locals` / `calls` / `features`（F-ID
  join/标注机制）、inherent 方法与 ADT `variants[]`、trait 泛型实例；
- 让位条件沿用 `s1a-early-start`：REV/REQ 一作出 SH-206 或其他 P1 的插入指示，
  S1b 立即停止；已完成按独立提交交付，不合并半成品；
- S1b 每批提交须能独立通过 check-all/check-seed；不得改 S1a 的 schema 语义；
- S1a 若因验收回修需要源码线，S1b 让位。

### 裁定三：S1 的完成与截止不变

- S1 在 S1a + S1b 都完成前不算完；S1b 不得晚于 S2 开工（01-05）；
- 性能缺口继续留在 S1 报告中，S1b 不得把它标为已解决，除非实测达到目标；
- 12-29 的 S1 原窗不因提前完成而缩水；S1 仍按原验收对象收口。

## 3 未消解

- 性能 <5s 的具体实现路径仍未定（S1 报告已记「独立 audit 路径」方向）；
- S1b 各字段的 schema 形状在同一 `ct-audit/v1` 兼容约束下由 S1b 实现时定，
  不得回改 S1a 已发布的字段语义。

- 裁决：EDITOR（本会话席位）
