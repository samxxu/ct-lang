# DDR — StrPool 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/StrPool.h.ct，17 项。

## StrPool

类型：StrPool
文件：selfhost/ct-ast/ast/StrPool.h.ct
分类：row
责任：StrPool 是 StrPool 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record) 下有效 id；写者唯一。
状态归属：StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record)。
生命周期：随 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record)；会话/行按入口或池管理。
依赖及注入：由 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record) 方法；无新 get/singleton。
变化点：保持 row；写者收回 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record)；view 只读。
模式：row（单元数据）。
为什么是它：StrPool 的职责单一，放在 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record)。
结构后果：字段保持：char *pool; int len; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StrPool -> StrPool。

## ct_StrPoolNs

类型：ct_StrPoolNs
文件：selfhost/ct-ast/ast/StrPool.h.ct
分类：object
责任：StrPool 是 StrPool 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StrPool 下有效 id；写者唯一。
状态归属：StrPool。
生命周期：随 StrPool；会话/行按入口或池管理。
依赖及注入：由 StrPool 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StrPool 方法；无新 get/singleton。
变化点：保持 object；写者收回 StrPool；view 只读。
模式：object（单元数据）。
为什么是它：StrPool 的职责单一，放在 StrPool 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StrPool。
结构后果：字段保持：char *pool; int len; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StrPool -> ct_StrPoolNs。
