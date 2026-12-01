# SH-127 · 全项目评审 P1：巨型函数与 LIR/emitter 镜像谓词

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（可维护性重构；行为保持，不改语言/ABI/诊断） |
| 定性 | 架构债 / 回归面 |
| 严重度 | **High（P1）** |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-01/FR-02；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.8**（v1.3 取消后转 hotfix；在 SH-126 B3/B4 之前） |
| 负责人 | DEV（拆分）；ARCH（谓词边界）；REV（对拍复核） |
| 依据 | `parse_postfix` 约 1658 行、`parse_primary` 1509、`build_main` 1299；LIR 6 处“必须与 emitter 的 `sb_*` 一致” |
| 关联 | [SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-94](sh94-giant-units-duplicate-constants.md)、[OO 分析](../../docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) |

## 1 范围

1. **FR-01 巨函数**：先拆 `Parse/Expr.h.ct::parse_postfix`，按表达式形态拆子函数/表驱动；再评估 `parse_primary`、`Module::build_main`、`Lower::lw_one_stmt`。不按文件行数硬切，按职责边界切。
2. **FR-02 镜像谓词**：把 LIR 与 emitter 的 `sb_*` 共享判定抽到单一谓词单元；若暂不抽，必须加 AST/LIR 对拍 fixture，覆盖 `lw_tir_rhs_place`、`lw_container_body`、`lw_ret_unsafe_place` 对应路径。

## 2 处置

- 先出拆分设计（职责、输入输出、错误路径），再在 `/tmp` 做等价原型；仓内只做搬移，不改行为。
- 每拆一个函数，保持生成 C 与诊断逐字节不变；新增入口必须有单测或 fixture。
- `parse_postfix` 单独一个 PR；后续函数按回归风险排序，不一次性大改。

## 3 验收

- `check-all.sh` 硬门禁全绿；`check-seed.sh` 两轮字节一致。
- 拆分前后 `--emit-c` 逐字节一致；错误诊断码/位置不变。
- FR-02 对拍 fixture 覆盖三个谓词；任一 AST/LIR 分支改动必须同时跑对拍。
- 函数行数目标：`parse_postfix` 降到 ≤400 行；其余被拆函数 ≤500 行（不追求数字，优先职责边界）。

## 4 风险与依赖

- 与 SH-126 共用 `Parser`/`Lower`/`EmitExpr`，必须排在 SH-126 对应批次之前或作为其前置；与 Q-7 冲突时 Q-7 先做。
- 拆分期间 seed 必须每批重生；禁止手改 `bootstrap/`。
