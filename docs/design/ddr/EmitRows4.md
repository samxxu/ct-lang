# DDR — Emit 行批 4

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## ct_EmitHoist

类型：ct_EmitHoist
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitHoist 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：ensure_hoist_capacity,ensure_into_capacity,ensure_stmt_hoist_capacity,stmt_hoist_add,hoist_receiver_root_ok,hoist_receiver_ctype,hoist_receiver_is_pointer,hoist_chain_pointer_receiver,hoist_order_unstable,cond_receiver_check,hoist_receiver_now,hoist_stmt_scan,expr_unstable,hoist_rvalue,hoist_scan,hoist_scan_seen,emit_hoists,hoist_expr,em_hoist_matches。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitHoist 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitHoist -> ct_EmitHoist。

## ct_EmitInit

类型：ct_EmitInit
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInit 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：sb_rewrite_init,emit_raw_init,emit_range_init,emit_brace_init,emit_map_brace_init。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitInit 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitInit -> ct_EmitInit。

## ct_EmitInline

类型：ct_EmitInline
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInline 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_field,emit_inline,em_field_field_union,em_field_fields,em_inline_assign,em_inline_bin_comma,em_inline_decl_field,em_inline_decls,em_inline_expr,em_inline_field_bitfield,em_inline_post,em_inline_try。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitInline 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitInline -> ct_EmitInline。

## ct_EmitMatch

类型：ct_EmitMatch
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitMatch 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_node_case,em_node_match,emit_arm_conds,emit_match_arm,emit_match_arm_ext,match_bind_emit,match_bind_one,match_bind_text,match_expr_emit,match_expr_emit_at,match_extended。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitMatch 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitMatch -> ct_EmitMatch。

## ct_EmitName

类型：ct_EmitName
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：object
责任：EmitName 是 selfhost/ct-ast/emit/EmitterCore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitName 提供。
不变量：不持有状态；不复制 EmitName 的字段；只做纯转发或名称锚点。
状态归属：EmitName。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：export_name,export_join,export_join3。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitName 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：保持 none。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitName -> ct_EmitName。

## ct_EmitNode

类型：ct_EmitNode
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitNode 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_node,ensure_reach,fail_unknown_statement。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitNode 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitNode -> ct_EmitNode。

## ct_EmitRecipe

类型：ct_EmitRecipe
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitRecipe 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_recipe,emit_recipe_impl,map_actual_slots,map_actual_span,map_emit_actual,map_subst_arg,map_visible。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitRecipe 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitRecipe -> ct_EmitRecipe。

## ct_EmitSlices

类型：ct_EmitSlices
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：row
责任：EmitSlices 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：struct ct_EmitHoist *hoist, struct ct_EmitCond *cond, struct ct_EmitInit *init 等 19 字段；实例方法 0、static 0。
不变量：19 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Emitter；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitSlices 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：struct ct_EmitHoist *hoist; struct ct_EmitCond *cond; struct ct_EmitInit *init; struct ct_EmitExpr *expr; struct ct_EmitArgTemp *argtemp; struct ct_EmitInline *inl; struct ct_EmitExprKind *exprkind; struct ct_EmitCall *call; struct ct_EmitCallTail *calltail; struct ct_EmitTry *try; struct ct_EmitStmtDecl *stmtdecl; struct ct_EmitFunc *func; struct ct_EmitControl *control; struct ct_EmitStmtMisc *misc; struct ct_EmitMatch *match; struct ct_EmitRecipe *recipe; struct ct_EmitClosure *closure; struct ct_EmitNode *node; struct ct_EmitSupport *support。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：ct_EmitSlices -> ct_EmitSlices。
