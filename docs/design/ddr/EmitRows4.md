# DDR — Emit 行批 4

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitHoist

类型：EmitHoist
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitHoist 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitHoist -> EmitHoist。

## EmitInit

类型：EmitInit
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInit 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitInit -> EmitInit。

## EmitInline

类型：EmitInline
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInline 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitInline -> EmitInline。

## EmitMatch

类型：EmitMatch
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitMatch 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitMatch -> EmitMatch。

## EmitName

类型：EmitName
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：namespace
责任：EmitName 是 selfhost/ct-ast/emit/EmitterCore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：export_name,export_join,export_join3。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitName 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：0 字段（空结构体/占位）。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitName -> EmitName。

## EmitNode

类型：EmitNode
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitNode 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitNode -> EmitNode。

## EmitRecipe

类型：EmitRecipe
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitRecipe 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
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
C 名映射：EmitRecipe -> EmitRecipe。

## EmitSlices

类型：EmitSlices
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：row
责任：EmitSlices 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：struct EmitHoist *hoist, struct EmitCond *cond, struct EmitInit *init 等 19 字段。
不变量：19 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Emitter；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitSlices 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：struct EmitHoist *hoist; struct EmitCond *cond; struct EmitInit *init; struct EmitExpr *expr; struct EmitArgTemp *argtemp; struct EmitInline *inl; struct EmitExprKind *exprkind; struct EmitCall *call; struct EmitCallTail *calltail; struct EmitTry *try; struct EmitStmtDecl *stmtdecl; struct EmitFunc *func; struct EmitControl *control; struct EmitStmtMisc *misc; struct EmitMatch *match; struct EmitRecipe *recipe; struct EmitClosureHost *closure; struct EmitNode *node; struct EmitSupport *support。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitSlices -> EmitSlices。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：EmitWriters 的 5 条 `Emitter` slice 单例收进 `writers_init()` 的 function-local `static`

`emit/EmitWriters.h.ct` 同文件同宿主（`Emitter`）的 5 条 (b) slice 单例按 D-119 捆绑迁移：
`g_hoist`（L518）→ `hoist_session`、`g_cond`（L519）→ `cond_session`、`g_init`（L520）→
`init_session`、`g_expr`（L521）→ `expr_session`、`g_argtemp`（L522）→ `argtemp_session`，
全部为既有 `writers_init()` 内的 function-local `static struct EmitXxx`（函数作用域，不计入 (a)/(b)，
不新增文件作用域持有槽）。`writers_init()` 内相应 `e = (struct Emitter *)self`、`g_slices.<slot> = &...`
与 `expr_session.bypass_node = -1` 全部改为局部变量；`g_slices` 19 个槽位仍由 `writers_init()` 接线。
未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI；
`g_pkg`/`g_pat` 未动。5 个宿主各带 trait impl（`EmitHoistOps` 18/19、`EmitCondOps` 7/8、
`EmitInitOps` 5/5、`EmitExprOps` 11/11、`EmitArgTempOps` 7/7），trait vptr 初始化器随实例进入
function-local static（既有 `emit_vptr_stmts` 路径）。`EmitHoist`/`EmitInit`/`EmitSlices` 本片：
`EmitHoist`、`EmitInit` 的字段 `struct Emitter *e` 与实例方法集保持；`EmitSlices` **不迁**：
`static struct EmitSlices g_slices;` 保持文件作用域（全文 896 处引用，876 处在 `writers_init()`
之外；无既有访问器、`Emitter` 无 `slices` 字段），19 字段布局不变，留待另卡设计。
`EmitWriters` 文件级 globals 由 22 → 17（16 个保留存储 + `g_body_hook`），
source-audit H3 22 → 17；`--class a` 0、`--class b` 89 → 84、`ns_stateful_types` 15、
`--register` rows=84 scan=84 diff=0；seed 两段自举重签（144,500 行不变，仅 `EmitWriters.c` 与
manifest 变化），`check-seed` 两轮逐字节；`check-ast` 全绿、g1/g6/g7、libc/charstr、`oo-gates` 4/4、
source-audit 0 over baseline、`p88_metrics` 9/9（发射 C 131272 不变）；新增
`tools/emitslices_state_check.py`（38 例自测）+ `test/ast/p209_emitslices_state.sh` 接 `check-ast`；
`tools/emit_backptr_check.py` 同步 5 个持有槽名。前 33 片探针的绝对 `b/rows/scan` pin 同步为 84。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitInline` 的 `g_inl` → `writers_init()` 内 function-local `static`

`emit/EmitWriters.h.ct` 的 `static struct EmitInline g_inl;`（原 L518）已删除，改为 `writers_init()` 内
`static struct EmitInline inl_session;`，`inl_session.e = (struct Emitter *)self;` 与 `g_slices.inl =
&inl_session;` 保持。`EmitInlineOps`(12/12) 不变。`--class b` 59 → 54（本片 5 条捆绑），`--register` diff=0；
`tools/emitslices2_state_check.py` 覆迁移点。
