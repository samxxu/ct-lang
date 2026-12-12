# DDR — EmitBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/EmitBoundary.h.ct，17 项。

## EmitBoundary

类型：EmitBoundary
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：row
责任：EmitBoundary 是 selfhost/ct-ast/build/EmitBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitBoundaryRun 提供。
不变量：不持有状态；不复制 EmitBoundaryRun 的字段；只做纯转发或名称锚点。
状态归属：EmitBoundaryRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBoundaryRun。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitBoundary -> EmitBoundary。

## ct_EmitBoundaryCfg

类型：ct_EmitBoundaryCfg
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryCfg 是 selfhost/ct-ast/build/EmitBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_EmitBoundaryRun 提供。
不变量：不持有状态；不复制 ct_EmitBoundaryRun 的字段；只做纯转发或名称锚点。
状态归属：ct_EmitBoundaryRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundaryCfg 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitBoundaryCfg -> ct_EmitBoundaryCfg。

## ct_EmitBoundaryPlan

类型：ct_EmitBoundaryPlan
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryPlan 是 selfhost/ct-ast/build/EmitBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_EmitBoundaryRun 提供。
不变量：不持有状态；不复制 ct_EmitBoundaryRun 的字段；只做纯转发或名称锚点。
状态归属：ct_EmitBoundaryRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundaryPlan 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitBoundaryPlan -> ct_EmitBoundaryPlan。

## ct_EmitBoundaryRun

类型：ct_EmitBoundaryRun
文件：selfhost/ct-ast/build/EmitBoundary.h.ct
分类：object
责任：EmitBoundaryRun 是 selfhost/ct-ast/build/EmitBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_EmitBoundaryRun 提供。
不变量：不持有状态；不复制 ct_EmitBoundaryRun 的字段；只做纯转发或名称锚点。
状态归属：ct_EmitBoundaryRun。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_EmitBoundaryRun 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitBoundaryRun 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_EmitBoundaryRun。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitBoundaryRun -> ct_EmitBoundaryRun。
