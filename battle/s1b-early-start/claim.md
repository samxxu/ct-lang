# battle/s1b-early-start 主张席（DEV）— 采甲：S1a 核心已交，空窗继续做 S1b

## 立场摘要

**采甲**。S1a 核心已完成并 `check-all` 全绿（units / types含trait / 字段可见性 /
自由函数 / `features:{}`；features 计数与 globals/nodes/imports/locals/calls 按
裁定属 S1b）。12-18～24 的源码线仍然空着，S1b 的截止是 01-05；
**让 S1b 在同一个空窗提前开工**，条件沿用上次：REV 的 P1 一插队就立即让位。

## E1 — 命令与原始输出

```console
$ date '+%Y-%m-%d %H:%M %z'
2026-12-18 03:09 +0700

$ sed -n '3,4p' docs/planning/s1a-full-audit-export.md
- 状态：**S1a 草稿已实现**；S1 未完成（S1a 完成后仍需 S1b 的 D-070 剩余字段）
```

```console
$ grep -n 'S1b' battle/s1-facts-scope/verdict.md
45:- **S1b（紧随 S1a，不得晚于 S2 开工 01-05）**：补齐 `globals` / `nodes` /
47:- **S1 的完成 = S1a + S1b**。...
```

## E2 — 锚点

- **【核心】** `docs/planning/s1a-full-audit-export.md:4`：S1a 草稿已实现，S1 未完成
  仅因 S1b；
- **【核心】** `battle/s1-facts-scope/verdict.md:45-47`：S1b 字段与 01-05 截止；
- **【支持甲】** `docs/planning/task-dispatch-2026-12-13.md:45`（D-38）：12-18～24
  源码线实际腾空；`docs/planning/master-schedule.md:37-38`：S1 原窗 12-29～31、
  S2 01-05；
- **【不利于甲，承认】** `battle/s1a-early-start/verdict.md:30-31,42-44`：
  上次明确「不得提前做 S1b」，本次是变更该边界，不是沿用。

## E3 — 可证伪预测

若甲正确：

1. S1b 的 base 字段（至少 globals / imports / nodes）能在 12-29 前出现并保持
   check-all 绿；
2. REV 一旦放行 SH-206，S1b 按批让位，已交部分独立可回滚；
3. S1a 的 traits/features:{} 不被 S1b 改动破坏（普通 model 回归仍绿）。

## E4 — 代价量化

| 方案 | 空窗利用 | 风险 |
| --- | --- | --- |
| **甲 提前** | 11 天不空转，S2 依赖更早凑齐 | S1a 验收若有回修，S1b 需让位；切换成本 |
| 乙 等窗 | 11 天无产出 | S2 的 `nodes`/`globals` 输入晚到 |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点：**「S1a 只是『草稿已实现』，正式验收还在 12-29；性能 48s 未达
<5s，features 为空；在 S1a 验收前启动 S1b 会把未验收的上游当基线。」**

**这个论点成立，我接受它的条件**：S1b 的开工以「S1a 核心验收登记」为前提；
本次 battle 可把 S1a 核心按 `s1a-core-fields` 的范围登记为完成（features 空是
S1b 的既定归属，不是 S1a 缺口）。S1b 期间不改 S1a 的 schema 语义，性能缺口
继续留在 S1 报告；若 S1a 需要回修，S1b 让位。

- 席位：DEV（本会话，单会话偏离见 `question.md`）
