# DDR — EmitBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/EmitBoundary.h.ct，17 项。

## EmitBoundary

类型：EmitBoundary
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：row
责任：EmitBoundary 是 EmitBoundary 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 EmitBoundaryRun 下有效 id；写者唯一。
状态归属：EmitBoundaryRun。
生命周期：随 EmitBoundaryRun；会话/行按入口或池管理。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 EmitBoundaryRun 方法；无新 get/singleton。
变化点：保持 row；写者收回 EmitBoundaryRun；view 只读。
模式：row（单元数据）。
为什么是它：EmitBoundary 的职责单一，放在 EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundary -> EmitBoundary。

## ct_EmitBoundaryCfg

类型：ct_EmitBoundaryCfg
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryCfg 是 EmitBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_EmitBoundaryRun 下有效 id；写者唯一。
状态归属：ct_EmitBoundaryRun。
生命周期：随 ct_EmitBoundaryRun；会话/行按入口或池管理。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_EmitBoundaryRun 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_EmitBoundaryRun；view 只读。
模式：object（单元数据）。
为什么是它：EmitBoundaryCfg 的职责单一，放在 ct_EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundaryCfg -> ct_EmitBoundaryCfg。

## ct_EmitBoundaryPlan

类型：ct_EmitBoundaryPlan
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryPlan 是 EmitBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_EmitBoundaryRun 下有效 id；写者唯一。
状态归属：ct_EmitBoundaryRun。
生命周期：随 ct_EmitBoundaryRun；会话/行按入口或池管理。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_EmitBoundaryRun 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_EmitBoundaryRun；view 只读。
模式：object（单元数据）。
为什么是它：EmitBoundaryPlan 的职责单一，放在 ct_EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundaryPlan -> ct_EmitBoundaryPlan。

## ct_EmitBoundaryRun

类型：ct_EmitBoundaryRun
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryRun 是 EmitBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_EmitBoundaryRun 下有效 id；写者唯一。
状态归属：ct_EmitBoundaryRun。
生命周期：随 ct_EmitBoundaryRun；会话/行按入口或池管理。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_EmitBoundaryRun 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_EmitBoundaryRun；view 只读。
模式：object（单元数据）。
为什么是它：EmitBoundaryRun 的职责单一，放在 ct_EmitBoundaryRun 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundaryRun -> ct_EmitBoundaryRun。
