# DDR — NodeRef 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/NodeRef.h.ct，17 项。

## NodeRef

类型：NodeRef
文件：selfhost/ct-ast/ast/NodeRef.h.ct
分类：row
责任：NodeRef 是 NodeRef 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 NodeRefNs 下有效 id；写者唯一。
状态归属：NodeRefNs。
生命周期：随 NodeRefNs；会话/行按入口或池管理。
依赖及注入：由 NodeRefNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 NodeRefNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 NodeRefNs；view 只读。
模式：row（单元数据）。
为什么是它：NodeRef 的职责单一，放在 NodeRefNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 NodeRefNs。
结构后果：字段保持：struct Arena * arena; int index。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：NodeRef -> NodeRef。

## ct_NodeRefNs

类型：ct_NodeRefNs
文件：selfhost/ct-ast/ast/NodeRef.h.ct
分类：object
责任：NodeRefNs 是 NodeRef 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 NodeRefNs 下有效 id；写者唯一。
状态归属：NodeRefNs。
生命周期：随 NodeRefNs；会话/行按入口或池管理。
依赖及注入：由 NodeRefNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 NodeRefNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 NodeRefNs；view 只读。
模式：object（单元数据）。
为什么是它：NodeRefNs 的职责单一，放在 NodeRefNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 NodeRefNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：NodeRefNs -> ct_NodeRefNs。
