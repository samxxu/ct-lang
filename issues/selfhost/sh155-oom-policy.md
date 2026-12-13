# SH-155 · core OOM 行为不一致

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` |
| 严重度 | P2 |
| 状态 | **open** |
| 窗口 | **F6：12-18～12-24（P2）** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-5 |
| 关联 | 2026-12-13 bootstrap 审计新增：`Vec::push` 容量倍增上限缺失另立 [SH-188](sh188-vec-push-cap-overflow.md)（guard 归 SH-188，abort/return-0 不一致仍归本卡）；scratch 无界增长见 [SH-190](sh190-scratch-unbounded-growth.md) |

## 现象

不同核心类型 OOM 行为不一致：

- `Vec::from` / `Map` header 分配：`abort()`；
- `Map` growth：返回 0；
- `String`：返回 `{0,0}`；
- 其他路径可能返回零值。

## 目标

- 统一策略：可恢复返回空句柄，或明确 abort；
- 文档写明每类 API 的 OOM 契约；
- 不静默产生半初始化对象。

## 验收

- 每个 owning 容器/字符串 API 的 OOM 行为表；
- 至少一个 OOM 注入夹具；
- 不改变正常路径；
- 与 `Result`/`Option` 错误通道不冲突。
