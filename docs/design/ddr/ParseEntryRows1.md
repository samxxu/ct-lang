# DDR — ParseEntry 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/ParseEntry.h.ct，17 项。

## ParseEntry

类型：ParseEntry
文件：selfhost/ct-ast/semantics/ParseEntry.h.ct
分类：row
责任：ParseEntry 是 ParseEntry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PeEntry 下有效 id；写者唯一。
状态归属：PeEntry。
生命周期：随 PeEntry；会话/行按入口或池管理。
依赖及注入：由 PeEntry 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PeEntry 方法；无新 get/singleton。
变化点：保持 row；写者收回 PeEntry；view 只读。
模式：row（单元数据）。
为什么是它：ParseEntry 的职责单一，放在 PeEntry 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PeEntry。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ParseEntry -> ParseEntry。

## ct_PeEntry

类型：ct_PeEntry
文件：selfhost/ct-ast/semantics/ParseEntry.h.ct
分类：object
责任：PeEntry 是 ParseEntry 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner) 下有效 id；写者唯一。
状态归属：ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner)。
生命周期：随 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner)；会话/行按入口或池管理。
依赖及注入：由 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner)；view 只读。
模式：object（单元数据）。
为什么是它：PeEntry 的职责单一，放在 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem (g_sem owner; ct_PeEntry is the one-time binder, not an owner)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PeEntry -> ct_PeEntry。
