# SH-128 · 全项目评审：前后端分层与容量表硬边界

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（分层、内存/表容量；行为保持） |
| 定性 | 架构债 / 静默截断风险 |
| 严重度 | Medium（P2；FR-13 为健壮性） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-12/13；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.9**（v1.3 取消后转 hotfix） |
| 负责人 | ARCH（分层）；DEV（容量表）；REV（边界复核） |
| 依据 | frontend→backend 40 处（32 个 parse 单元依赖 `Memory`）；backend→frontend 178 处；70 个文件级 static 单例；`g_cycle_adj[256][64]` 超限静默截断 |
| 关联 | [SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-127](sh127-full-review-giant-functions-lir-mirror.md) |

## 1 范围

1. **FR-12 分层**：建立共享 `Memory`/`MapTable` 低层模块与 `ParseContext`；禁止 parse 单元直接依赖 backend singletons；逐步减少文件级 static 单例（先列清单，不一次性改）。
2. **FR-13 容量表**：`g_cycle_adj[256][64]` 超出时不静默截断——至少 `fail_at`/诊断；`own_*[4096]` 已 fail 但要给可操作错误。动态化（`Vec`/hash）列为后续 hotfix，先保证不误判。
3. **FR-15 待证**：`bool` 原样发射是否依赖 `<stdbool.h>` 尚无 PoC；若评审方补证成立，并入本卡 P3，不单独立案。

## 2 处置

- 先做 FR-13 的“超限不静默”：改判定为硬错/告警，加夹具；动态化后做。
- FR-12 先产出依赖清单与允许方向，再改一两个 parse 单元；每步保持行为与生成 C 不变。
- 不把 SH-126 的拆分与分层混成一批；SH-126 先拆单元，SH-128 再收窄依赖。

## 3 验收

- 构造 >256 模块 / >64 出边的循环依赖图，编译返回诊断而非静默漏检；正常图不受影响。
- 分层方向清单入文档；新增 frontend→backend 例外必须有注释/卡号。
- `check-all.sh`、`check-seed.sh` 全绿；生成 C 逐字节不变。

## 4 依赖与风险

- FR-12 与 SH-126/SH-127 共用文件，按 SH-126 → SH-127 → SH-128 顺序合并。
- 容量动态化可能影响 seed 内存与性能，需先测 50k/深嵌套基线。
