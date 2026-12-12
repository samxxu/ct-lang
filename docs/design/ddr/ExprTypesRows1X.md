# DDR — ExprTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct，17 项。

## ct_ExprTypes

类型：ct_ExprTypes
文件：selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct
分类：object
责任：ExprTypes 是 ExprTypes 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprTypes 下有效 id；写者唯一。
状态归属：ExprTypes。
生命周期：随 ExprTypes；会话/行按入口或池管理。
依赖及注入：由 ExprTypes 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprTypes 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprTypes；view 只读。
模式：object（单元数据）。
为什么是它：ExprTypes 的职责单一，放在 ExprTypes 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypes。
结构后果：字段保持：struct Expr *e; int assign_ok; int dollar_ok; int range_ctx; int static_init; int try_ban; int ntry_cleanup; int try_cleanup_node[512]; int try_cleanup_head[512]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypes -> ct_ExprTypes。
