# LANG-70 · 内存模型规范

| 项 | 值 |
| --- | --- |
| 模块 | language / docs |
| 严重度 | P1（基础规范） |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | M0：12-15～12-17 |
| 来源 | [MEM-OWN](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) |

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

D1–D8 已由 USER 2026-12-12 确认（按推荐方案）。[docs/memory-model.md](../../docs/memory-model.md) 已按 REV 修订（errdefer 单栈、Vec.set、OOM 时态、spec §4.51/§4.71、T3/T5），REV 终审 verified（commit `ef2a32d48`）；EDITOR 2026-12-12 签收。

## 方案草案

- [LANG-70 内存模型方案](https://github.com/samxxu/ct-governance/blob/main/docs/design/lang70-memory-model-plan.md)
- D1–D8 已逐项决定；7 项已由 EDITOR 2026-12-12 签收（见 docs/memory-model.md §13/§14）；
- 本 issue 不因“有方案”自动关闭。

## 验收

- 术语、所有权、借用、OOM、线程、unsafe 全覆盖；
- 与 spec/threading-contract 一致；
- 不含“完整 borrow checker”承诺；
- check-docs 绿。

## 签收（2026-12-12）

- REV 终审 **verified**：commit `ef2a32d48`；`docs/memory-model.md` 201 行。
- EDITOR `judge-p39-2` **accepted**：本文件整体；OOM abort + SH-155 改判；不引入 `Send`/`Sync`；LANG-71 调用边界；LANG-62 边界；LANG-67 M2/2.0。
- 非阻断：T2b（spec 逐节链接）、T4（glossary/memory-guide 后补）、ACC 豁免（memory-model §12）。
