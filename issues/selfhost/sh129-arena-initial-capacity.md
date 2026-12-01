# SH-129 · arena 首次容量（约 37 MiB）按小输入基线优化

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（编译器内部 arena 容量） |
| 定性 | 性能/内存优化；不改语言与生成物 |
| 严重度 | **Low（P3）** |
| 优先级 | **P3（v1.2.17）** |
| 状态 | **open** |
| 窗口 | **v1.2.17**（基线未到，让位给 [LANG-48](../lang/lang-48-adt-ctor-literal-binding.md) 的 v1.2.2；先接受现状，基线到位后再优化） |
| 锚点 | `600d3178`（2026-12-02）；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-17；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 文件 | [Arena.h.ct](../../selfhost/ct-ast/runtime/arena/Arena.h.ct)、[Limits.h.ct](../../selfhost/ct-ast/frontend/sym/Limits.h.ct) |
| 依据 | `grow_nodes` 首次用 `MAX_NODES`（262144）个 `Node`；`sizeof(struct Node)` 148 B，约 37 MiB，单行输入也分配满 |

## 1 现状

- `Arena.h.ct` 的 `grow_nodes` 在 `nodecap == 0` 时取 `MAX_NODES`（262144），
  `NODE_LIMIT`（16777216）只是 OOM 安全阀；`CT_ARENA_INIT` 可覆盖首次容量。
- 262144 × 148 B ≈ 37 MiB。首次分配按满容量来，**即使编译一个单行文件也用满**。
- 这是**有意的取舍**：用一次大分配换掉编译期的多次 `realloc` 与增长判断，
  小输入的内存占用不是当前目标。该取舍已写入
  [capacity-limits §2](../../docs/planning/capacity-limits.md#2-初始值)。

## 2 决策前置（先基线，后目标）

本卡**不在拿到基线前设定目标数字**。评审方先给出小输入基线，入卡后才排实现：

- 输入：单行、10 行、100 行的 `ct check`（同一台机器、`CC` 与优化参数固定）。
- 指标：进程峰值 RSS、首次 `grow_nodes` 的分配量、`realloc` 次数。
- 同时记录 50k `ct check` 的中位时间，作为不回归的参照（与 `perf-sec08` 同口径）。

基线数字由评审方写入本卡「基线」小节后，才允许改 `MAX_NODES` 或改增长策略；
在此之前保持现状，不为了“看起来省内存”提前调参。

## 3 候选方向（基线后择一或组合）

1. 降低首次 `cap`（例如按源码字节数估算，或固定小初值），保留倍增到 `NODE_LIMIT`。
2. 首次 `alloc` 才按需增长，避免完全没有节点的运行也分配 37 MiB。
3. 保留 `CT_ARENA_INIT` 作为覆盖口。

## 4 验收

- 评审方基线（三种小输入的 RSS / 分配量 / `realloc` 次数）已入卡。
- 目标以基线为参照给出；改动后小输入 RSS 明显下降。
- 50k `ct check` 不慢于改动前（`perf-sec08` 阈值不回归，仍 ≤ 5s、倍率照旧）。
- 生成 C 与用户语料逐字节不变；`check-seed.sh` 两轮字节一致；`limits_sync.py --check` 绿。

## 5 关联

- [capacity-limits](../../docs/planning/capacity-limits.md)（容量权威与取舍说明）
- [SH-109](sh109-max-funcs-capacity.md)（动态容量样板）
- [perf-sec08](../../test/security/perf-sec08.sh)（50k 性能护栏）
