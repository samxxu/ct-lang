# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct，17 项。

## ExprCallCheck

类型：ExprCallCheck
文件：selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprCallCheck 位于 selfhost/ct-ast/grammar/ExprCallCheck.type.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, struct CallSite site。
不变量：2 个字段由 ExprCallCheck 方法写；外部只读。
状态归属：ExprCallCheck。
生命周期：随 ExprCallCheck；会话/行按入口或池管理。
依赖及注入：由 ExprCallCheck 注入；不反向拥有上游宿主。
对外接口：binding_convert + arity_check, map_arity, argtype_mismatch, argtype_check, argtype_check_static, record_call, recv_mut_check（8 实例）+ get（static accessor）。
变化点：S3-02b 删除 ct_ExprCallCheckNs，7 个调用判断并入 ExprBinding trait impl；get 为 inherent accessor。
模式：object（单元数据）。
为什么是它：ExprCallCheck 的职责单一，放在 ExprCallCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCallCheck。
结构后果：字段保持：struct Expr * e; struct CallSite site；8 实例 + 1 static；无 facade/namespace。
测试策略：check-ast 0 failed；type_cap ExprCallCheck 9（8 实例 + get）；该单元夹具。
C 名映射：ExprCallCheck -> ExprCallCheck。
