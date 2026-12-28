# DDR — EntryWriter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/EntryWriter.h.ct，17 项。
> DG-09 阶段 II 首片（D-117 (b)，2026-12-29）后：bound writer 的文件作用域值
> `g_entry` 已删除，改由 `EmitBoundaryRun::entry_writer()` 内 function-local
> `static` 持有；`EntryWriter` 的方法面/字段布局不变，未新增 `get()`
> （type-cap 69 方法 only-down）。

## EntryWriter

类型：EntryWriter
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：value
责任：EntryWriter 位于 selfhost/ct-ast/emit/EntryWriter.h.ct；字段：struct LModulePlan *plan, struct Program *program, struct Symbols *sym 等 14 字段。
不变量：14 个字段由 EmitBoundaryRun 方法写；外部只读，计数与容量成对。
状态归属：EmitBoundaryRun（bound writer 由 EmitBoundaryRun::entry_writer() 的函数作用域静态持有）。
生命周期：进程期单例（EmitBoundaryRun::entry_writer() 内 function-local static）；会话/行按入口或池管理。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：bind,plan_reset,plan_program,plan_abi,plan_map,plan_model,unit_needs_layer,unit_dead_builtin,inst_layout_owner,program,header,map,model,unit,unit_header,last_error,error_line,error_col,set_path,bind_units,bind_io_mask,clear_builtins,add_builtin,no_write,ntmp,set_user_trim,set_lir_body_hook,ee_layer_count,ee_layer_unit,ee_layer_live,ee_builtin_slot,ee_io_header_mask,ee_unit_shadow_skip,ee_struct_header_form,ct_unit_has_adt,ct_type_uses_layer,ct_unit_needs_layer,ct_unit_dead_builtin,ct_inst_dead_layer,ct_unit_is_builtin,ct_type_string_value,ct_inst_layout_owner_rec,ct_adt_own_kind,ct_adt_owns,ct_spell_life_prefix,ct_elem_plain_owner,ct_inst_elem_foreign,ct_inst_touched,ct_inst_writes_helpers,ct_shell_add_layer_headers,ct_shell_plan_add_includes,ct_plan_hdr_state,ct_plan_hdr_insts,ct_shell_plan_add_header_insts,ct_decl_is_pub,ct_shell_plan_add_inprots,ct_shell_plan_add_protos,ct_vtable_exported,ct_map_vtable_exported,ct_adoption_default_only,ct_unit_has_drop_impl,ct_unit_init_needed,ct_shell_plan_add_surface,ct_shell_plan_add_program,ct_map_plan_build,ct_model_plan_build,ct_spell_plan_add_abi,ct_spell_plan_add_mappro,ct_shell_plan_add_glue。
变化点：保持 value；写者收回 EmitBoundaryRun；view 只读。
模式：value（单元数据）。
为什么是它：EntryWriter 的职责单一，放在 EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：字段保持：struct LModulePlan *plan; struct Program *program; struct Symbols *sym; struct Arena *arena; int *lay_units; int *lay_lives; int nlay; int emit_layout; int lib_root; int abi_n; const int *abi_exports; int *plan_hdr_state; int plan_hdr_cap; int plan_hdr_unit。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryWriter -> EntryWriter。

## EntryMap

类型：EntryMap
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：namespace
责任：EntryMap 是 selfhost/ct-ast/emit/EntryWriter.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 EntryMap 注入；不反向拥有上游宿主。
对外接口：map_count; map_at; call_count; call_at; elem_foreign; io_header_for; map_row_live; shell_inc; map_plan_add。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EntryMap 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EntryMap。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryMap -> EntryMap。

## EntryText

类型：EntryText
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：namespace
责任：EntryText 是 selfhost/ct-ast/emit/EntryWriter.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 EntryText 注入；不反向拥有上游宿主。
对外接口：iface_type_text; type_has_array_init; layout_base; norm_type_text; base_type_text; spell_container_release。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EntryText 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EntryText。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryText -> EntryText。
