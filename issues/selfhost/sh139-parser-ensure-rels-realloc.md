---
id: SH-139
title: "Parser::ensure_rels 二次 realloc 失败留下悬空指针"
status: verified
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

## 红证（DEV，2026-12-08）

`baseline: 60eb95786`（SH-140 修复后、SH-139 修复前）。

`ensure_rels` 只在 OOM 触发，没有可移植的分配失败注入；按 issue
「或可证明的分配失败路径」用静态所有权形状探针
`test/ast/sh139_ensure_rels_realloc.sh` 断言修前形状不成立：

```console
$ sh test/ast/sh139_ensure_rels_realloc.sh
FAIL sh139: ensure_rels ownership shape is unsafe
  - ensure_rels still calls realloc on a live table; an OOM in the second growth
    leaves the first table moved/freed and the new block lost
  - both replacement blocks must be fresh mallocs (rels and rel_line)
  - the grown rels block is not freed when the rel_line allocation fails
  - the lines block is not freed on a later failure path
  - the old rels block is never released after the new block is ready
  - the old rel_line block is never released after the new block is ready
rc=1
```

## 处置（DEV，2026-12-08）

`fixed` 主张：`ensure_rels` 不再对活表 `realloc`。两块新表都用
`malloc`，从旧表逐项复制，旧 `rels` / `rel_line` 保持有效直到两个新块都
就绪；任一新块分配失败走 `oom` 出口释放已分配的新块并返回
`out of memory`，旧表与 `relcap` 均不变。成功时先释放旧表，再一起提交
`rels` / `rel_line` / `relcap`。

改动：`selfhost/ct-ast/grammar/Parser.h.ct`；重生成
`bootstrap/ct-ast/Parser.c` 与 `bootstrap/MANIFEST.sha256`。

绿证：

```console
$ sh test/ast/sh139_ensure_rels_realloc.sh
ok   sh139: ensure_rels allocates both tables fresh and commits them together
rc=0
$ .temp/build/ct-ast-sh139 build test/modules/alias/src/main.ct -o .temp/build/alias-out
rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

正常路径行为不变：导入表内容、`rel_line` 行号与 `relcap` 增长序列一致，
只把“先 realloc 后提交”换成“先建新块后提交”。
