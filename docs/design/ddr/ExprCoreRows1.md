# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprAdtCtor.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprAdtCtor

类型：ct_ExprAdtCtor
文件：selfhost/ct-ast/grammar/ExprAdtCtor.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprAdtCtor 位于 selfhost/ct-ast/grammar/ExprAdtCtor.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr * e。
不变量：1 个字段由 ExprAdtCtor 方法写；外部只读。
状态归属：ExprAdtCtor。
生命周期：随 ExprAdtCtor；会话/行按入口或池管理。
依赖及注入：由 ExprAdtCtor 注入；不反向拥有上游宿主。
对外接口：adt_ctor_ahead, new_ahead, parse_adt_ctor, parse_new_expr, Box_member_deref（5 实例）+ get（static accessor）。
变化点：S3-02a 删除 ct_ExprAdtCtorNs，两个读者并入 ExprNew trait impl；get 为 inherent accessor。
模式：object（单元数据）。
为什么是它：ExprAdtCtor 的职责单一，放在 ExprAdtCtor 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprAdtCtor。
结构后果：字段保持：struct Expr * e；5 实例 + 1 static；无 facade/namespace。
测试策略：check-ast 0 failed；type_cap ct_ExprAdtCtor 5；该单元夹具；goldens。
C 名映射：ct_ExprAdtCtor -> ct_ExprAdtCtor。
