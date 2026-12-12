# DDR — StmtCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct，17 项。

## ct_StmtAgg

类型：ct_StmtAgg
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtAgg 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Stmt *e, struct ct_StmtOwn *own, struct ct_StmtBrace *brace 等 5 字段；实例方法 3、static 0。
不变量：5 个字段在 StmtAgg 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtAgg。
生命周期：随 StmtAgg；会话/行按入口或池管理。
依赖及注入：由 StmtAgg 注入；不反向拥有上游宿主。
对外接口：agg_lookahead_has_method, agg_struct_index, parse_struct_agg_init。
变化点：保持 object；写者收回 StmtAgg；view 只读。
模式：object（单元数据）。
为什么是它：StmtAgg 的职责单一，放在 StmtAgg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAgg。
结构后果：字段保持：struct Stmt *e; struct ct_StmtOwn *own; struct ct_StmtBrace *brace; struct ct_StmtAssign *assign; struct ct_StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtAgg -> ct_StmtAgg。

## ct_StmtAssign

类型：ct_StmtAssign
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtAssign 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Stmt *e, struct ct_StmtAgg *agg, struct ct_StmtOwn *own 等 5 字段；实例方法 8、static 0。
不变量：5 个字段在 StmtAssign 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtAssign。
生命周期：随 StmtAssign；会话/行按入口或池管理。
依赖及注入：由 StmtAssign 注入；不反向拥有上游宿主。
对外接口：pdn_bind_local, pdn_brace_init, pdn_slice_init, pes_matseq, pd_slice_head, pd_register_var, pes_compound, pes_plain_assign。
变化点：保持 object；写者收回 StmtAssign；view 只读。
模式：object（单元数据）。
为什么是它：StmtAssign 的职责单一，放在 StmtAssign 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAssign。
结构后果：字段保持：struct Stmt *e; struct ct_StmtAgg *agg; struct ct_StmtOwn *own; struct ct_StmtBrace *brace; struct ct_StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtAssign -> ct_StmtAssign。

## ct_StmtBrace

类型：ct_StmtBrace
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtBrace 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Stmt * e, struct ct_StmtAgg * agg, struct ct_StmtOwn * own 等 5 字段；实例方法 4、static 0。
不变量：5 个字段在 StmtBrace 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtBrace。
生命周期：随 StmtBrace；会话/行按入口或池管理。
依赖及注入：由 StmtBrace 注入；不反向拥有上游宿主。
对外接口：parse_vec_brace_init, map_decode_str_text, map_dup_key, parse_map_brace_init。
变化点：保持 object；写者收回 StmtBrace；view 只读。
模式：object（单元数据）。
为什么是它：StmtBrace 的职责单一，放在 StmtBrace 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBrace。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtOwn * own; struct ct_StmtAssign * assign; struct ct_StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtBrace -> ct_StmtBrace。

## ct_StmtOwn

类型：ct_StmtOwn
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtOwn 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Stmt * e, struct ct_StmtAgg * agg, struct ct_StmtBrace * brace 等 5 字段；实例方法 15、static 0。
不变量：5 个字段在 StmtOwn 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtOwn。
生命周期：随 StmtOwn；会话/行按入口或池管理。
依赖及注入：由 StmtOwn 注入；不反向拥有上游宿主。
对外接口：retire_before_return, retire_before_jump, return_reads_autodrop, closure_error, closure_var_index, closure_is_returned, check_closure_assign, check_closure_decl_init, check_borrow_delete, check_borrow_store, borrow_decl_ahead, mark_borrow …。
变化点：保持 object；写者收回 StmtOwn；view 只读。
模式：object（单元数据）。
为什么是它：StmtOwn 的职责单一，放在 StmtOwn 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtOwn。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtBrace * brace; struct ct_StmtAssign * assign; struct ct_StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtOwn -> ct_StmtOwn。

## ct_StmtSpecial

类型：ct_StmtSpecial
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtSpecial 位于 selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Stmt * e, struct ct_StmtAgg * agg, struct ct_StmtOwn * own 等 5 字段；实例方法 13、static 0。
不变量：5 个字段在 StmtSpecial 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StmtSpecial。
生命周期：随 StmtSpecial；会话/行按入口或池管理。
依赖及注入：由 StmtSpecial 注入；不反向拥有上游宿主。
对外接口：stmt_ps_static_assert, stmt_ps_errdefer, stmt_ps_defer, stmt_ps_return, stmt_ps_delete, stmt_ps_break, stmt_ps_continue, stmt_ps_do, stmt_ps_borrow, stmt_ps_own, stmt_ps_attribute, stmt_ps_alignas …。
变化点：保持 object；写者收回 StmtSpecial；view 只读。
模式：object（单元数据）。
为什么是它：StmtSpecial 的职责单一，放在 StmtSpecial 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtSpecial。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtOwn * own; struct ct_StmtBrace * brace; struct ct_StmtAssign * assign。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtSpecial -> ct_StmtSpecial。
