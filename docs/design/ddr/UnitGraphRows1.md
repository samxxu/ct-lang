# DDR — UnitGraph 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/UnitGraph.h.ct，17 项。

## UnitGraph

类型：UnitGraph
文件：selfhost/ct-ast/build/UnitGraph.h.ct
分类：row
责任：UnitGraph 位于 selfhost/ct-ast/build/UnitGraph.h.ct；字段：struct Unit *units, int n；实例方法 0、static 0。
不变量：2 个字段在 UnitGraphNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：UnitGraphNs。
生命周期：随 UnitGraphNs；会话/行按入口或池管理。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：UnitGraphNs 是 selfhost/ct-ast/build/UnitGraph.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 UnitGraphNs 提供。
不变量：不持有状态；不复制 UnitGraphNs 的字段；只做纯转发或名称锚点。
状态归属：UnitGraphNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 UnitGraphNs 注入；不反向拥有上游宿主。
对外接口：unitgraph_reaches; unitgraph_cache_order。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：UnitGraphNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_UnitGraphNs -> ct_UnitGraphNs。

## ct_UnitGraphNsRec

类型：ct_UnitGraphNsRec
文件：selfhost/ct-ast/build/UnitGraph.h.ct
分类：namespace
责任：UnitGraphNsRec 是 selfhost/ct-ast/build/UnitGraph.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 UnitGraphNsRec 提供。
不变量：不持有状态；不复制 UnitGraphNsRec 的字段；只做纯转发或名称锚点。
状态归属：UnitGraphNsRec。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 UnitGraphNsRec 注入；不反向拥有上游宿主。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：UnitGraphNsRec 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitGraphNsRec。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_UnitGraphNsRec -> ct_UnitGraphNsRec。
