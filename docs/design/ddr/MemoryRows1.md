# DDR — Memory 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/Memory.h.ct，17 项。

## Memory

类型：Memory
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：object
责任：Memory 是 Memory 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Memory 下有效 id；写者唯一。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Memory 方法；无新 get/singleton。
变化点：保持 object；写者收回 Memory；view 只读。
模式：object（单元数据）。
为什么是它：Memory 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：struct Arena * arena; struct Symbols * sym; const char * path; int in_builtin_layer; struct ct_OwnTable own; struct ct_LeakState leak; const char * errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Memory -> Memory。

## ct_LeakState

类型：ct_LeakState
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：row
责任：LeakState 是 Memory 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Memory 下有效 id；写者唯一。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Memory 方法；无新 get/singleton。
变化点：保持 row；写者收回 Memory；view 只读。
模式：row（单元数据）。
为什么是它：LeakState 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：int active; int frame; int impl; int ret_owned。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LeakState -> ct_LeakState。

## ct_OwnTable

类型：ct_OwnTable
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：row
责任：OwnTable 是 Memory 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Memory 下有效 id；写者唯一。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Memory 方法；无新 get/singleton。
变化点：保持 row；写者收回 Memory；view 只读。
模式：row（单元数据）。
为什么是它：OwnTable 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：int own_decl[4096]; int nowner; int own_kind[4096]; int own_var[4096]; int *own_base; int own_cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：OwnTable -> ct_OwnTable。
