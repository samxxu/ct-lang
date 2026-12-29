# DDR — ExprInstantiate 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct，17 项。

## ExprInstantiateHost

类型：ExprInstantiateHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct
分类：object
责任：ExprInstantiate 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct；字段：struct Expr * e, int in_generic, char ** in_generic_tparam 等 4 字段。
不变量：4 个字段由 ExprInstantiate 方法写；外部只读。
状态归属：ExprInstantiate。
生命周期：随 ExprInstantiate；会话/行按入口或池管理。唯一实例是
`ExprInstantiateHost::get()` 内的 function-local `static struct ExprInstantiateHost expr_instantiate_session`
（进程期，不计入 DG-09 (a)/(b)；SH-209 DG-09 阶段 II 第十三片 2026-12-29，
文件作用域 `g_expr_instantiate` 已删除）。
依赖及注入：由 ExprInstantiate 注入；不反向拥有上游宿主。
对外接口：generic_instance, inst_subst_type, inst_subst_type_text, inst_arg_foreign, container_vptr_type, container_iface_ptr, container_elem_foreign, inst_make, inst_register_nested, inst_inherent_method, inst_static_method, static_call_ahead（12 实例）+ get（static accessor）。
变化点：S3-02d 删除 ct_ExprInstantiateNs（只含 host），方法本已在 ExprInstantiate trait impl；get 为 inherent accessor。
模式：object（单元数据）。
为什么是它：ExprInstantiate 的职责单一，放在 ExprInstantiate 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprInstantiate。
结构后果：字段保持：struct Expr * e; int in_generic; char ** in_generic_tparam; int in_generic_ntparam；12 实例 + 1 static。
持有槽：`get()` 内 function-local static；两条 trait-impl 的 vptr 静态初始化
（`ExprInstantiate` / `ExprInstantiateCallOps`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，产物集/ABI 不变。
测试策略：check-ast 0 failed；type_cap ExprInstantiateHost 13（12 实例 + get）；该单元夹具。
C 名映射：ExprInstantiateHost -> ExprInstantiateHost。
