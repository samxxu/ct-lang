# DDR — ExprOptional 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct，17 项。

> DG-09 阶段 II 第十一片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct ExprOptionalHost g_expr_optional;` 已删除（含相关 R3-1 注释）；唯一实例由既有
> `ExprOptionalHost::get()` 内 function-local `static struct ExprOptionalHost`
> 持有（函数作用域，不计入 (a)/(b)；D-117 形态优先）。`get()` 的
> 名称、签名和可见性保持不变，`Expr.h.ct` 的跨单元调用面不变；未新增
> 类型/字段/方法，1 个字段与 6 个实例方法不变；(b) 120 → 119。

## ExprOptionalHost

类型：ExprOptionalHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct
分类：object
责任：ExprOptional 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprOptional.type.ct；字段：struct Expr * e。
不变量：1 个字段由 ExprOptional 方法写；外部只读。
状态归属：ExprOptional。
生命周期：进程期单例（`ExprOptionalHost::get()` 内 function-local static）；随宿主调用经 `get()` 取得。
依赖及注入：由 ExprOptional 注入；不反向拥有上游宿主。
对外接口：opt_suffix_kind, opt_field, opt_subscript, opt_lvalue_check, opt_result_ok, parse_trait_inst_type（6 实例）+ get / trait_inst_spell（2 static）。
变化点：S3-03a 删除 ct_ExprOptionalNs；host() -> get()，trait_inst_spell 作为目标 static。
模式：object（单元数据）。
为什么是它：ExprOptional 的职责单一，放在 ExprOptional 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprOptional。
结构后果：字段保持：struct Expr * e；6 实例 + 2 static；无 facade/namespace；唯一实例从文件作用域移入 `ExprOptionalHost::get()` 的 function-local static，不新增文件作用域持有槽。
测试策略：check-ast 0 failed；type_cap ExprOptionalHost 8；该单元夹具。
C 名映射：ExprOptionalHost -> ExprOptionalHost。
