# LANG-67 · `Box` 改名/RC 语义与 `Arc`/`Weak`

| 项 | 值 |
| --- | --- |
| 模块 | core / memory model |
| 严重度 | P2（API 设计） |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [现代性评估](../../docs/reviews/2026-12-11-antigravity-modernity-evaluation.md) |

## 背景

`Box<T>` 实际是共享引用计数，与 Rust `Box`（唯一所有权）命名冲突。  
`refs` 非原子，跨线程共享是数据竞争；无 `Weak<T>`。

## 目标

- `Box<T>` → `Rc<T>`（或明确 move-only `Box` + `Rc`）；
- 增加 `Arc<T>`（原子）与 `Weak<T>`；
- 文档写清 Send/Sync 边界；
- 不静默让非原子句柄跨线程。

## 验收

- 命名/API 迁移方案；
- 现有代码兼容/弃用窗；
- `Rc`/`Arc`/`Weak` 正例；
- 非原子跨线程负例；
- 不改变 C ABI 布局，除非 MAJOR。
