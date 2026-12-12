# LANG-70 · 内存模型规范

| 项 | 值 |
| --- | --- |
| 模块 | language / docs |
| 严重度 | P1（基础规范） |
| 状态 | **open**（D1–D8 已确认；memory-model 已按 REV 修订，待复核/签） |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | M0：12-15～12-17 |
| 来源 | [MEM-OWN](../../docs/planning/memory-model-roadmap.md) |

## 目标

写 `docs/memory-model.md`，明确：

| 类别 | 语义 | 跨线程 | 释放 |
| --- | --- | --- | --- |
| 值 | 拷贝/移动 | 取决于字段 | 作用域 |
| `own T *` | 唯一作用域所有 | 否 | 自动 |
| `Rc<T>` | 非原子共享 | 否 | 最后引用 |
| `Arc<T>` | 原子共享 | 是 | 最后引用 |
| `Weak<T>` | 非拥有 | 是/否 | 不释放 |
| `Str`/slice | 借用视图 | 只读安全 | 不释放 |
| `T *` | 裸指针 | 由 C 决定 | 手动 |
| `unsafe` | 显式越界 | 调用方 | 手动 |

## 方案与决策

D1–D8 已由 USER 2026-12-12 确认（按推荐方案）。[docs/memory-model.md](../../docs/memory-model.md) 已按 REV 修订（errdefer 单栈、Vec.set、OOM 时态、spec §4.51/§4.71、T3/T5），待 REV 复核、REQ/EDITOR 签收。

## 方案草案

- [LANG-70 内存模型方案](../../docs/design/lang70-memory-model-plan.md)
- D1–D8 已逐项决定；7 项待 REQ/USER 签；
- 本 issue 不因“有方案”自动关闭。

## 验收

- 术语、所有权、借用、OOM、线程、unsafe 全覆盖；
- 与 spec/threading-contract 一致；
- 不含“完整 borrow checker”承诺；
- check-docs 绿。
