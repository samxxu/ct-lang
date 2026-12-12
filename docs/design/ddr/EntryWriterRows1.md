# DDR — EntryWriter 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/EntryWriter.h.ct，17 项。

## EntryWriter

类型：EntryWriter
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：value
责任：EntryWriter 是 EntryWriter 的value，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 EmitBoundaryRun 下有效 id；写者唯一。
状态归属：EmitBoundaryRun。
生命周期：随 EmitBoundaryRun；会话/行按入口或池管理。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 EmitBoundaryRun 方法；无新 get/singleton。
变化点：保持 value；写者收回 EmitBoundaryRun；view 只读。
模式：value（单元数据）。
为什么是它：EntryWriter 的职责单一，放在 EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：字段保持：struct LModulePlan *plan; struct Program *program; struct Symbols *sym; struct Arena *arena; int *lay_units; int *lay_lives; int nlay; int emit_layout; int lib_root; int abi_n; con。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryWriter -> EntryWriter。

## ct_EntryMap

类型：ct_EntryMap
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：object
责任：EntryMap 是 EntryWriter 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 EntryMap 下有效 id；写者唯一。
状态归属：EntryMap。
生命周期：随 EntryMap；会话/行按入口或池管理。
依赖及注入：由 EntryMap 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 EntryMap 方法；无新 get/singleton。
变化点：保持 object；写者收回 EntryMap；view 只读。
模式：object（单元数据）。
为什么是它：EntryMap 的职责单一，放在 EntryMap 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EntryMap。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryMap -> ct_EntryMap。

## ct_EntryText

类型：ct_EntryText
文件：selfhost/ct-ast/emit/EntryWriter.h.ct
分类：object
责任：EntryText 是 EntryWriter 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 EntryText 下有效 id；写者唯一。
状态归属：EntryText。
生命周期：随 EntryText；会话/行按入口或池管理。
依赖及注入：由 EntryText 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 EntryText 方法；无新 get/singleton。
变化点：保持 object；写者收回 EntryText；view 只读。
模式：object（单元数据）。
为什么是它：EntryText 的职责单一，放在 EntryText 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EntryText。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EntryText -> ct_EntryText。
