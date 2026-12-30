# DDR — Emit 行批 5

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitStmtDecl

类型：EmitStmtDecl
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitStmtDecl 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_node_decl,em_node_decls,emit_decl_chain。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitStmtDecl 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitStmtDecl -> EmitStmtDecl。

## EmitStmtMisc

类型：EmitStmtMisc
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitStmtMisc 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_node_block,em_node_break,em_node_cont,em_node_defer,em_node_defer_run,em_node_delete,em_node_empty,em_node_expr_matseq,em_node_expression_statement,em_node_goto,em_node_label,em_node_matseq,em_node_sassert,emit_cond_row,emit_cond_rows。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitStmtMisc 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitStmtMisc -> EmitStmtMisc。

## EmitSupport

类型：EmitSupport
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitSupport 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：emit_overload_suffix,node_mentions,unit_has_drop_impl,drop_visible,adt_row_for_emit,closure_var_lookup,em_expr_str,em_expr_var。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitSupport 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitSupport -> EmitSupport。

## EmitTry

类型：EmitTry
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitTry 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：em_expr_try,em_try_stmts。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitTry 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitTry -> EmitTry。

## EmitWritersNs

类型：EmitWritersNs
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：namespace
责任：EmitWritersNs 是 selfhost/ct-ast/emit/EmitWriters.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：cond_ctype_rank; em_cast_target_non_scalar; emit_find_group; path_base_ptr; em_cast_operand_primary; em_cast_write; em_postfix_base。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitWritersNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：0 字段（空结构体/占位）。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitWritersNs -> EmitWritersNs。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitTry` 的 `g_try` → `writers_init()` 内 function-local `static`

`emit/EmitWriters.h.ct` 的 `static struct EmitTry g_try;`（原 L522）已删除，改为 `writers_init()` 内
`static struct EmitTry try_session;`，`try_session.e = (struct Emitter *)self;` 与 `g_slices.try =
&try_session;` 保持。`EmitTryOps`(2/2) 不变。`--class b` 59 → 54（5 条捆绑片），`--register` diff=0；
`emitslices2_state_check.py` 覆迁移点。
