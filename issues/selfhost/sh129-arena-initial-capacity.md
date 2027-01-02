# SH-129 · arena 首次容量（约 37 MiB）按小输入基线优化

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（编译器内部 arena 容量） |
| 定性 | 性能/内存优化；不改语言与生成物 |
| 严重度 | **Low（P3）** |
| 优先级 | **P3（待基线，不占版本）** |
| 状态 | **verified** |
| 窗口 | **v1.2.6 内实现**（2026-12-04；基线/复测见 §7，REV 复核见 §8；不单占补丁号） |
| 锚点 | `600d3178`（2026-12-02）；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-17；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 文件 | [Arena.h.ct](../../selfhost/ct-ast/ast/Arena.h.ct)、[Limits.h.ct](../../selfhost/ct-ast/symbols/Limits.h.ct) |
| 依据 | `grow_nodes` 首次用 `MAX_NODES`（262144）个 `Node`；旧推算 148 B ≈ 37 MiB，2026-12-04 实测 `sizeof(struct Node)` = 96 B ≈ 24 MiB（§7.1），单行输入也分配满 |

## 1 现状

- `Arena.h.ct` 的 `grow_nodes` 在 `nodecap == 0` 时取 `MAX_NODES`（262144），
  `NODE_LIMIT`（16777216）只是 OOM 安全阀；`CT_ARENA_INIT` 可覆盖首次容量。
- 旧推算 262144 × 148 B ≈ 37 MiB；2026-12-04 实测 96 B → 262144 × 96 B = 24 MiB（§7.1）。首次分配按满容量来，**即使编译一个单行文件也用满**。
- 这是**有意的取舍**：用一次大分配换掉编译期的多次 `realloc` 与增长判断，
  小输入的内存占用不是当前目标。该取舍已写入
  [capacity-limits §2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md#2-初始值)。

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

- [capacity-limits](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md)（容量权威与取舍说明）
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
- [capacity-limits §2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md) 已写「节点池首次容量是有意取舍：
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

## 7 DEV 基线、实现与复测（2026-12-04，基线 `bc9b62c69` / v1.2.6）

> §6 的“基线未到位”是 2026-12-04 审计时点的事实；本节补基线并实现 §3 方向 1。
> front-matter `status` 不动（维持 `open`，等 REV 复核）；未改版本/tag，未 push。

### 7.1 基线（实现前，seed 构建，macOS 26/arm64，Apple clang 21）

- `sizeof(struct Node)` = **96 B**（不是旧文档的 148 B）；
- 首次 `grow_nodes`：`nodecap=0 → cap=262144`，即 **262144 × 96 B = 24 MiB**；
- `realloc` 次数（`grow_nodes` 调用）：1 行 / 10 行 / 100 行均 **1 次**；
- 峰值 RSS（`/usr/bin/time -l`，每档 3 次一致）：1 行 27,376 KiB；
  10 行 27,488 KiB；100 行 27,648 KiB；
- 50k `ct check` 中位：0.203s（与 `perf-sec08` 同口径）。

采集方法：把 `bootstrap/ct-ast/Arena.c` 的 `grow_nodes` 在 `realloc` 前插一行
`fprintf`（只用于测量、未入库），seed 编译后跑三档输入；RSS 用
`/usr/bin/time -l` 的 `maximum resident set size`。

### 7.2 实现（§3 方向 1：降低首次 cap，保留倍增与 `CT_ARENA_INIT`）

`63a87df93`：首次容量改为 `MAX_NODES / 64` = **4096 节点（≈384 KiB）**，
满后仍 2 倍增长到 `NODE_LIMIT`；`CT_ARENA_INIT` 覆盖不变。`MAX_NODES/64`
的形式让 `tools/limits_sync.py` 的镜像仍被使用（`52 caps, 121 mirrors, 0 drift`）。

### 7.3 复测（实现后，同一台机器/同一 `CC`）

| 指标 | 改动前 | 改动后 |
| --- | --- | --- |
| 首次分配 | 24 MiB | 384 KiB |
| 1 行 RSS | 27,376 KiB | **3,200 KiB** |
| 10 行 RSS | 27,488 KiB | **3,296 KiB** |
| 100 行 RSS | 27,648 KiB | **3,456 KiB** |
| 小输入 realloc | 1 | 1 |
| 50k realloc | 1（首块已 262144） | 6（4096→8192→…→131072） |
| 50k 中位 | 0.211s（交错 10 轮） | 0.211s（交错 10 轮，min 0.209 / max 0.215） |

`perf-sec08` 复跑两次均绿：50k 0.212–0.228s，t25/t12.5 1.82–1.85×，
t50/t25 1.85–1.93×（阈值 2.2× / 5s）。生成 C 与用户语料逐字节不变由
`check-ast` / `check-warnings` / `check-seed` 覆盖。

### 7.4 验收对照

| 卡片 §4 判据 | 结果 |
| --- | --- |
| 三档小输入 RSS/分配量/`realloc` 次数入卡 | §7.1 |
| 目标以基线为参照、改动后 RSS 明显下降 | 27.4 MiB → 3.2–3.5 MiB（约 8.5×） |
| 50k 不慢于改动前、`perf-sec08` 不回归 | 交错 10 轮 0.211s = 0.211s；三档绿 |
| 生成 C 与语料逐字节不变 | `check-ast` / `check-warnings` |
| `check-seed.sh` 两轮、`limits_sync --check` 绿 | 均绿 |

红证：`acc377f2b`（`test/ast/p129_arena.sh` 在 baseline 上 3 档全红，27.4 MiB）；
绿证：上述复测 + `p129_arena: OK`。

## 8 收口（VERIFIED，2026-12-04）

> REV 独立复核通过，front-matter 转 `verified`。版本仍 `1.2.6`；未改 `MAX_NODES` /
> `NODE_LIMIT` 常量本身，未 bump、未 tag。

### 8.1 复核依据

- 完整报告：[2026-12-04-fullrev-leftovers-rev.md](../../docs/reviews/2026-12-04-fullrev-leftovers-rev.md)
  §7「SH-129：arena 首次容量」，结论为**通过、可转 `verified`**。
- 报告 §7.1 的三档 RSS（改前 `1db2ea75d` / 改后 HEAD，同机同 `CC`、seed 构建）：

| 输入 | 改前 | 改后 | 比值 |
| --- | --- | --- | --- |
| 1 行 | 26.8 MiB（28,065,792 B） | 3.1 MiB（3,276,800 B） | 8.56× |
| 10 行 | 26.9 MiB（28,164,096 B） | 3.2 MiB（3,391,488 B） | 8.30× |
| 100 行 | 27.0 MiB（28,344,320 B） | 3.4 MiB（3,538,944 B） | 8.01× |

- `p129_arena` 三次中位：**3184 / 3264–3280 / 3440 KiB**，与 §7.1 的
  「27,376 → 3,200 / 3,296 / 3,456 KiB」同量级；`CT_ARENA_INIT=262144` 仍能分配旧容量，
  覆盖口未移除。
- 首次 `grow_nodes`：**cap=4096**（`MAX_NODES/64`），50k 共 6 次
  （4096→8192→16384→32768→65536→131072），与 §7.2 一致。
- 50k 不回归：交错 10 轮 `pre 0.207s` vs `new 0.207s`，`ratio 0.999`；
  `perf-sec08` 的 50k 0.204s、1.99×/1.99× 同口径。
- `tools/limits_sync.py --check` → `52 caps, 121 mirrors, 0 drift`；
  `check-seed.sh` → 95 .c + 97 .h 两轮逐字节一致。

### 8.2 证据链映射（HEAD 链）

§7.2/§7.4 引用的 `63a87df93`（实现）与 `acc377f2b`（红证）来自旁支 `issue/fullrev`；
本 worktree 的等价提交为 `fc630e4d0`（实现）与 `cde52394b`（红证），树逐字节相同
（[fullrev 报告 §9](../../docs/reviews/2026-12-04-fullrev-leftovers-rev.md)）。收口按
HEAD 链记为：红 `cde52394b` → 实现 `fc630e4d0`；不把旁支 sha 当作本分支祖先。

### 8.3 结论

卡片 §4 的验收项（基线、目标、50k 不回归、生成 C 不变、`check-seed` 两轮）全部满足，
REV 复核通过，状态置 **`verified`**。本卡**不占版本**：arena 改动进入 `v1.2.6` 之后的
仓库树，不单独 +PATCH，也没有 tag。
