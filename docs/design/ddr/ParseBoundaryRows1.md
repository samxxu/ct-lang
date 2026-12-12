# DDR — ParseBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/ParseBoundary.h.ct，17 项。

## ParseBoundary

类型：ParseBoundary
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：row
责任：ParseBoundary 是 ParseBoundary 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndCfg 下有效 id；写者唯一。
状态归属：BndCfg。
生命周期：随 BndCfg；会话/行按入口或池管理。
依赖及注入：由 BndCfg 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndCfg 方法；无新 get/singleton。
变化点：保持 row；写者收回 BndCfg；view 只读。
模式：row（单元数据）。
为什么是它：ParseBoundary 的职责单一，放在 BndCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndCfg。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ParseBoundary -> ParseBoundary。

## ct_BndCfg

类型：ct_BndCfg
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：object
责任：BndCfg 是 ParseBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndCfg 下有效 id；写者唯一。
状态归属：BndCfg。
生命周期：随 BndCfg；会话/行按入口或池管理。
依赖及注入：由 BndCfg 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndCfg 方法；无新 get/singleton。
变化点：保持 object；写者收回 BndCfg；view 只读。
模式：object（单元数据）。
为什么是它：BndCfg 的职责单一，放在 BndCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndCfg。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BndCfg -> ct_BndCfg。

## ct_BndImports

类型：ct_BndImports
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：object
责任：BndImports 是 ParseBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndImports 下有效 id；写者唯一。
状态归属：BndImports。
生命周期：随 BndImports；会话/行按入口或池管理。
依赖及注入：由 BndImports 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndImports 方法；无新 get/singleton。
变化点：保持 object；写者收回 BndImports；view 只读。
模式：object（单元数据）。
为什么是它：BndImports 的职责单一，放在 BndImports 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndImports。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BndImports -> ct_BndImports。

## ct_BndScan

类型：ct_BndScan
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：object
责任：BndScan 是 ParseBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndScan 下有效 id；写者唯一。
状态归属：BndScan。
生命周期：随 BndScan；会话/行按入口或池管理。
依赖及注入：由 BndScan 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndScan 方法；无新 get/singleton。
变化点：保持 object；写者收回 BndScan；view 只读。
模式：object（单元数据）。
为什么是它：BndScan 的职责单一，放在 BndScan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndScan。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BndScan -> ct_BndScan。

## ct_BndTables

类型：ct_BndTables
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：object
责任：BndTables 是 ParseBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndTables 下有效 id；写者唯一。
状态归属：BndTables。
生命周期：随 BndTables；会话/行按入口或池管理。
依赖及注入：由 BndTables 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndTables 方法；无新 get/singleton。
变化点：保持 object；写者收回 BndTables；view 只读。
模式：object（单元数据）。
为什么是它：BndTables 的职责单一，放在 BndTables 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndTables。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BndTables -> ct_BndTables。

## ct_BndUnit

类型：ct_BndUnit
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：object
责任：BndUnit 是 ParseBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BndUnit 下有效 id；写者唯一。
状态归属：BndUnit。
生命周期：随 BndUnit；会话/行按入口或池管理。
依赖及注入：由 BndUnit 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BndUnit 方法；无新 get/singleton。
变化点：保持 object；写者收回 BndUnit；view 只读。
模式：object（单元数据）。
为什么是它：BndUnit 的职责单一，放在 BndUnit 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndUnit。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BndUnit -> ct_BndUnit。
