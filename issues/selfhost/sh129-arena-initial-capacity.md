# SH-129 · arena 首次容量按小输入基线扩张

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（`runtime/arena`；行为保持，不改语言 / ABI / 诊断） |
| 定性 | 内存占用 / 容量按需 |
| 严重度 | Low（P3；用户改判为 **v1.2.2** 补丁） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-17；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.2** |
| 负责人 | DEV（arena）；REV（小输入基线）；ARCH（容量口径） |
| 依据 | `Arena::grow_nodes` 首次按 `MAX_NODES=262144` 分配，小输入也占约 37 MiB；SH-42 已把静态数组改为 `calloc`，但首次容量仍是满额 |
| 关联 | [SH-42](sh42-arena-static-footprint.md)（静态数组 → `calloc`，已 `verified`）、`selfhost/ct-ast/runtime/arena/Arena.h.ct`、`selfhost/ct-ast/frontend/sym/Limits.h.ct` |

## 1 范围

1. **基线先行**：由评审方给出小输入（空程序 / hello）的峰值 RSS 与 `ct check` 时延基线；没有基线不动默认容量。
2. **按需扩张**：把首次 `grow_nodes` 的默认容量从 `MAX_NODES` 改为小初始容量（如 8K），沿用现有倍增 `realloc` 与 `CT_ARENA_INIT` 覆盖；`NODE_LIMIT` 上限与失败语义不变。
3. `strpool` 同样按需；不改 `Node` 布局、生成 C、诊断码、ABI；不改 L0/L1/L2；不手改 `bootstrap/`。

## 2 处置

- 先在 `/tmp` 用 `CT_ARENA_INIT` 验证小容量 + 倍增的等价性，再改默认值。
- 改动只落 `runtime/arena/Arena.h.ct`；改后 `gen-seed.sh` 重建并跑 `check-seed.sh` 两轮。
- 若基线显示固定容量不是主要占用，先记录结论再决定是否继续；不为数字强行改。

## 3 验收

- 小输入峰值 RSS 相对基线下降且不回升；全量语料可编译。
- 50k struct 的 `ct check` 不劣于基线（`perf-sec08` 仍绿）。
- `check-all.sh` 全绿；`check-seed.sh` 两轮字节一致；生成 C 逐字节不变。

## 4 风险与依赖

- 依赖评审方小输入基线，是 `v1.2.2` 的前置；无基线只能停在规划。
- `Arena` 是 `pub struct`；本卡只改默认容量、不改字段形状，自举风险低于 SH-42。
