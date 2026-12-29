# DDR — ExprTypeParse 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct，17 项。

## ExprTypeParseHost

类型：ExprTypeParseHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct
分类：session
责任：ExprTypeParse 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct；字段：struct Expr *e, struct TypeSpelling spelling。
不变量：2 个字段由 Expr 方法写；外部只读。
状态归属：Expr。
生命周期：随 Expr；会话/行按入口或池管理。唯一实例是
`ExprTypeParseNs::host()` 内的 function-local `static struct ExprTypeParseHost expr_type_parse_session`
（进程期，不计入 DG-09 (a)/(b)；SH-209 DG-09 阶段 II 第十六片 2026-12-29，
文件作用域 `g_expr_type_parse` 已删除；同单元保留的 `g_expr_inst_override` 属 Expr，不随本片）。
依赖及注入：由 Expr 注入；不反向拥有上游宿主。
对外接口：functor_type_ahead, is_type_word, type_append, parse_type, parse_type_text, parse_inst_type, parse_inst_type_text。
变化点：保持 session；写者收回 Expr；view 只读。
模式：session（单元数据）。
为什么是它：ExprTypeParse 的职责单一，放在 Expr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Expr。
持有槽：`ExprTypeParseNs::host()` 内 function-local static；唯一的 trait-impl vptr 静态初始化
（`ExprTypeParse` → `__grammar_exprtypeparse_vptr`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，产物集/ABI 不变。
测试策略：check-ast 0 failed；type_cap ExprTypeParseHost row/2/7（2 字段 / 7 实例方法，only-down）；
`tools/exprtypeparse_state_check.py` + `test/ast/p209_exprtypeparse_state.sh`。
结构后果：字段保持：struct Expr *e; struct TypeSpelling spelling。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypeParseHost -> ExprTypeParseHost。
