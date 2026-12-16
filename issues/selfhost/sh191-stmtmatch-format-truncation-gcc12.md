# SH-191 · StmtMatch pattern 缓冲 `-Wformat-truncation`（GCC 12；check-seed 门工具链脆弱）

| 项 | 值 |
| --- | --- |
| 模块 | grammar / StmtMatch |
| 严重度 | **待复核**（GCC 12 环境未本地可得；clang 无警告） |
| 状态 | **open** |
| 触发 | CI 增加 GCC 12 job 或受控 Linux 容器复核：确认警告存在 → 修复（并入快赢包节奏）；确认不存在 → 记录环境差异并关闭 |
| 窗口 | **02-07～02-08**（随 [SH-189](sh189-c99-conformance-emit.md) 同窗；D-24 2026-12-16 USER 批准定序） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-2（外部报告 P1-2；本地 clang 复核无警告） |

## 现象（引文属实，警告待复核）

`bootstrap/ct-ast/StmtMatch.c:987` `char lit[64]`、`:1025` `char cview[MAX_TEXT]`、
`:1033` `snprintf(lit, sizeof(lit), "'%s'", cview)`。外部报告称 GCC 12 在此报
`-Wformat-truncation`，导致独立 `check-seed.sh`（要求 plain cc warning-free，
[check-seed.sh:169](../../selfhost/check-seed.sh)）FAIL。本机（clang 21）
`-Wformat=2` 0 警告、check-seed 全绿。

## 附带元问题

`check-seed.sh` 的 warning-free 门未钉工具链：clang 绿 / GCC 12 可能红——
门禁跨编译器结论不可迁移。复核时一并评估是否为 CI 增加 GCC 版本钉。

## 修复方向（确认后）

`cview` 收窄至实际字面量上限（如 `char cview[60]`），或 `lit` 扩至
`char lit[MAX_TEXT + 4]`。

## 验收（确认后）

- GCC 12 下 check-seed warning-free 绿；
- 语义不变：seed 两轮逐字节；`check-all` 绿。
