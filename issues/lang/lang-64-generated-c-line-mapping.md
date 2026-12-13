# LANG-64 · 生成 C 的 `#line` 调试映射

| 项 | 值 |
| --- | --- |
| 模块 | codegen / debug |
| 定性 | 改进方向：生成 C 指回 `.ct`，不要求保留全部注释 |
| 严重度 | P2 |
| 锚点 | `v1.7.0`，2026-12-11 |
| 状态 | **open** |
| 窗口 | backlog；并入 BOOT-C-QUALITY B3/CQ-1 |
| 来源 | [Antigravity 处置](../../docs/reviews/2026-12-11-antigravity-disposition.md) |

## 1 现象

- ct-ast 丢弃源码注释；
- 生成 C 只有 banner，逐语句 `#line` 覆盖不完整；
- 调试器难以把生成 C 映射回 `.ct`。
- 2026-12-13 bootstrap 审计补充实例（[处置文档](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-3）：仅顶部一条 `#line 1` + ~550 行前置声明使 GCC 行号整体漂移——`StmtMatch.c:1044` 被报为 `StmtMatch.h.ct:1022`、`EmitWriters.c:6149/6260` 被报为 `.h.ct:6117/6228`，诊断与调试映射双重失真。
- **pass-3 全量基线（2026-12-13，方向 H，[D-098](../../docs/decisions/D-098.md)）**：122 个生成 `.c` 全部 3,077 个带注函数实测——零漂移率 **0.1%**（2/3,077）；`|drift|` 中位 **519** 行、p95 **1,920**、max `+9,618`（EmitWriters 助手尾部追加）/ `-1,546`（vtable 前置发射）。**验收目标新增：`p95(|drift|) == 0`（逐函数入口）**。

## 2 目标

- 提高 `#line` 覆盖率；
- 调试器可定位回 `.ct`；
- 不要求保留全部注释；
- 不破坏 goldens/seed 确定性。

## 3 验收

- 代表性语句/表达式有 `#line`；
- 生成 C 调试信息指向 `.ct`；
- goldens/seed 两轮稳定；
- 性能/体积可接受；
- 不改变运行语义。

## 4 不做

- 不保留所有源码注释；
- 不改变生成 C 行为；
- 不把 `#line` 塞进首版 CQ-1。
