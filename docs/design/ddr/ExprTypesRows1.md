# DDR — ExprTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprBinding.type.ct,selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct，17 项。

## Expr

类型：Expr
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprBinding.type.ct,selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct
分类：object
责任：Expr 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprBinding.type.ct,selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprClosure.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprInstantiate.type.ct,selfhost/ct-ast/grammar/ExprStaticType.type.ct,selfhost/ct-ast/grammar/ExprTypeParse.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct；字段：struct ExprWire wire, struct ExprTables tables, struct ExprModes modes 等 5 字段。
不变量：5 个字段由 Expr 方法写；外部只读。
状态归属：Expr。
生命周期：随 Expr；会话/行按入口或池管理。
依赖及注入：由 Expr 注入；不反向拥有上游宿主。
对外接口：ci_candidates_text, ci_collect, ci_emit_failure, ci_is_private, ci_param_count, ci_param_type, ci_probe, ci_signature_text, ci_subst_type, ckf_builtin_base, ckf_candidates_text, ckf_is_adt …。
变化点：保持 object；写者收回 Expr；view 只读。
模式：object（单元数据）。
为什么是它：Expr 的职责单一，放在 Expr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Expr。
结构后果：字段保持：struct ExprWire wire; struct ExprTables tables; struct ExprModes modes; struct PrecedenceChain prec; struct ExprSlices slices。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Expr -> Expr。
