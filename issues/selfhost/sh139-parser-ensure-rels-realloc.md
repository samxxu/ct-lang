---
id: SH-139
title: "Parser::ensure_rels 二次 realloc 失败留下悬空指针"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: REVIEW-bootstrap-c-2026-12-05
window: "v1.3.8 资源路径修复合集"
---

# SH-139 · `ensure_rels` 二次 realloc 失败

## 来源

[2026-12-05 bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md)
P1-2；[2026-12-08 复核](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md)。

## 现状

`selfhost/ct-ast/grammar/Parser.h.ct:1281-1308`：

- 第一次 `realloc(self->p->tables.rels)` 成功后，`grown` 尚未写回
  `self->p->tables.rels`；
- 第二次 `realloc(self->p->state.rel_line)` 失败时直接
  `return ps_fail(...)`；
- 此时 `grown` 泄漏，原来的 `rels` 已被第一次 `realloc` 释放/移动，
  `self->p->tables.rels` 仍指向旧地址，形成悬空指针。

## 影响

只在 OOM 路径触发，但一旦触发，后续访问 `rels` 可能崩溃；修复应保证
两段扩容都成功后再提交指针。

## 修复要求

- 两次分配都成功后统一提交 `rels` / `rel_line` / `relcap`；
- 任一失败释放已分配的 `grown`/`lines`，旧指针保持有效；
- 不改变正常路径。

## 验收

- OOM 注入负例（或可证明的分配失败路径）不产生悬空/泄漏；
- 既有 parser/import 回归绿；
- 不直接改 `bootstrap/**`。
