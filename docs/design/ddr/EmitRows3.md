# DDR — Emit 行批 3

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitCall

类型：EmitCall
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitCall 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_expr_call,em_expr_mcall,em_mc_own_args,em_mc_aux5,em_mc_aux12,em_mc_aux6。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitCall 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCall -> EmitCall。

## EmitCallTail

类型：EmitCallTail
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：value
责任：EmitCallTail 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_mc_aux7,em_mc_aux9,em_mc_aux11,em_mc_tail。
变化点：保持 value；写者收回 Emitter；view 只读。
模式：value（Emit 数据/会话）。
为什么是它：EmitCallTail 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCallTail -> EmitCallTail。

## EmitClosureHost

类型：EmitClosureHost
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：value
责任：EmitClosure 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_closure_arg,emit_closure_decl,emit_closure_env,emit_closure_fn,emit_closure_values。
变化点：保持 value；写者收回 Emitter；view 只读。
模式：value（Emit 数据/会话）。
为什么是它：EmitClosure 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitClosureHost -> EmitClosureHost。

## EmitCond

类型：EmitCond
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitCond 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：cond_has_hoist,lower_conditionals,cond_result_ctype,leaf_assign,lower_bool_into,lower_value_into,lower_cond_node,lower_cond_to_var。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitCond 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCond -> EmitCond。

## EmitControl

类型：EmitControl
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitControl 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_node_if,em_node_for,em_node_foreach,em_node_while,em_node_dowhile,em_node_loop,em_node_switch。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitControl 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitControl -> EmitControl。

## EmitExpr

类型：EmitExpr
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitExpr 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e, int bypass_node。
不变量：2 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_type_name,emit_type_name_dims,emit_ref_arg,emit_value_for,emit_cond,emit_indent,emit_expr,emit_outconv,em_expr_slice_get,em_expr_slice_index,em_expr_slice_range。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitExpr 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e; int bypass_node。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitExpr -> EmitExpr。

## EmitExprKind

类型：EmitExprKind
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitExprKind 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_expr_addr,em_expr_adtctor,em_expr_arrow,em_expr_assign,em_expr_bin,em_expr_bin_comma,em_expr_box,em_expr_cast,em_expr_compound,em_expr_deref,em_expr_fnum,em_expr_index,em_expr_into,em_expr_into_self,em_expr_member,em_expr_newobj,em_expr_num,em_expr_offsetof,em_expr_opt,em_expr_post,em_expr_pre,em_expr_raw,em_expr_sizeof,em_expr_tern,em_expr_unary,em_expr_vaarg。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitExprKind 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitExprKind -> EmitExprKind。

## EmitFunc

类型：EmitFunc
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitFunc 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_node_func,em_node_ret。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitFunc 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitFunc -> EmitFunc。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitCond`/`EmitExpr` 的 `g_cond`/`g_expr` → `writers_init()` 内 function-local `static`

`EmitCond` 的 `static struct EmitCond g_cond;` 与 `EmitExpr` 的 `static struct EmitExpr g_expr;` 已删除，
唯一实例分别由既有 `writers_init()` 内 `static struct EmitCond cond_session;` 与 `static struct EmitExpr
expr_session;` 持有；`writers_init()` 设置 `cond_session.e`/`expr_session.e = (struct Emitter *)self`、
`g_slices.cond = &cond_session`、`g_slices.expr = &expr_session`，并设置 `expr_session.bypass_node = -1`
（原 `g_expr.bypass_node = -1`）。`EmitCond` 的字段 `struct Emitter *e` 与 `EmitCondOps` 8 个实例方法、
`EmitExpr` 的 `struct Emitter *e; int bypass_node` 与 `EmitExprOps` 11 个实例方法保持；未新增
get()/类型/字段/方法。`--class b` 89 → 84（本片 5 条捆绑），`--register` rows=84 scan=84 diff=0，
`ns_stateful_types` 15；seed 两段自举重签（144,500 行不变），`check-seed` 两轮；`check-ast` 全绿；
`tools/emitslices_state_check.py` + `test/ast/p209_emitslices_state.sh` 覆这两个迁移点；
`tools/emit_backptr_check.py` 的持有槽名同步为 `cond_session`/`expr_session`。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitExprKind`/`EmitCall`/`EmitCallTail` 的 `g_exprkind`/`g_call`/`g_calltail` → `writers_init()` 内 function-local `static`

`emit/EmitWriters.h.ct` 的 3 条 (b) slice 单例（`g_exprkind` 原 L519、`g_call` L520、`g_calltail` L521）已删除，
改为 `writers_init()` 内 `exprkind_session`/`call_session`/`calltail_session`，3 条 `.e` 与 3 条 `g_slices.*` 接线
保持。`EmitExprKindOps`(26/26) / `EmitCallOps`(6/6) / `EmitCallTailOps`(4/4) 不变。`--class b` 59 → 54
（5 条捆绑片），`--register` diff=0；`emitslices2_state_check.py` 覆 3 迁移点。
