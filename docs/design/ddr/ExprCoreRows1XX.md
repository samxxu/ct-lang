# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprCallCheck

类型：ct_ExprCallCheck
文件：selfhost/ct-ast/grammar/ExprCallCheck.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprCallCheck 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCallCheck 下有效 id；写者唯一。
状态归属：ExprCallCheck。
生命周期：随 ExprCallCheck；会话/行按入口或池管理。
依赖及注入：由 ExprCallCheck 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCallCheck 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprCallCheck；view 只读。
模式：object（单元数据）。
为什么是它：ExprCallCheck 的职责单一，放在 ExprCallCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCallCheck。
结构后果：字段保持：struct Expr * e; struct CallSite site。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprCallCheck -> ct_ExprCallCheck。
