# LANG-73 段 2 迁移就绪核对（中层）

> 中文 · 依 D-36 段划分 + 段 1 已交付（提交 `56cd44acc`）

## 0 结论

段 2 共 41 个 `.h.ct` 单元，当前**不能整体机械改名**：

- 11 个 `mixed` 单元含 trait 实现，需按 D-36/Q3 的“多实现 trait 独立 `.trait.ct`、一文件一 trait”规则拆分/判定；
- 8 个单元仍有顶层函数（共 39 个），按 Q1 与 battle `lang73-segment1-free-functions` 的 B 口径，带 callback/ffi 标签的顶层函数不纳入 `.type.ct`；需要逐单元判定保留 `.h.ct`；
- 测试/工具/文档/seed 的路径与基线更新同段 1，不是纯改名工作。

因此段 2 开工前需要先完成本文件列出的拆分/保留判定。

## 1 单元总览

| 段 2 目录 | 单元数 |
| --- | --- |
| `source` | 6 |
| `pkg` | 8 |
| `build` | 10 |
| `tir` | 5 |
| `lir` | 12 |
| 合计 | **41** |

## 2 含顶层函数的单元（8 个 / 39 个函数）

| 单元 | 顶层函数数 | 代表函数 |
| --- | --- | --- |
| `build/AmalgamWriter` | 13 | `ct_amalgam_merge_header_to` 等 |
| `build/Module` | 4 | `mod_visible_alias_reaches`、`ct_module_bind` 等 |
| `lir/Lower` | 3 | `lw_cb_block_stmt`、`lw_cb_expr`、`lw_cb_match_arm` |
| `pkg/Pkg` | 7 | `ct_pkg_get`、`ct_pkg_install` 等 |
| `pkg/PkgText` | 3 | `pkg_pathf`、`pkg_text_printf`、`pkg_text_setf` |
| `source/Intern` | 4 | `ct_dir_cname_reset` 等 |
| `source/Sh` | 3 | `ct_text_printf`、`ct_text_fmt`、`ct_scratch_fmt` |
| `tir/TGraph` | 2 | `tg_reserve`、`tg_dfs` |

按 Q1 签收与段 1 battle B：这些函数的 callback/ffi 例外不得为迁移而静默方法化；含此类顶层函数的单元保留 `.h.ct`，除非另开决策处理函数归属。

## 3 `mixed` 单元（11 个）

| 单元 | trait impl 数 | 自有类型 | 备注 |
| --- | --- | --- | --- |
| `build/AmalgamWriter` | 9 | 26 | 与顶层函数并存 |
| `build/Cache` | 1 | 1 | 单一 trait 实现，待判定 |
| `build/Module` | 10 | 22 | 与顶层函数并存 |
| `build/UnitGraph` | 1 | 3 | 单一 trait 实现，待判定 |
| `lir/LModule` | 1 | 5 | 单一 trait 实现，待判定 |
| `lir/LowerExpr` | 1 | 4 | 单一 trait 实现，待判定 |
| `lir/LowerStmt` | 1 | 2 | 单一 trait 实现，待判定 |
| `lir/LowerTypes` | 1 | 6 | 单一 trait 实现，待判定 |
| `pkg/PkgInstall` | 5 | 5 | 多实现 trait 需拆分 |
| `pkg/PkgStore` | 2 | 33 | 待判定 |
| `tir/TBuilder` | 10 | 12 | 多实现 trait 需拆分 |

需按 LANG-73 规则逐项确认单实现内联/多实现拆 `.trait.ct`，并与 `lang73_census` 的 `impl_detail` 保持一致。

## 4 已完成的前置

- `tools/p85_inventory.py` 已识别 `.type.ct`/`.trait.ct`（`ad0b2ef63`）；
- `tools/limits_sync.py` 镜像扫描已覆盖新扩展名（`56cd44acc`）；
- 段 1 已迁 11 个；`Driver`/`Diag` 按 battle 留 `.h.ct`；
- `tools/gates/lang73-census.tsv` 当前记录为段 2 的 41 个单元全部尚未迁移。

## 5 收口路径

1. 逐项给出 11 个 `mixed` 的拆分/内联判定（必要时 battle / ARCH）；
2. 逐项给出 8 个含顶层函数单元的保留 `.h.ct` 或独立迁移方案（沿用 Q1/battle B）；
3. 完成可迁移单元的 `git mv` 与 `.trait.ct` 拆分；
4. 同步测试/工具/基线/文档/seed，跑 `check-seed`、`check-docs`、`g1`、`check-all`；
5. 更新 `tools/gates/lang73-census.tsv` 与 `--progress` 目标。

- 核对：DEV（2026-12-20）

## 段 2a 施工记录（2026-12-20）

24 个 `pure-type` 且无顶层函数的段 2 单元已迁为 `.type.ct`：`build/BuiltinLayer`、`build/CcCommand`、`build/CheckBoundary`、`build/EmitBoundary`、`build/LowerBoundary`、`build/ModuleBoundary`、`lir/CleanupPlanner`、`lir/LModuleTypes`、`lir/LirExpect`、`lir/LowerEntry`、`lir/LowerSession`、`lir/LwCleanupWalk`、`pkg/PkgGit`、`pkg/PkgIndex`、`pkg/PkgLock`、`pkg/PkgMeta`、`pkg/PkgMigrateOps`、`source/LineIndex`、`source/Pos`、`source/SourceFile`、`source/Span`、`tir/TModule`、`tir/TModuleTypes`、`tir/Verifier`。

验证：`check-seed` 两轮逐字节、`check-docs`、`g1`、`pkg_layout_check` 自测与 `selfhost/check-all.sh` 16 硬门禁全绿；census 降至 93；seed 已按新路径重签；测试/工具/基线/文档的旧路径同步更新（`pkg_layout_check` 适配 `.type.ct` stem）。

剩余段 2 单元 17 个：11 个 `mixed` 与 8 个含顶层函数单元（其中 2 个同时为 mixed），待拆分/保留判定。

## 段 2c 施工记录（2026-12-20）

9 个 `mixed` 单元（其 trait 均为全仓单实现，按 D-36 随宿主内联）且无顶层函数的单元已迁为 `.type.ct`：`build/Cache`、`build/UnitGraph`、`lir/LModule`、`lir/LowerExpr`、`lir/LowerStmt`、`lir/LowerTypes`、`pkg/PkgInstall`、`pkg/PkgStore`、`tir/TBuilder`。

验证：`check-docs`、`g1`、`pkg_layout_check --check/--selftest`、`check-seed` 两轮逐字节与 `selfhost/check-all.sh` 16 硬门禁全绿；census 降至 84；seed 已重签；测试/工具/基线/文档路径同步更新。

## 段 2 收口状态（2026-12-20）

段 2 共 41 个单元，已迁移 **33** 个（2a 24 + 2c 9）。剩余 **8** 个含顶层函数单元按 Q1 与 battle `lang73-segment1-free-functions` 的 B 口径保留 `.h.ct`：`build/AmalgamWriter`、`build/Module`、`lir/Lower`、`pkg/Pkg`、`pkg/PkgText`、`source/Intern`、`source/Sh`、`tir/TGraph`。它们的 callback/ffi 顶层函数不纳入 `.type.ct`，待 M1/B6 或后续明确决策。
