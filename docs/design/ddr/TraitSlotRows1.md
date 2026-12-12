# DDR — TraitSlot 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TraitSlot.h.ct，17 项。

## TraitSlot

类型：TraitSlot
文件：selfhost/ct-ast/semantics/TraitSlot.h.ct
分类：row
责任：TraitSlot 是 TraitSlot 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot 下有效 id；写者唯一。
状态归属：ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot。
生命周期：随 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot；会话/行按入口或池管理。
依赖及注入：由 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot；view 只读。
模式：row（单元数据）。
为什么是它：TraitSlot 的职责单一，放在 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_TraitSlotNs (`static struct Symbols *g_trait_slot_sym;`); row 477 merge target TraitSlot。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TraitSlot -> TraitSlot。

## ct_TraitSlotNs

类型：ct_TraitSlotNs
文件：selfhost/ct-ast/semantics/TraitSlot.h.ct
分类：object
责任：TraitSlot 是 TraitSlot 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TraitSlot 下有效 id；写者唯一。
状态归属：TraitSlot。
生命周期：随 TraitSlot；会话/行按入口或池管理。
依赖及注入：由 TraitSlot 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TraitSlot 方法；无新 get/singleton。
变化点：保持 object；写者收回 TraitSlot；view 只读。
模式：object（单元数据）。
为什么是它：TraitSlot 的职责单一，放在 TraitSlot 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TraitSlot。
结构后果：字段保持：struct Symbols *sym。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TraitSlot -> ct_TraitSlotNs。
