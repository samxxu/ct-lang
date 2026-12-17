---
id: s1b-early-start
head: 982985d41
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s1b-early-start — S1b 能否在 S1a 核心完成后提前开工

## 争点

S1a 核心现已交付（units / types（含 trait）+ 字段可见性 / 自由函数 / 显式
`features: {}`；`features` 计数与 globals/nodes/imports/locals/calls 属 S1b）。
当前 12-18，12-18～24 源码线仍空（SH-206 仍等 REV）；S1 原窗 12-29～31，
S1b 只要求「不晚于 S2 开工 01-05」。

**能否让 S1b 也在空窗提前开工？**

| 选项 | 内容 |
| --- | --- |
| **甲 提前开工** | S1b 自 12-18 起在空窗做；REV 一来（SH-206/P1）立即让位 |
| **乙 等 S1 原窗** | 12-18～24 不再碰 selfhost 源码线，S1b 等到 12-29 的 S1 窗 |

## 背景与触发

- 触发：B-5（用户指令：排期推进 + 拿不准就 battle）。
- 当前 HEAD：`982985d41`。
- 相关：`battle/s1a-early-start`（只允许 S1a，不得提前做 S1b）、
  `battle/s1-facts-scope`（S1a/S1b 划分）、D-38（12-18～24 源码线实际腾空）、
  D-070（S1b 字段）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | S1a 是否已核心完成 | `docs/planning/s1a-full-audit-export.md` |
| J-2 | S1b 的字段与截止时间 | `battle/s1-facts-scope/verdict.md` |
| J-3 | 12-18～24 源码线的占用状态 | D-38 + SH-206 状态 |
| J-4 | 上次提前授权是否只限 S1a | `battle/s1a-early-start/verdict.md` |
| J-5 | S2 的开工时间 | `master-schedule.md` |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 本 battle 只裁定排期；不改代码/文档。
- 单会话偏离：三席同源。
