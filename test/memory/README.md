# `test/memory/` — 内存模型七要素测试放置表

> M0 定标产出（REQ-5，2026-12-16）：把「规范有判据但无测试放置表」这一缺口补上。
> 规范源：[`docs/memory-model.md`](../../docs/memory-model.md)。**每格 ≥2 正 ≥2 负。**

本目录是**放置表**，不是第二套夹具树：既有夹具仍住在 `test/ast/`，这里按七要素
索引它们，并显式列出**还缺的格**（缺口不隐藏）。新增的内存夹具**应**落在
`test/memory/<element>/`；负例诊断类仍走 `test/errors/` 前缀机制。

## 七要素索引

| 要素 | 规范节 | 正例（现有夹具） | 负例（现有夹具） | 缺口 |
| --- | --- | --- | --- | --- |
| 值 / value | §2 | `test/ast/146_generic_ownership`、`329_struct_value_drop` | `test/errors/value_shallow_assign.ct`、`test/errors/value_shallow_decl.ct`、`test/errors/value_shallow_return.ct` | 满（负例 ×3，SH-216） |
| `own` | §3.1 | `245_own_factory`、`246_own_null`、`247_own_try`、`248_own_factory_cross` | `test/ast/errors/assign_own_value.ct`、`container_own.ct` | 满 |
| `Rc` | §4.5（M2 未实现） | — | — | **整格待 M2**（`Rc` 别名未落地） |
| `Arc` / `Weak` | §4.6（2.0） | — | — | **整格待 2.0** |
| `Str` | §7.1 | `230_str_embedded_nul`、`231_str_ops`、`232_str_own_pointer` | `test/ast/errors/L31_7_vec_elem_unknown.ct`、`test/errors/str_field_decl.ct` | 满 |
| 裸指针 / `unsafe` | §8 | `137_generic_bound_ptr`、`243_ptr_field_glue` | `test/ast/errors/cast_unknown.ct`、`test/errors/ptr_assign_int.ct` | 满 |
| `borrow` | §3.2 | `202_borrow_owner_ok`、`62_borrow_handback`、`64_borrow_return_field` | `test/ast/errors/L31_14_borrowed_release.ct`、`closure_capture_borrow.ct` | 满 |

补充覆盖（跨要素）：`220–226_defer_*`（清理顺序 §6）、`233_option_probe_drop`、
`236_result_try_defer`、`240–242_map_*`（容器句柄 §4.3）、`244_cross_unit_drop`、
`311_adt_generic_box_vec`、`328_use_drop_adt_field`、`60_branch_autodrop`。

## 缺口处置

- **值 / `Str` / 裸指针 / `borrow` 四格**（SH-216，2026-12-24）：值缺的 3 个负例
  （`test/errors/value_shallow_*.ct`）、`Str` 缺的 1 个负例（`test/errors/str_field_decl.ct`）、
  裸指针缺的 1 个负例（`test/errors/ptr_assign_int.ct`）已补并接 `test/errors` 驱动；
  `borrow` 正例补索引既有 `62_borrow_handback` / `64_borrow_return_field`（均在实存语料里、
  由 check-ast 执行）。`own` 行原写「负例差 1」与实列 2 条不符，一并改为满。
- **`Rc` / `Arc` / `Weak` 三格为空**：属 M2 / 2.0 未实现语义，按规范 §13「未实现项在落地前
  享有本节承诺」——**这几格在落地时补齐，不在 M0 硬性要求**（落地卡须引用
  [SH-216](../../issues/selfhost/sh216-memory-test-matrix-gaps.md)）。

## 判据

```console
$ ls test/memory/README.md && grep -c '^| ' test/memory/README.md   # 8（表头不算）
```

每要素行必须写明规范节、≥1 个实存正例、≥1 个实存负例或显式「缺口」字样——
不假装覆盖（规范 §12 判据 6 同款纪律）。
