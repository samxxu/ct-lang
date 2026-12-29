# DDR — ExprSubscript 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprSubscript.type.ct，17 项。

## ExprSubscriptHost

类型：ExprSubscriptHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprSubscript.type.ct
分类：object
责任：ExprSubscript 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprSubscript.type.ct；字段：struct Expr *e, int nview, int view_vi[64] 等 7 字段。
不变量：7 个字段由 ExprSubscript 方法写；外部只读。
状态归属：ExprSubscript。
生命周期：随 ExprSubscript；会话/行按入口或池管理。唯一实例是
`ExprSubscriptNs::host()` 内的 function-local `static struct ExprSubscriptHost expr_subscript_session`
（进程期，不计入 DG-09 (a)/(b)；SH-209 DG-09 阶段 II 第十五片 2026-12-29，
文件作用域 `g_expr_subscript` 已删除）。
依赖及注入：由 ExprSubscript 注入；不反向拥有上游宿主。
对外接口：custom_index_label_text, custom_index_label, custom_index_method, iface_index_method, custom_index_write_form, custom_index_suffix, const_key_fold。
变化点：保持 object；写者收回 ExprSubscript；view 只读。
模式：object（单元数据）。
为什么是它：ExprSubscript 的职责单一，放在 ExprSubscript 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprSubscript。
持有槽：`ExprSubscriptNs::host()` 内 function-local static；唯一的 trait-impl vptr 静态初始化
（`ExprSubscript` → `__grammar_exprsubscript_vptr`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，产物集/ABI 不变。
测试策略：check-ast 0 failed；type_cap ExprSubscriptHost row/7/7（7 实例方法，only-down）；
`tools/exprsubscript_state_check.py` + `test/ast/p209_exprsubscript_state.sh`。
结构后果：字段保持：struct Expr *e; int nview; int view_vi[64]; int view_cvi[64]; int view_bad[64]; int niter; const char *iter[8]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprSubscriptHost -> ExprSubscriptHost。
