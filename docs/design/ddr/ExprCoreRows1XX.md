# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprCallCheck

类型：ct_ExprCallCheck
文件：selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprCallCheck 位于 selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr * e, struct CallSite site；实例方法 16、static 1。
不变量：2 个字段在 ExprCallCheck 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprCallCheck。
生命周期：随 ExprCallCheck；会话/行按入口或池管理。
依赖及注入：由 ExprCallCheck 注入；不反向拥有上游宿主。
对外接口：argtype_check, argtype_check_static, argtype_mismatch, arity_check, map_arity, record_call, recv_mut_check, argtype_check, argtype_check_static, argtype_mismatch, arity_check, binding_convert …。
变化点：保持 object；写者收回 ExprCallCheck；view 只读。
模式：object（单元数据）。
为什么是它：ExprCallCheck 的职责单一，放在 ExprCallCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCallCheck。
结构后果：字段保持：struct Expr * e; struct CallSite site。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprCallCheck -> ct_ExprCallCheck。
