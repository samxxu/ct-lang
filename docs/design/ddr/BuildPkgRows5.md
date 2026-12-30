# DDR — Build/Pkg/Diag/Lex 行批 5

> S0.5-02 W1，17 项。

## ModuleLoad

类型：ModuleLoad
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleLoad 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：br_prepare, br_load_builtin, br_load_inputs, br_emit, br_cache。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleLoad 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleLoad -> ModuleLoad。

## ct_ModuleNs

类型：ct_ModuleNs
文件：selfhost/ct-ast/build/Module.h.ct
分类：namespace
责任：ct_ModuleNs 是 selfhost/ct-ast/build/Module.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ModuleNs 注入；不反向拥有 Symbols/Arena。
对外接口：br_status_code;import_file_exists_cs。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ModuleNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_ModuleNs -> ct_ModuleNs。

## ModuleOptions

类型：ModuleOptions
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleOptions 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m。
不变量：1 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：br_options, br_opt_switch, br_opt_arg, br_opt_one, br_file_ok。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleOptions 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleOptions -> ModuleOptions。

## ModulePaths

类型：ModulePaths
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModulePaths 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, char * cwd, char * core 等 4 字段。
不变量：4 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：pkgroot_note_builtin, pkgroot_under, pkgroot_manifest_at, pkgroot_parent, pkgroot_cwd, pkgroot_core, builtin_provenance_root, pkgroot_for, src_validate, ct_shim_ambiguity, ct_map_row_live, ct_unit_shadow_skip …。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModulePaths 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; char * cwd; char * core; char * builtin。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModulePaths -> ModulePaths。

## ModuleScan

类型：ModuleScan
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleScan 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, int env_warned, int path_warned。
不变量：3 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：lib_scan, find_builtin, is_builtin_unit, base_name, path_dir, resolve_import, resolve_one, scan_forward_type_aliases, src_declares_Box, src_wants_Box, inputs_want_Box。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleScan 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; int env_warned; int path_warned。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleScan -> ModuleScan。

## ModuleSlices

类型：ModuleSlices
文件：selfhost/ct-ast/build/Module.h.ct
分类：row
责任：ModuleSlices 位于 selfhost/ct-ast/build/Module.h.ct；字段：struct ModulePaths * paths, struct ModuleScan * scan, struct ModuleLayout * layout 等 9 字段。
不变量：9 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（子系统数据）。
为什么是它：ModuleSlices 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：struct ModulePaths * paths; struct ModuleScan * scan; struct ModuleLayout * layout; struct ModuleUnits * units; struct ModuleCc * cc; struct ModuleOptions * options; struct ModuleBuild * build; struct ModuleLoad * load; struct ModuleFinish * finish。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleSlices -> ModuleSlices。

## ModuleUnits

类型：ModuleUnits
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleUnits 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, struct Unit * units。
不变量：2 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：emit_bind, lu_register, lu_shadow_warn, ensure_unit_capacity, ensure_incdir_capacity, ensure_unit_dep_capacity, io_header_mask, builtin_slot, builtin_live_for, write_unit_header, emit_unit, ct_pkg_ns_clash。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：ModuleUnits 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：void * m; struct Unit * units。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ModuleUnits -> ModuleUnits。

## PkgShaNs

类型：PkgShaNs
文件：selfhost/ct-ast/pkg/PkgStore.type.ct
分类：namespace
责任：PkgShaNs 是 selfhost/ct-ast/pkg/PkgStore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PkgShaNs 注入；不反向拥有 Symbols/Arena。
对外接口：sha256_init; sha256_block; sha256_update; sha256_final; sha256_hex; sha256_file; sha_join; sha_copy; sha_paths_add; sha_paths_free; sha_collect。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgShaNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：PkgShaNs -> PkgShaNs。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`ModulePaths`/`ModuleScan`/`ModuleUnits` 的 `g_paths`/`g_scan`/`g_modunits` → `slices_init()` 内 function-local `static`

`build/Module.h.ct` 的 3 条 (b) 文件作用域值定义 `static struct ModulePaths g_paths;`（原 L342）、
`static struct ModuleScan g_scan;`（L343）、`static struct ModuleUnits g_modunits;`（L345）已删除，改为
既有 `Module::slices_init()` 内 `static struct ModulePaths paths_session;` / `static struct ModuleScan
scan_session;` / `static struct ModuleUnits modunits_session;`，`g_mslices.paths = &paths_session;` 等
3 条指针接线与 `paths_session.m = (struct Module *)self;` 等 3 条 back-pointer 接线保持。三宿主字段
（`m`/`cwd`/`core`/`builtin`、`m`/`env_warned`/`path_warned`、`m`/`units`）与 `ModulePathOps`(19) /
`ModuleScanOps`(11) / `ModuleUnitsOps`(12) 实例方法集 unchanged，无 get()/类型/字段/方法新增。`--class b`
74 → 69（本片 5 条捆绑），`--register` diff=0，`ns_stateful_types` 15；seed 两段自举重签（144,500 行不变）；
`tools/moduleslices_state_check.py` + `test/ast/p209_moduleslices_state.sh` 覆 3 迁移点。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`ModuleLoad` 的 `g_load` / `ModuleOptions` 的 `g_options` → `slices_init()` 内 function-local `static`

`build/Module.h.ct` 的 `static struct ModuleLoad g_load;` 与 `static struct ModuleOptions g_options;` 已删除，
改为既有 `Module::slices_init()` 内 `static struct ModuleLoad load_session;` / `static struct ModuleOptions
options_session;`，`g_mslices.load = &load_session;` 与 `g_mslices.options = &options_session;` 及两条 `.m =
(struct Module *)self` back-pointer 接线保持。`ModuleLoadOps`(5) / `ModuleOptionsOps`(5) 实例方法集与 `struct
Module *m` 字段 unchanged，无 get()/类型/字段/方法新增。`--class b` 69 → 65（本片 4 条捆绑），`--register`
diff=0，`ns_stateful_types` 15；seed 两段自举重签（144,500 行不变）；`tools/moduleslices2_state_check.py` +
`test/ast/p209_moduleslices2_state.sh` 覆 2 迁移点。
