# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct，17 项。

> DG-09 阶段 II 第十二片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct ExprCallCheck g_expr_call_check;` 已删除（含相关 R3-1 注释）；唯一实例由既有
> `ExprCallCheck::get()` 内 function-local `static struct ExprCallCheck`
> 持有（函数作用域，不计入 (a)/(b)；D-117 形态优先）。`get()` 的
> 名称、签名和可见性保持不变，`Expr.h.ct` 的跨单元调用面不变；未新增
> 类型/字段/方法，2 个字段与 8 个实例方法不变；(b) 119 → 118。

## ExprCallCheck

类型：ExprCallCheck
文件：selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprCallCheck 位于 selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, struct CallSite site。
不变量：2 个字段由 ExprCallCheck 方法写；外部只读。
状态归属：ExprCallCheck。
生命周期：进程期单例（`ExprCallCheck::get()` 内 function-local static）；随宿主调用经 `get()` 取得。
依赖及注入：由 ExprCallCheck 注入；不反向拥有上游宿主。
对外接口：binding_convert + arity_check, map_arity, argtype_mismatch, argtype_check, argtype_check_static, record_call, recv_mut_check（8 实例）+ get（static accessor）。
变化点：S3-02b 删除 ct_ExprCallCheckNs，7 个调用判断并入 ExprBinding trait impl；get 为 inherent accessor。
模式：object（单元数据）。
为什么是它：ExprCallCheck 的职责单一，放在 ExprCallCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCallCheck。
结构后果：字段保持：struct Expr * e; struct CallSite site；8 实例 + 1 static；无 facade/namespace；唯一实例从文件作用域移入 `ExprCallCheck::get()` 的 function-local static，不新增文件作用域持有槽。
测试策略：check-ast 0 failed；type_cap ExprCallCheck 9（8 实例 + get）；该单元夹具。
C 名映射：ExprCallCheck -> ExprCallCheck。
