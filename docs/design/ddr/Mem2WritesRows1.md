# DDR — Mem2Writes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Mem2Writes.h.ct，17 项。

## Mem2Writes

类型：Mem2Writes
文件：selfhost/ct-ast/grammar/Mem2Writes.h.ct
分类：row
责任：Mem2Writes 是 Mem2Writes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_Mem2WritesNs 下有效 id；写者唯一。
状态归属：ct_Mem2WritesNs。
生命周期：随 ct_Mem2WritesNs；会话/行按入口或池管理。
依赖及注入：由 ct_Mem2WritesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_Mem2WritesNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_Mem2WritesNs；view 只读。
模式：row（单元数据）。
为什么是它：Mem2Writes 的职责单一，放在 ct_Mem2WritesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_Mem2WritesNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Mem2Writes -> Mem2Writes。

## ct_mem2_arg

类型：ct_mem2_arg
文件：selfhost/ct-ast/grammar/Mem2Writes.h.ct
分类：row
责任：Mem2Arg 是 Mem2Writes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_Mem2WritesNs 下有效 id；写者唯一。
状态归属：ct_Mem2WritesNs。
生命周期：随 ct_Mem2WritesNs；会话/行按入口或池管理。
依赖及注入：由 ct_Mem2WritesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_Mem2WritesNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_Mem2WritesNs；view 只读。
模式：row（单元数据）。
为什么是它：Mem2Arg 的职责单一，放在 ct_Mem2WritesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_Mem2WritesNs。
结构后果：字段保持：int caller; int cparam; int callee; int argpos; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Mem2Arg -> ct_mem2_arg。

## ct_mem2_call

类型：ct_mem2_call
文件：selfhost/ct-ast/grammar/Mem2Writes.h.ct
分类：row
责任：Mem2Call 是 Mem2Writes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_Mem2WritesNs 下有效 id；写者唯一。
状态归属：ct_Mem2WritesNs。
生命周期：随 ct_Mem2WritesNs；会话/行按入口或池管理。
依赖及注入：由 ct_Mem2WritesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_Mem2WritesNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_Mem2WritesNs；view 只读。
模式：row（单元数据）。
为什么是它：Mem2Call 的职责单一，放在 ct_Mem2WritesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_Mem2WritesNs。
结构后果：字段保持：int caller; int callee; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Mem2Call -> ct_mem2_call。
