# battle/s1b-early-start 反对席（REQ）— 采乙：S1a 验收登记前不启动 S1b

## 立场摘要

**采乙**。`s1a-early-start` 只批准了 S1a；当时明确写了「不得提前做 S1b 的
globals/nodes/imports/locals/calls」。S1a 现在只是「草稿已实现」，性能 48s
未达 D-069、`features` 仍为空（尽管归 S1b），还没有正式验收；
在 12-29 窗口之前就开 S1b，等于把未验收的 S1a 当作基线。

## E1 — 命令与原始输出

```console
$ sed -n '30,31p' battle/s1a-early-start/verdict.md
- 工作范围限 `battle/s1-facts-scope` 的 **S1a 核心**（编译器侧单次全量路径 +
  核心事实）；不得提前做 S1b 的 `globals/nodes/imports/locals/calls`；
```

```console
$ sed -n '40,47p' battle/s1-facts-scope/verdict.md
- **S1b（紧随 S1a，不得晚于 S2 开工 01-05）**：补齐 `globals` / `nodes` /
  `imports` / `locals` / `calls` 等 D-070 剩余字段，...
```

## E2 — 锚点

- **【核心】** `battle/s1a-early-start/verdict.md:30-31`：提前授权只到 S1a；
- **【核心】** `battle/s1-facts-scope/verdict.md:40-47`：S1a/S1b 分步且 S1 在两步
  都完成前不算完；
- **【核心】** `docs/planning/s1a-full-audit-export.md:4`：S1 未完成；
- **【不利于我，承认】** 12-18～24 确实空着；S1b 的 `nodes` 是 S2 的输入，
  提前做在产出上有利；S1b 的 01-05 截止也是硬约束。

## E3 — 可证伪预测

若乙正确：

1. 12-29 前若 S1a 验收出回修，S1b 已写入的 schema 会受牵连；
2. S1a 的性能 <5s 目标在 12-29 窗口仍可能吃掉源码线；
3. S1b 在 12-29 开始也不迟：S2 在 01-05，仍有 7 天。

## E4 — 代价量化

| 方案 | 时间/风险 |
| --- | --- |
| **甲 提前 S1b** | 省最多 11 天；但 S1a 未验收 + 性能缺口叠加，回修风险 |
| 乙 等 12-29 | 损失 11 天空窗；S2 01-05 仍来得及 |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：**「S1a 核心已交、check-all 绿；S1b 字段是 S2 的硬输入；
空窗不浪费（D-19），且可带条件让位。」**

**「S1b 字段是 S2 的硬输入」我承认**；但「S1a 草稿已实现」不等于 S1a 验收完成。
我的底线是：**S1b 只有在 S1a 的验收登记（含性能缺口处置）完成后才能开工**；
不是凭一句「草稿已实现」就把未验收的阶段当基线。若 REQ/EDITOR 现在签 S1a 的
验收登记，我不反对在 12-18 启动 S1b。

- 席位：REQ（本会话，单会话偏离见 `question.md`）
