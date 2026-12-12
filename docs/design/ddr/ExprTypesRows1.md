# DDR — ExprTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprBinding.h.ct,selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprClosure.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprInstantiate.h.ct,selfhost/ct-ast/grammar/ExprStaticType.h.ct,selfhost/ct-ast/grammar/ExprTypeParse.h.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct，17 项。

## Expr

类型：Expr
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprBinding.h.ct,selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprClosure.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprInstantiate.h.ct,selfhost/ct-ast/grammar/ExprStaticType.h.ct,selfhost/ct-ast/grammar/ExprTypeParse.h.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct
分类：object
责任：Expr 是 ExprTypes 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Expr 下有效 id；写者唯一。
状态归属：Expr。
生命周期：随 Expr；会话/行按入口或池管理。
依赖及注入：由 Expr 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Expr 方法；无新 get/singleton。
变化点：保持 object；写者收回 Expr；view 只读。
模式：object（单元数据）。
为什么是它：Expr 的职责单一，放在 Expr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Expr。
结构后果：字段保持：struct ct_ExprWire wire; struct ct_ExprTables tables; struct ct_ExprModes modes; struct PrecedenceChain prec; struct ct_ExprSlices slices。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Expr -> Expr。
