# DDR — UnitGraph 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/UnitGraph.h.ct，17 项。

## UnitGraph

类型：UnitGraph
文件：selfhost/ct-ast/build/UnitGraph.h.ct
分类：row
责任：UnitGraph 是 UnitGraph 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 UnitGraphNs 下有效 id；写者唯一。
状态归属：UnitGraphNs。
生命周期：随 UnitGraphNs；会话/行按入口或池管理。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 UnitGraphNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 UnitGraphNs；view 只读。
模式：row（单元数据）。
为什么是它：UnitGraph 的职责单一，放在 UnitGraphNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNs。
结构后果：字段保持：struct Unit *units; int n。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitGraph -> UnitGraph。

## ct_UnitGraphNs

类型：ct_UnitGraphNs
文件：selfhost/ct-ast/build/UnitGraph.h.ct
分类：object
责任：UnitGraphNs 是 UnitGraph 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 UnitGraphNs 下有效 id；写者唯一。
状态归属：UnitGraphNs。
生命周期：随 UnitGraphNs；会话/行按入口或池管理。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 UnitGraphNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 UnitGraphNs；view 只读。
模式：object（单元数据）。
为什么是它：UnitGraphNs 的职责单一，放在 UnitGraphNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitGraphNs -> ct_UnitGraphNs。

## ct_UnitGraphNsRec

类型：ct_UnitGraphNsRec
文件：selfhost/ct-ast/build/UnitGraph.h.ct
分类：namespace
责任：UnitGraphNsRec 是 UnitGraph 的namespace，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 UnitGraphNsRec 下有效 id；写者唯一。
状态归属：UnitGraphNsRec。
生命周期：随 UnitGraphNsRec；会话/行按入口或池管理。
依赖及注入：由 UnitGraphNsRec 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 UnitGraphNsRec 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 UnitGraphNsRec；view 只读。
模式：namespace（单元数据）。
为什么是它：UnitGraphNsRec 的职责单一，放在 UnitGraphNsRec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNsRec。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitGraphNsRec -> ct_UnitGraphNsRec。
