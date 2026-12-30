# DDR — StmtCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct，17 项。

## StmtAgg

类型：StmtAgg
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct
分类：object
责任：StmtAgg 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct；字段：struct Stmt *e, struct StmtOwn *own, struct StmtBrace *brace 等 5 字段。
不变量：5 个字段由 StmtAgg 方法写；外部只读。
状态归属：StmtAgg。
生命周期：随 StmtAgg；会话/行按入口或池管理。
依赖及注入：由 StmtAgg 注入；不反向拥有上游宿主。
对外接口：agg_lookahead_has_method, agg_struct_index, parse_struct_agg_init。
变化点：保持 object；写者收回 StmtAgg；view 只读。
模式：object（单元数据）。
为什么是它：StmtAgg 的职责单一，放在 StmtAgg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAgg。
结构后果：字段保持：struct Stmt *e; struct StmtOwn *own; struct StmtBrace *brace; struct StmtAssign *assign; struct StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtAgg -> StmtAgg。

## StmtAssign

类型：StmtAssign
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct
分类：object
责任：StmtAssign 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct；字段：struct Stmt *e, struct StmtAgg *agg, struct StmtOwn *own 等 5 字段。
不变量：5 个字段由 StmtAssign 方法写；外部只读。
状态归属：StmtAssign。
生命周期：随 StmtAssign；会话/行按入口或池管理。
依赖及注入：由 StmtAssign 注入；不反向拥有上游宿主。
对外接口：pdn_bind_local, pdn_brace_init, pdn_slice_init, pes_matseq, pd_slice_head, pd_register_var, pes_compound, pes_plain_assign。
变化点：保持 object；写者收回 StmtAssign；view 只读。
模式：object（单元数据）。
为什么是它：StmtAssign 的职责单一，放在 StmtAssign 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAssign。
结构后果：字段保持：struct Stmt *e; struct StmtAgg *agg; struct StmtOwn *own; struct StmtBrace *brace; struct StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtAssign -> StmtAssign。

## StmtBrace

类型：StmtBrace
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct
分类：object
责任：StmtBrace 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct；字段：struct Stmt * e, struct StmtAgg * agg, struct StmtOwn * own 等 5 字段。
不变量：5 个字段由 StmtBrace 方法写；外部只读。
状态归属：StmtBrace。
生命周期：随 StmtBrace；会话/行按入口或池管理。
依赖及注入：由 StmtBrace 注入；不反向拥有上游宿主。
对外接口：parse_vec_brace_init, map_decode_str_text, map_dup_key, parse_map_brace_init。
变化点：保持 object；写者收回 StmtBrace；view 只读。
模式：object（单元数据）。
为什么是它：StmtBrace 的职责单一，放在 StmtBrace 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBrace。
结构后果：字段保持：struct Stmt * e; struct StmtAgg * agg; struct StmtOwn * own; struct StmtAssign * assign; struct StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtBrace -> StmtBrace。

## StmtOwn

类型：StmtOwn
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct
分类：object
责任：StmtOwn 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct；字段：struct Stmt * e, struct StmtAgg * agg, struct StmtBrace * brace 等 5 字段。
不变量：5 个字段由 StmtOwn 方法写；外部只读。
状态归属：StmtOwn。
生命周期：随 StmtOwn；会话/行按入口或池管理。
依赖及注入：由 StmtOwn 注入；不反向拥有上游宿主。
对外接口：retire_before_return, retire_before_jump, return_reads_autodrop, closure_error, closure_var_index, closure_is_returned, check_closure_assign, check_closure_decl_init, check_borrow_delete, check_borrow_store, borrow_decl_ahead, mark_borrow …。
变化点：保持 object；写者收回 StmtOwn；view 只读。
模式：object（单元数据）。
为什么是它：StmtOwn 的职责单一，放在 StmtOwn 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtOwn。
结构后果：字段保持：struct Stmt * e; struct StmtAgg * agg; struct StmtBrace * brace; struct StmtAssign * assign; struct StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtOwn -> StmtOwn。

## StmtSpecial

类型：StmtSpecial
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct
分类：object
责任：StmtSpecial 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.type.ct；字段：struct Stmt * e, struct StmtAgg * agg, struct StmtOwn * own 等 5 字段。
不变量：5 个字段由 StmtSpecial 方法写；外部只读。
状态归属：StmtSpecial。
生命周期：随 StmtSpecial；会话/行按入口或池管理。
依赖及注入：由 StmtSpecial 注入；不反向拥有上游宿主。
对外接口：stmt_ps_static_assert, stmt_ps_errdefer, stmt_ps_defer, stmt_ps_return, stmt_ps_delete, stmt_ps_break, stmt_ps_continue, stmt_ps_do, stmt_ps_borrow, stmt_ps_own, stmt_ps_attribute, stmt_ps_alignas …。
变化点：保持 object；写者收回 StmtSpecial；view 只读。
模式：object（单元数据）。
为什么是它：StmtSpecial 的职责单一，放在 StmtSpecial 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtSpecial。
结构后果：字段保持：struct Stmt * e; struct StmtAgg * agg; struct StmtOwn * own; struct StmtBrace * brace; struct StmtAssign * assign。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtSpecial -> StmtSpecial。

## DG-09 阶段 II 捆绑迁移（D-119，2026-12-30）

同文件同宿主 `Stmt` 的五条 (b) 文件作用域值定义一并迁移（单片 ≤5）：`g_agg`、`g_own`、
`g_brace`、`g_assign`、`g_special`（原 `grammar/Stmt.h.ct:250..254`）。五个宿主的持有槽改为
既有 `ct_stmt_bind()` 内 function-local `static` 对象 `agg_session` / `own_session` /
`brace_session` / `assign_session` / `special_session`，函数内这五个名字及 slice 接线上的
全部 `&g_*` 引用改为局部变量地址；`g_stmt`（`Stmt.h.ct:4348`）保持文件作用域、留给后续片，
其 `g_stmt.slices.*` 接线未动。五个宿主的字段布局（各 5 字段）与 trait impl 实例方法
（3；15；4；7+1；10+3）全部保持，未新增 get()/类型/字段/方法/`char *`/goto；vptr 初始化器走
既有 `emit_vptr_stmts` 路径进入 function-local static。`--class b` 89 → 84，`--register`
diff=0，`ns_stateful_types` 仍 15，`--class a` 仍 0；`source-audit-baseline.tsv` 的
`Stmt.h.ct` H3 6 → 1（only-down，余下 H3 为 `g_stmt`）。
