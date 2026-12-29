# DDR — ExprStaticType 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct，17 项。

## ExprStaticTypeHost

类型：ExprStaticTypeHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct
分类：object
责任：ExprStaticType 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct；字段：struct Expr *e, struct ChkPos pos。
不变量：2 个字段由 ExprStaticType 方法写；外部只读。
状态归属：ExprStaticType。
生命周期：随 ExprStaticType；会话/行按入口或池管理。唯一实例是
`ExprStaticTypeNs::host()` 内的 function-local `static struct ExprStaticTypeHost expr_static_type_session`
（进程期，不计入 DG-09 (a)/(b)；SH-209 DG-09 阶段 II 第十四片 2026-12-29，
文件作用域 `g_expr_static_type` 已删除）。
依赖及注入：由 ExprStaticType 注入；不反向拥有上游宿主。
对外接口：parse_array_dims, tok_is_type_name, next_is_type_name, offsetof_ahead, fnptr_field, const_ok, ctype_expand_text, ctype_expand, fnptr_ret_text, fnptr_ret, peel_ptr_text, peel_ptr …。
变化点：保持 object；写者收回 ExprStaticType；view 只读。
模式：object（单元数据）。
为什么是它：ExprStaticType 的职责单一，放在 ExprStaticType 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprStaticType。
持有槽：`ExprStaticTypeNs::host()` 内 function-local static；三条 trait-impl 的 vptr 静态初始化
（`ExprStaticType` / `ExprStaticTypeCtypeOps` / `ExprStaticTypeFnptrOps`）仍由 emitter 的
`emit_vptr_stmts` 写进该函数局部 static 的初始化器，产物集/ABI 不变。
测试策略：check-ast 0 failed；type_cap ExprStaticTypeHost row/2/22（17 实例方法，only-down）；
`tools/exprstatictype_state_check.py` + `test/ast/p209_exprstatictype_state.sh`。
结构后果：字段保持：struct Expr *e; struct ChkPos pos。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprStaticTypeHost -> ExprStaticTypeHost。
