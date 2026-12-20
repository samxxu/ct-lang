# LANG-73 段 3 迁移就绪与施工记录（上层）

> 中文 · 依 D-36 段划分 + 段 1/段 2 已交付（`56cd44acc`、`f100d8399`）

## 0 结论

段 3 共 74 个顶层单元，已完成 **60** 个无顶层函数单元到 `.type.ct` 的迁移；剩余 **14** 个含顶层函数的单元按 Q1 与 battle `lang73-segment1-free-functions` 的 B 口径保留 `.h.ct`，待 M1/B6 或后续明确决策。

## 1 已迁移集合

按目录统计（已迁移/总单元）：`program` 8/9、`semantics` 9/11、`emit` 11/14、`grammar` 32/40，合计 60/74；可迁移的 60 个单元均无顶层函数定义；所有 `mixed` 单元的 trait 均为全仓单实现，按 D-36 随宿主内联，未新建 `.trait.ct`。

## 2 剩余 14 个 `.h.ct`（顶层函数）

| 单元 | 顶层函数数（p85 口径） |
| --- | --- |
| `emit/EmitWriters` | 15 |
| `emit/Emitter` | 0（但含 `ct_emit_set_body_hook` 顶层函数，p85 因函数指针参数形态漏计） |
| `emit/EntryWriter` | 1 |
| `grammar/Expr` | 2 |
| `grammar/ExprAdtCtor` | 1 |
| `grammar/ExprTypes` | 7 |
| `grammar/MapBuild` | 1 |
| `grammar/ParseSupport` | 1 |
| `grammar/ParseUnit` | 3 |
| `grammar/Parser` | 6 |
| `grammar/Stmt` | 1 |
| `program/BuildApi` | 3 |
| `semantics/ParseBoundary` | 0（但含 `parse_boundary_visible_aliases` 顶层函数，p85 因函数指针参数形态漏计） |
| `semantics/ParseEntry` | 47 |

## 3 已知工具缺口

`tools/p85_inventory.py` 的 `find_functions` 曾对“参数里含函数指针括号”或函数指针类型 `=>` 签名的顶层函数漏计：`grammar/ParseUnit.h.ct` 的 `parse_entry_visible_aliases`、`semantics/ParseBoundary.h.ct` 的 `parse_boundary_visible_aliases`、`emit/Emitter.h.ct` 的 `ct_emit_set_body_hook` 均未进入 p85 free 集合。现已修复 `find_functions`（按最终 `)` 反向配平函数参数括号，并识别 `=>` 函数指针类型），`type_level_check` 同步；这 3 个函数已按 `entry`/`callback` 标签纳入 free_fn_check。

## 4 验证

- `check-docs` 通过；
- `g1` 通过；
- `check-seed` 两轮逐字节一致；
- `p88_metrics` 适配 `.type.ct` 切片源后通过；
- `p87_docs` 历史基线路径保留 `.h.ct` 后通过；
- `source_audit_gate` 0 over baseline；
- `selfhost/check-all.sh` 16 硬门禁全绿（日志 `.temp/m2/check-all-lang73-seg3b.log`）；
- census 由 84 降至 **24**。

## 5 待办

- 剩余 14 个含顶层函数单元的 callback/ffi 例外按 Q1/battle B 留 `.h.ct`；
- 修复 `p85_inventory` 函数指针签名漏计后，重新评估这 14 个单元与段 2 剩余 8 个单元；
- LANG-73 最终 `.h.ct` 归零/收口需在 M1/B6 或后续迁移设计中处理。

- 记录：DEV（2026-12-20）
