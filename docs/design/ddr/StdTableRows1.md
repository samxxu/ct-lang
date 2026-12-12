# DDR — StdTable 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ParseSupport.h.ct,selfhost/ct-ast/grammar/StdTable.h.ct，17 项。

## ParseSupport

类型：ParseSupport
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct,selfhost/ct-ast/grammar/StdTable.h.ct
分类：object
责任：ParseSupport 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct,selfhost/ct-ast/grammar/StdTable.h.ct；字段：struct ct_PsWire wire, struct ct_PsDiag diag, struct ct_PsFlags flags；实例方法 1、static 1。
不变量：3 个字段在 ParseSupport 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ParseSupport。
生命周期：随 ParseSupport；会话/行按入口或池管理。
依赖及注入：由 ParseSupport 注入；不反向拥有上游宿主。
对外接口：ps_builtin_map_used,ps_has_agginit,ps_has_stmt_expr,ps_lex,ps_map_sig,ps_mem,ps_set_builtin_map_used,ps_set_has_agginit,ps_set_has_stmt_expr,ps_set_map_sig,ps_ty,ps_opaque_value_check,ps_fail,ps_decl_name_check,ps_claim_type_name,ps_claim_value_name,ps_new_node,ps_note_slice,ps_expr_is_slice,ps_str_handle_kind,ps_str_store_warn,ps_allow_escape_marker,ps_var_scope_index,ps_iface_dst_class,ps_iface_escape_warn,ps_lex_next,ps_slice_brackets_ahead,ps_fail_at,ps_fail_at_col,ps_fail_driver,ps_report,ps_accept,ps_expect,ps_push_scope,ps_pop_scope,ps_declare_var,ps_var_type,ps_add_func,ps_attr_pool,ps_add_type,ps_add_struct,ps_add_trait,ps_method_trait,ps_method_trait_amb_text,ps_method_trait_amb,ps_arity_warn,ps_type_warn,ps_amb_warn,ps_ns_decl_text,ps_ns_decl_name,ps_resolve_type,ps_is_iface_type,ps_iface_ref_type,ps_is_iface_type_text,ps_iface_ref_type_text,ps_adopt_use,ps_expr_type,ps_expr_ctype,ps_expr_type_text,ps_expr_ctype_text,ps_maybe_box,ps_rewrite_init_text,ps_skip_body,ps_ensure_raw,ps_init_raw,ps_raw_method_call_n,ps_raw_method_call,ps_skip_after_error,ps_mark_owned,ps_leak_decl,ps_leak_scope,ps_leak_assign,ps_leak_return,ps_leak_delete,ps_last_error,ps_map_sig_begin,ps_map_include,note_slice,opaque_value_type,ps_str_escape_class,ps_str_escape_class_at,ps_iface_src_local,map_std_typedef。
变化点：保持 object；写者收回 ParseSupport；view 只读。
模式：object（单元数据）。
为什么是它：ParseSupport 的职责单一，放在 ParseSupport 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseSupport。
结构后果：字段保持：struct ct_PsWire wire; struct ct_PsDiag diag; struct ct_PsFlags flags。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ParseSupport -> ParseSupport。
