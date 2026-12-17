---
id: s1-facts-scope
head: bf3d534e0
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s1-facts-scope — S1 的「schema v1 全量 facts」交什么、由谁产出

## 争点

D-070 已 accepted 的 schema v1 覆盖事实：`types` / `functions` / `globals` /
`nodes` / `features`（顶层 `schema: "ct-audit/v1"`，逐 `units[]`）。
而编译器今天能产出的是 `--emit-model`：**按单元**输出 `structs` / `enums` /
`functions`（字段可见性与 loc 已修），没有 imports / globals / nodes / locals /
calls，也没有全量（一次只描述入口单元）。

S1 的排期是 **12-29～31（3 天）**，交付写作「schema v1 全量 facts」。
需要裁定 S1 究竟交什么：

| 选项 | 内容 | 主要代价 |
| --- | --- | --- |
| **甲 一次交齐** | S1 在 3 天内产出 D-070 全字段的 schema v1（含 nodes/globals/locals/calls），由编译器新导出 | 需要新的全量事实导出层；3 天风险极高；S2/S3 无缓冲 |
| **乙 分层交付** | S1 交 schema **1.0 核心事实**（units / types / functions / 字段可见性 / features，**全量 128 单元**）；`globals` / `nodes` / `imports` / `locals` / `calls` 以 D-070 允许的 **schema minor 1.1** 在 S2 开工前补齐 | S1 的「全量 facts」是阶段性口径，需要把缺口写清楚 |
| **丙 外部扫描** | 用 Python 扫描器直接产出全量 facts | 违反 D-069「不引入第二套 parser/typechecker」 |

## 背景与触发

- 触发：B-5（用户指令：排期推进 + 拿不准就 battle）。
- 当前 HEAD：`bf3d534e0`。
- 相关：D-069（事实来自编译器、不引第二套 parser）、D-070（schema v1 字段与
  「新增节点/字段升 schema minor」）、D-075（S0→S1 依赖）、S0 报告
  （`docs/planning/s0-audit-spike-report.md`）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | D-070 要求的字段集与「可加 minor」条款的原文 | grep D-070 |
| J-2 | 编译器当前能产出的事实（键、粒度、是否全量） | `--emit-model` 实测 |
| J-3 | 产出必须来自编译器这一约束 | D-069 原文 |
| J-4 | 全量 audit 的性能目标 | D-069 原文 |
| J-5 | S1 窗口与依赖 | `feature-audit-rollout.md` / D-075 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5；本 battle 只裁定交付边界，不改代码。
- **单会话偏离**：三席同源。
