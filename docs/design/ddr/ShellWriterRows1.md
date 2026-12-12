# DDR — ShellWriter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/ShellWriter.h.ct，17 项。

## ShellWriter

类型：ShellWriter
文件：selfhost/ct-ast/emit/ShellWriter.h.ct
分类：value
责任：ShellWriter 位于 selfhost/ct-ast/emit/ShellWriter.h.ct；字段：struct WriterContext *ctx, struct DeclWriter *decl；实例方法 1、static 0。
不变量：2 个字段在 ShellWriter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ShellWriter。
生命周期：随 ShellWriter；会话/行按入口或池管理。
依赖及注入：由 ShellWriter 注入；不反向拥有上游宿主。
对外接口：wfail,wfail_from,wfail_from_col,winvariant_check,init,shell_inc_rows,write_unit_header,emit_unit_body,emit_raw_text,emit_line_seen,emit_slice_helpers,emit_string_literals,emit_map_prologues,emit_generic_defs,header_inst_available,header_unit_reachable,header_type_opaque,header_elem_struct,header_npub_type,header_inst_display_at,header_inst_display,header_inst_forward,header_elem_cycle,header_layout_check,write_unit_header_body,Box_emit_copy_at,Box_emit_release_at,Box_type_owns,elem_type_owns,elem_field_owns,elem_has_protocol,elem_emit_life_at,emit_Box_helpers,emit_Box_protos,emit_adt_life_defs,emit_struct_impls,emit_struct_insts,elem_has_life,impl_emit_method_inner,impl_emit_method,impl_emit_one,impl_inst_bind,impl_method_shadowed,emit_elem_pair,inst_emit_elem_helpers,inst_emit_elem_method_protos,emit_elem_protos,inst_emit_elem_protos,inst_touched_by_unit,inst_writes_helpers。
变化点：保持 value；写者收回 ShellWriter；view 只读。
模式：value（单元数据）。
为什么是它：ShellWriter 的职责单一，放在 ShellWriter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ShellWriter。
结构后果：字段保持：struct WriterContext *ctx; struct DeclWriter *decl。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ShellWriter -> ShellWriter。
