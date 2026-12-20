# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct，17 项。

## ExprClosureHost

类型：ExprClosureHost
文件：selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprClosure 位于 selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, int cl_stack[16], int cl_pstart[16] 等 9 字段。
不变量：9 个字段由 ExprClosure 方法写；外部只读。
状态归属：ExprClosure。
生命周期：随 ExprClosure；会话/行按入口或池管理。
依赖及注入：由 ExprClosure 注入；不反向拥有上游宿主。
对外接口：type_is_fnptr, type_is_void_ptr, formal_is_env_fn, arg_is_closure, closure_arg_count, closure_arg_check, map_closure_check, decl_type_compat, parse_closure, closure_bind, closure_arg_bind（11 实例）+ get（static accessor）。
变化点：S3-02c 删除 ct_ExprClosureNs（只含 host），方法本已在 ExprClosure trait impl；get 为 inherent accessor。
模式：object（单元数据）。
为什么是它：ExprClosure 的职责单一，放在 ExprClosure 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprClosure。
结构后果：字段保持：struct Expr * e; int cl_stack[16]; int cl_pstart[16]; int ncl_stack; int into_ok; int into_node; long mat_state; (int, int) => int st_hook; int postfix_seed；11 实例 + 1 static。
测试策略：check-ast 0 failed；type_cap ExprClosureHost 12（11 实例 + get）；该单元夹具。
C 名映射：ExprClosureHost -> ExprClosureHost。
