# DDR — Build/Pkg/Diag/Lex 行批 5

> S0.5-02 W1，17 项。

## ct_ModuleLoad

类型：ct_ModuleLoad
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleLoad 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m；实例方法 5、static 0。
不变量：1 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ModuleLoad -> ct_ModuleLoad。

## ct_ModuleNs

类型：ct_ModuleNs
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleNs 是 selfhost/ct-ast/build/Module.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ModuleNs 提供。
不变量：不持有状态；不复制 ModuleNs 的字段；只做纯转发或名称锚点。
状态归属：ModuleNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ModuleNs 注入；不反向拥有 Symbols/Arena。
对外接口：br_status_code;import_file_exists_cs。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ModuleNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_ModuleNs -> ct_ModuleNs。

## ct_ModuleOptions

类型：ct_ModuleOptions
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleOptions 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m；实例方法 5、static 0。
不变量：1 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ModuleOptions -> ct_ModuleOptions。

## ct_ModulePaths

类型：ct_ModulePaths
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModulePaths 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, char * cwd, char * core 等 4 字段；实例方法 19、static 0。
不变量：4 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ModulePaths -> ct_ModulePaths。

## ct_ModuleScan

类型：ct_ModuleScan
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleScan 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, int env_warned, int path_warned；实例方法 11、static 0。
不变量：3 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ModuleScan -> ct_ModuleScan。

## ct_ModuleSlices

类型：ct_ModuleSlices
文件：selfhost/ct-ast/build/Module.h.ct
分类：row
责任：ModuleSlices 位于 selfhost/ct-ast/build/Module.h.ct；字段：struct ct_ModulePaths * paths, struct ct_ModuleScan * scan, struct ct_ModuleLayout * layout 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（子系统数据）。
为什么是它：ModuleSlices 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：struct ct_ModulePaths * paths; struct ct_ModuleScan * scan; struct ct_ModuleLayout * layout; struct ct_ModuleUnits * units; struct ct_ModuleCc * cc; struct ct_ModuleOptions * options; struct ct_ModuleBuild * build; struct ct_ModuleLoad * load; struct ct_ModuleFinish * finish。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_ModuleSlices -> ct_ModuleSlices。

## ct_ModuleUnits

类型：ct_ModuleUnits
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：ModuleUnits 位于 selfhost/ct-ast/build/Module.h.ct；字段：void * m, struct Unit * units；实例方法 12、static 0。
不变量：2 个字段在 Module 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ModuleUnits -> ct_ModuleUnits。

## ct_PkgShaNs

类型：ct_PkgShaNs
文件：selfhost/ct-ast/pkg/PkgStore.h.ct
分类：object
责任：PkgShaNs 是 selfhost/ct-ast/pkg/PkgStore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgShaNs 提供。
不变量：不持有状态；不复制 PkgShaNs 的字段；只做纯转发或名称锚点。
状态归属：PkgShaNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgShaNs 注入；不反向拥有 Symbols/Arena。
对外接口：sha256_init; sha256_block; sha256_update; sha256_final; sha256_hex; sha256_file; sha_join; sha_copy; sha_paths_add; sha_paths_free; sha_collect。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgShaNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgShaNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_PkgShaNs -> ct_PkgShaNs。
