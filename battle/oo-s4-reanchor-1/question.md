---
id: oo-s4-reanchor-1
head: bba1496b5
trigger: B-5
proposer: REQ
opposition: DEV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/oo-s4-reanchor-1 — OO S4–S7 + SH-182 重锚：M5 后串行（A）vs 与 M3 并行（B）vs 维持 02-23 原序（C）

## 争点

OO S4–S7 恢复窗写"02-23 起"（USER 方案 1，2026-12-13），SH-182 为"S3 收口后、S4 开工前"相对窗。D-72/D-77 顺延链把 M3/LANG-77 排到 02-20～03-16——**OO 恢复窗与 M3 窗正面重叠**，且该重叠在 D-72 批准时未逐行核对。REQ 主张 **A：OO S4–S7 串行后移至 M5 之后**（SH-182 保持 S4 前相对窗）；DEV 反对席需证伪。C（维持 02-23、M3 整体后移）与 B（并行）是替代方案，A/B 均失效时按 §7.10 出口另议。

## 背景与触发

- 触发：B-5（USER 2026-12-31 指令："这些未定的问题，你 battle 确定一下吧"）。
- 当前 HEAD：`bba1496b5`。
- 相关 Issue/CR：[master-schedule §5.2 L112/L139/L140](../../docs/planning/master-schedule.md)、[oo-refactor-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md)、[SH-182 相对窗行](../../docs/planning/master-schedule.md)。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 方案不制造同源码面双大改并行（M3 动 emit/grammar/lir vs OO 方法解析/类型系统） | 双卡面对照 |
| J-2 | LANG-62 实施（M4 窗）与 S7 收口解耦成立（row 140 旧账 superseded） | 调度表两行对照 |
| J-3 | 关键路径核心收益（D-104 旗舰 + unsafe 边界 = M3）不被延后 | D-104/调度对照 |
| J-4 | 与轮次制兼容（同轮同面双大改的红率风险可控） | 试行报告教训对照 |
| J-5 | OO 线内容零变更（USER 方案 1 已批，只重锚日期） | oo-refactor-schedule 对照 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | DEV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
