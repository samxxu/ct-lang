# DDR — ModuleBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/ModuleBoundary.h.ct，17 项。

## ModuleBoundary

类型：ModuleBoundary
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：row
责任：ModuleBoundary 是 ModuleBoundary 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ModuleBoundaryNs 下有效 id；写者唯一。
状态归属：ModuleBoundaryNs。
生命周期：随 ModuleBoundaryNs；会话/行按入口或池管理。
依赖及注入：由 ModuleBoundaryNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ModuleBoundaryNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ModuleBoundaryNs；view 只读。
模式：row（单元数据）。
为什么是它：ModuleBoundary 的职责单一，放在 ModuleBoundaryNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleBoundaryNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ModuleBoundary -> ModuleBoundary。

## ct_CstdScanNs

类型：ct_CstdScanNs
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：object
责任：CstdScanNs 是 ModuleBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 CstdScanNs 下有效 id；写者唯一。
状态归属：CstdScanNs。
生命周期：随 CstdScanNs；会话/行按入口或池管理。
依赖及注入：由 CstdScanNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 CstdScanNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 CstdScanNs；view 只读。
模式：object（单元数据）。
为什么是它：CstdScanNs 的职责单一，放在 CstdScanNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CstdScanNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CstdScanNs -> ct_CstdScanNs。

## ct_ModuleBoundaryNs

类型：ct_ModuleBoundaryNs
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：object
责任：ModuleBoundaryNs 是 ModuleBoundary 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ModuleBoundaryNs 下有效 id；写者唯一。
状态归属：ModuleBoundaryNs。
生命周期：随 ModuleBoundaryNs；会话/行按入口或池管理。
依赖及注入：由 ModuleBoundaryNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ModuleBoundaryNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 ModuleBoundaryNs；view 只读。
模式：object（单元数据）。
为什么是它：ModuleBoundaryNs 的职责单一，放在 ModuleBoundaryNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleBoundaryNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ModuleBoundaryNs -> ct_ModuleBoundaryNs。
