# DDR — ExprOptional 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct，17 项。

## ExprOptionalHost

类型：ExprOptionalHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct
分类：object
责任：ExprOptional 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct；字段：struct Expr * e。
不变量：1 个字段由 ExprOptional 方法写；外部只读。
状态归属：ExprOptional。
生命周期：随 ExprOptional；会话/行按入口或池管理。
依赖及注入：由 ExprOptional 注入；不反向拥有上游宿主。
对外接口：opt_suffix_kind, opt_field, opt_subscript, opt_lvalue_check, opt_result_ok, parse_trait_inst_type（6 实例）+ get / trait_inst_spell（2 static）。
变化点：S3-03a 删除 ct_ExprOptionalNs；host() -> get()，trait_inst_spell 作为目标 static。
模式：object（单元数据）。
为什么是它：ExprOptional 的职责单一，放在 ExprOptional 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprOptional。
结构后果：字段保持：struct Expr * e；6 实例 + 2 static；无 facade/namespace。
测试策略：check-ast 0 failed；type_cap ExprOptionalHost 8；该单元夹具。
C 名映射：ExprOptionalHost -> ExprOptionalHost。
