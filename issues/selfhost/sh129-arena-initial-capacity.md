# SH-129 · arena 首次容量（约 37 MiB）按小输入基线优化

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（编译器内部 arena 容量） |
| 定性 | 性能/内存优化；不改语言与生成物 |
| 严重度 | **Low（P3）** |
| 优先级 | **P3（待基线，不占版本）** |
| 状态 | **open** |
| 窗口 | **待基线**（评审方小输入基线到位后搭 `v1.2.6` tag，不单占补丁号；先接受现状） |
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

## 6 基线/状态记录（REV/EDITOR，2026-12-04，基线 `d4e7b5990` / v1.2.6）

> 本次只记录状态与缺口，**不实现容量优化**：不改 `MAX_NODES`、不改增长策略、不改 Arena 代码。
> 完整报告：[2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §9。

### 6.1 代码与文档现状（复核）

- `selfhost/ct-ast/runtime/arena/Arena.h.ct:235-258` 的 `grow_nodes`：
  `nodecap == 0` 时优先 `CT_ARENA_INIT`（>0），否则 `MAX_NODES`；之后每次 `nodecap * 2`，
  上限 `NODE_LIMIT`；`cap < 8` 抬到 8。
- `Arena.h.ct:19-20`、`frontend/sym/Limits.h.ct:39,72`：`MAX_NODES = 262144`、
  `NODE_LIMIT = 16777216`；`sizeof(struct Node) = 148 B` → 首次约 37 MiB。
- [capacity-limits §2](../../docs/planning/capacity-limits.md) 已写「节点池首次容量是有意取舍：
  拿内存换分配次数，`CT_ARENA_INIT` 可覆盖」，并指向本卡。

### 6.2 基线是否到位：未到位

| §4 所需基线 | 现状 |
| --- | --- |
| 单行 / 10 行 / 100 行 `ct check` 的峰值 RSS | **未记录**；capacity-limits 与本卡都没有这三个数 |
| 首次 `grow_nodes` 的分配量 | 只有静态推算 262144 × 148 B ≈ 37 MiB，**无实测** |
| `realloc` 次数 | **未记录**（需要 malloc 跟踪或计数器） |
| 50k `ct check` 中位（不回归参照） | 评审报告有一次约 0.21s；本卡未收录。且 HEAD 上 `perf-sec08` 因 SH-128 的 256 行 cycle 窗口直接失败（见 [TEST-29](../testing/test29-perf-sec08-threshold.md) §7），当前无法产出同口径数值 |

### 6.3 窗口漂移

同一件事三处窗口不一致，且 v1.2.6 已发布但基线未到：

| 位置 | 写法 |
| --- | --- |
| 本卡 `窗口` 行 | 待基线（到位后搭 `v1.2.6` tag） |
| `docs/planning/capacity-limits.md:53-54` | 「v1.2.2，先由评审方给基线再定目标」 |
| `docs/roadmap.md:245` | 「v1.2.17 / 待基线」 |

**建议（REQ）**：统一为「待基线，不占版本」，删掉已过期的 `v1.2.6` / `v1.2.2` / `v1.2.17` 落点。

### 6.4 待办

1. 评审方按 §2 采集：单行 / 10 行 / 100 行 `ct check` 的峰值 RSS、首次分配量、`realloc` 次数，
   同机同 `CC` 同优化参数；CI 环境另记一组（负载更抖）。
2. 先解除 `perf-sec08` 与 cycle 窗口的冲突，再记录 50k 中位，作为不回归参照。
3. 基线入卡后才按 §3 选策略（小初值 / 按需增长 / 保留 `CT_ARENA_INIT`），并补红绿证据。
4. 改动后按 §4 验收：小输入 RSS 明显下降、50k 不慢于改动前、生成 C 与语料逐字节不变、
   `check-seed.sh` 两轮一致、`limits_sync.py --check` 绿。

**状态：保持 `open`（blocked-by：小输入基线未到；不占版本）。**
