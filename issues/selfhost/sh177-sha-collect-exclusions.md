# SH-177 · `sha_collect` 排除 vendor/.ctcache 且跟随 symlink

| 项 | 值 |
| --- | --- |
| 模块 | pkg / store |
| 严重度 | **P2** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（tools 线，master-schedule §5.2） |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-3 |

## 现象

`sha_collect`：

- 任意深度跳过 `vendor`、`.ctcache`；
- 用 `stat()` 跟随 symlink；
- dangling symlink/FIFO 被忽略；
- 与 `pkgo_copy_tree` 的 `lstat` 不一致。

在 store 放 `vendor/injected.h.ct` 或 dangling link，`ct verify` 仍绿。

## 修复

- 用 `lstat`；
- store 中 symlink/非普通文件 → verify 红；
- 只允许排除顶层 `.git`；
- `vendor`/`.ctcache` 若确需排除，必须固定规则并文档化。

## 验收

- 注入 `vendor/`、`.ctcache/`、dangling link 负例红；
- 正常 store 绿；
- 空目录/权限保持不变。
