# DDR — S1 宿主批（TBuilder/Parser/LowerSession/LModule）

## TBuilder

类型：TBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：object
责任：TBuilder 位于 selfhost/ct-ast/tir/TBuilder.h.ct；字段：struct BuildContext ctx, struct ct_TbState st, struct ct_TypeBuilder types 等 6 字段。
不变量：6 个字段由 TBuilder 方法写；外部只读。
状态归属：TBuilder。
生命周期：进程内 get() 初始化一次；随 TIR 构建结束复用，不单独 release。
依赖及注入：TModule、Arena、Symbols、TypeCheck 由 ctx 注入；不反向拥有。
对外接口：build, top_decl, instances, fault, record_structs, record_adts, func_decl, struct_decl, enum_decl, typedef_decl, global_decl, impl_decl …。
变化点：14 个实例方法已 self；S4 只把静态 plan 类调用收回实例；无新 singleton。
模式：Host/Object；子构建器是区段对象，由宿主持有。
为什么是它：构建过程需要跨 decl/struct/impl 的共享状态，集中宿主能保证 g_tb 唯一。
为什么不是更简单写法：把 14 个方法散成自由函数会重复 ctx 参数并失去宿主边界。
为什么不是别的模式：不做 row，因为存在真实实例方法与状态；不做多个 singleton。
结构后果：字段保持：struct BuildContext ctx; struct ct_TbState st; struct ct_TypeBuilder types; struct ct_ExprBuilder exprs; struct ct_StmtBuilder stmts; struct ct_BlockBuilder blocks。
测试策略：check-ast 0 failed；build 全部 corpus；S4 后静态调用点清零；goldens 不变。
C 名映射：TBuilder -> TBuilder。

## Parser

类型：Parser
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：Parser 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct ct_ParserWire wire, struct ct_ParserScratch scratch, struct ct_ParseTables tables 等 6 字段。
不变量：6 个字段由 Parser 方法写；外部只读。
状态归属：Parser。
生命周期：get() 返回 &g_parse；进程内复用，parse 入口重置 scratch。
依赖及注入：Arena/Lexer/TokenStream/Symbols 经 wire 注入；不反向拥有。
对外接口：parse_program,parse_func,parse_pat_arg,parse_params,parse_record_body,record_line_allows_cycle,parse_record_def,parse_enum_def,parse_typedef,parse_trait,parse_impl,parse_impl_inherent,parse_impl_inst（13 实例）；S3-03c/d 并入的 ct_parse_* 12 + ct_parse_io_* 4 + struct_name_text/pp_is/tmpl_raw_receiver/private_type_by_value/trait_default_edges 5（static，共 21）。
变化点：13 实例方法已 self；S3-03c/d 把 ParserApiNs/ParserCallNs 的 21 个 static 并入 Parser（namespace 删除）；实例化迁移留后续（编译器不支持 static-call 接收者）。
模式：Host/Object；wire 是输入，scratch/tables 是可变区段。
为什么是它：解析需要跨入口的 token/符号/表状态，单一宿主避免多份 scratch。
为什么不是更简单写法：自由函数会传递 5 个以上上下文并失去状态边界。
为什么不是别的模式：不做 row，因为存在真实实例方法与 g_parse；不做多实例。
结构后果：字段保持：struct ct_ParserWire wire; struct ct_ParserScratch scratch; struct ct_ParseTables tables; struct ct_ParseState state; struct ct_ParseDecl * decl; struct ct_ParseSlices slices。
测试策略：check-ast 1895/0/6；parser 夹具/诊断逐字；type_cap Parser 38（D-093 授权）；S7 后静态调用点清零。
C 名映射：Parser -> Parser。

## LowerSession

类型：LowerSession
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：session
责任：LowerSession 位于 selfhost/ct-ast/lir/CleanupPlanner.h.ct,selfhost/ct-ast/lir/Lower.h.ct,selfhost/ct-ast/lir/LowerExpr.h.ct,selfhost/ct-ast/lir/LowerSession.h.ct,selfhost/ct-ast/lir/LowerStmt.h.ct,selfhost/ct-ast/lir/LowerTypes.h.ct；字段：struct LowerCursor cursor, struct LowerLoops loops, struct LowerFlags flags 等 7 字段。
不变量：7 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：每次 lower 入口创建/复用；lw_session_free 释放表。
依赖及注入：Symbols 注入；TModule/LModule 经 cursor 引用；不反向拥有。
对外接口：lw_closure_register,lw_closure_var,lw_hoist_add,lw_hoist_at,lw_hoist_clear,lw_hoist_count,lw_hoist_entry,lw_hoist_into_add,lw_hoist_into_cat,lw_hoist_into_lookup,lw_hoist_lookup,lw_own_at,lw_own_count,lw_own_set_borrow,lw_own_set_param,lw_param_add,lw_param_at,lw_param_count,lw_rows_clear,lw_sb_add2,lw_sb_add,lw_sb_find,lw_session_free,lw_copy_scopes,lw_lower_func,lw_lower_slice,lw_tables_have_into,lw_tables_have_long_text,lw_call_name,lw_chain_value_receiver,lw_closure_arg,lw_eb_closure,lw_eb_into_self,lw_eb_into_target,lw_eb_literal,lw_eb_other,lw_eb_strlit,lw_eb_unsupported,lw_explicit_release,lw_eb_name,lw_hoist_type,lw_rewrite_raw,lw_eb_raw,lw_eb_adt_ctor,lw_eb_binary,lw_eb_box,lw_eb_call,lw_eb_call_closure,lw_eb_call_generic,lw_eb_call_indirect,lw_eb_call_virtual,lw_eb_compound,lw_eb_emit_mcall,lw_eb_field,lw_eb_init,lw_eb_match_arm,lw_eb_newobj,lw_eb_opt,lw_eb_postfix,lw_eb_sizeof,lw_eb_slice,lw_eb_try,lw_eb_unary,lw_expr,lw_expr_actual,lw_expr_body,lw_expr_kid,lw_hoist_scan,lw_hoist_scan_body,lw_block_new,lw_decl_array_vptr,lw_decl_ptr_vptr,lw_is_match_yield,lw_match_bind_stmt,lw_stmt_delete,lw_stmt_goto,lw_stmt_jump,lw_block_finish,lw_block_stmt,lw_emit_hoists,lw_fill_block,lw_hoist_for,lw_one_stmt,lw_stmt_case,lw_stmt_decl,lw_stmt_decls,lw_stmt_do,lw_stmt_expr,lw_stmt_for,lw_stmt_foreach,lw_stmt_if,lw_stmt_label,lw_stmt_loop,lw_stmt_ret,lw_stmt_switch,lw_stmt_while,lw_match_arm_block,lw_stmt_match,lw_abort,lw_adt_row,lw_container_body,lw_decl_is_template,lw_decl_param_ref,lw_method_param_ref,lw_actual_ref,lw_own_prefix,lw_scope_kind,lw_scope_parent,lw_name_is_ref,lw_spelling_is_trait,lw_spelling_struct_row,lw_struct_has_owning_field,lw_struct_row,lw_result_tag,lw_struct_field_type,lw_rewrite_struct_init,lw_type,lw_type_text,lw_adt_owns,lw_ret_is_fresh,lw_ret_unsafe_place,lw_spelling_glue,lw_struct_needs_init,lw_tir_rhs_place,lw_vptr_items,lw_vptr_stmts,lw_own_kind,lw_value_drop_local,lw_assign_brace,lw_owning_struct_place,lw_struct_has_any_owning_field,lw_struct_has_vptr_array_field,lw_type_needs_init,lw_active,lw_add_cleanups_to_block,lw_add_cleanups_to_stmt,lw_add_tail_to_block,lw_block_within,lw_break_id,lw_chain,lw_drop_base,lw_func_has_cleanup,lw_loop_id,lw_materialise,lw_jump_cleanups,lw_push_break,lw_push_loop,lw_return_cleanups,lw_sb_release_stmt,lw_sb_tail,lw_tail_cleanups,lw_lir_mentions,lw_lir_returns,lw_active_for_return。
变化点：S2 前定 parser/session owner；S4 只搬 plan 静态；表工厂保留 static。
模式：Session；一次降级一个会话，持有可变表与游标。
为什么是它：降级过程需要大量临时表与游标，session 边界能保证 free 成对。
为什么不是更简单写法：全局表会导致并发/重入污染；自由函数会传递 7 个字段。
为什么不是别的模式：不做 host singleton，因为每次 lower 可有独立会话。
结构后果：字段保持：struct LowerCursor cursor; struct LowerLoops loops; struct LowerFlags flags; struct LowerWalk walk; struct LowerTables tables; struct LowerHooks hooks; struct Symbols *sym。
测试策略：check-ast；lw_* 夹具；ASan/leaks；S2 owner 决定后回归。
C 名映射：LowerSession -> LowerSession。

## LModule

类型：LModule
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：object
责任：LModule 位于 selfhost/ct-ast/lir/LModule.h.ct,selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：struct ct_lfunc *funcs, int nfuncs, int fcap 等 49 字段。
不变量：49 个字段由 LModule 方法写；外部只读，计数与容量成对。
状态归属：LModule。
生命周期：get() 返回 &g_lir；进程内复用，reset 清理。
依赖及注入：由 lower 写入；不拥有 Symbols/TModule。
对外接口：reset, lmod_add_decl, lmod_add_header, lmod_block_add_cleanup, lmod_block_add_stmt, lmod_block_add_tail, lmod_cspell, lmod_expr_add_kid, lmod_func_add_block, lmod_func_add_param, lmod_new_block, lmod_new_expr …（实例）；S4-01 并入 lmod_map_plan_reset/add/count/row、lmod_spell_reset/add/count/row、lmod_row（9 static）。
变化点：S4-01 删除 ct_LmodPlanRows，9 个 plan-row static 并入 LModule；plan() 收回实例；其余实例方法保持。
模式：Host/Object；池区段 + plan。
为什么是它：LIR 需要单一 id 空间与统一 reset，宿主是自然边界。
为什么不是更简单写法：自由函数会让每个池各自管理 cap，重复代码。
为什么不是别的模式：不做 session，因为跨函数共享同一 LIR 输出。
结构后果：字段保持：struct ct_lfunc *funcs; int nfuncs; int fcap; struct ct_ltype *types; int ntypes; int tcap; struct ct_lexpr *exprs; int nexprs; int ecap; struct ct_lstmt *stmts; int nstmts; int scap; struct ct_lblock *blocks; int nblocks; int bcap; struct ct_ltemp *temps; int ntemps; int tmpcap; struct ct_lrawc *rawcs; int nrawcs; int rcap; struct ct_lcleanup *cleanups; int ncleanups; int ccap; struct ct_lscope *scopes; int nscopes; int sccap; int *decls; int ndecls; int dcap; const char **headers; int nheaders; int hcap; int tmp_next; int ready; int enabled; int emitting; const char *free_sym; const char *path; int stat_funcs; int stat_funcs_ok; int stat_blocks; int stat_stmts; int stat_temps; int stat_cleanups; int stat_fallback; int stat_printed; void *lower; struct LModulePlan plan。
测试策略：check-ast；LIR goldens；test/ir/run.sh；type-cap LModule 12（S4-01 基线）。
C 名映射：LModule -> LModule。

## ct_LmodPlanRows

类型：ct_LmodPlanRows
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：namespace
责任：ct_LmodPlanRows 是 selfhost/ct-ast/lir/LModule.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：LModule 注入；不反向拥有。
对外接口：lmod_map_plan_add;lmod_map_plan_count;lmod_map_plan_reset;lmod_map_plan_row;lmod_row;lmod_spell_add;lmod_spell_count;lmod_spell_reset;lmod_spell_row。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LModule 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：直接改 LModule 会扩大单批 diff。
为什么不是别的模式：不做 persisted row 表。
结构后果：0 字段（空结构体/占位）。
测试策略：LIR plan 用例；S4 后 grep 本类型为 0。
C 名映射：ct_LmodPlanRows -> ct_LmodPlanRows。

## ct_ParserApiNs

类型：ct_ParserApiNs
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：namespace
责任：ct_ParserApiNs 是 selfhost/ct-ast/grammar/Parser.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：Parser 注入。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Parser 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：批量改调用点需单独提交。
为什么不是别的模式：不做第二 singleton。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；724 引用迁移；S1 后 grep 为 0。
C 名映射：Parser -> ct_ParserApiNs。

## ct_ParserCallNs

类型：ct_ParserCallNs
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：namespace
责任：ct_ParserCallNs 是 selfhost/ct-ast/grammar/Parser.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：Parser 注入。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Parser 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：调用点需逐批迁移。
为什么不是别的模式：不做第二 singleton。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；调用点迁移；S1 后 grep 为 0。
C 名映射：Parser -> ct_ParserCallNs。
