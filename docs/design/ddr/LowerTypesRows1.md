# DDR — LowerTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LowerTypes.h.ct，17 项。

## LowerTypes

类型：LowerTypes
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LowerTypes 是 LowerTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LowerSession 下有效 id；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话/行按入口或池管理。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LowerSession 方法；无新 get/singleton。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（单元数据）。
为什么是它：LowerTypes 的职责单一，放在 LowerSession 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerTypes -> LowerTypes。

## ct_LwTypesNs1

类型：ct_LwTypesNs1
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：object
责任：LwTypesNs1 是 LowerTypes 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader) 下有效 id；写者唯一。
状态归属：LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader)。
生命周期：随 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader)；会话/行按入口或池管理。
依赖及注入：由 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader) 方法；无新 get/singleton。
变化点：保持 object；写者收回 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader)；view 只读。
模式：object（单元数据）。
为什么是它：LwTypesNs1 的职责单一，放在 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwTypesNs1 -> ct_LwTypesNs1。

## ct_LwTypesNs2

类型：ct_LwTypesNs2
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：object
责任：LwTypesNs2 是 LowerTypes 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LwTypesNs2 下有效 id；写者唯一。
状态归属：LwTypesNs2。
生命周期：随 LwTypesNs2；会话/行按入口或池管理。
依赖及注入：由 LwTypesNs2 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LwTypesNs2 方法；无新 get/singleton。
变化点：保持 object；写者收回 LwTypesNs2；view 只读。
模式：object（单元数据）。
为什么是它：LwTypesNs2 的职责单一，放在 LwTypesNs2 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwTypesNs2。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwTypesNs2 -> ct_LwTypesNs2。

## ct_lw_container_prefix

类型：ct_lw_container_prefix
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LwContainerPrefix 是 LowerTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LowerSession 下有效 id；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话/行按入口或池管理。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LowerSession 方法；无新 get/singleton。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（单元数据）。
为什么是它：LwContainerPrefix 的职责单一，放在 LowerSession 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char *prefix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwContainerPrefix -> ct_lw_container_prefix。

## ct_lw_own_type

类型：ct_lw_own_type
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LwOwnType 是 LowerTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LowerSession 下有效 id；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话/行按入口或池管理。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LowerSession 方法；无新 get/singleton。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（单元数据）。
为什么是它：LwOwnType 的职责单一，放在 LowerSession 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char *type; const char *prefix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwOwnType -> ct_lw_own_type。
