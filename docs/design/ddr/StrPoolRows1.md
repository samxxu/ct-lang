# DDR — StrPool 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/StrPool.h.ct，17 项。

## StrPool

类型：StrPool
文件：selfhost/ct-ast/ast/StrPool.h.ct
分类：row
责任：StrPool 位于 selfhost/ct-ast/ast/StrPool.h.ct；字段：char *pool, int len, int cap；实例方法 0、static 0。
不变量：3 个字段在 StrPool 生命周期内一致；计数/容量成对；写者唯一。
状态归属：StrPool。
生命周期：随 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record)；会话/行按入口或池管理。
依赖及注入：由 StrPool (ct_StrPoolNs owns g_strpool; that namespace's singleton-instance row targets StrPool, so the singleton lives on the namespace row, not on this record) 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：StrPool 位于 selfhost/ct-ast/ast/StrPool.h.ct；字段：char *pool, int len, int cap；实例方法 4、static 1。
不变量：3 个字段在 StrPool 生命周期内一致；计数/容量成对；写者唯一。
状态归属：StrPool。
生命周期：随 StrPool；会话/行按入口或池管理。
依赖及注入：由 StrPool 注入；不反向拥有上游宿主。
对外接口：strpool_begin, strpool_put, strpool_end, strpool_at。
变化点：保持 object；写者收回 StrPool；view 只读。
模式：object（单元数据）。
为什么是它：StrPool 的职责单一，放在 StrPool 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StrPool。
结构后果：字段保持：char *pool; int len; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StrPoolNs -> ct_StrPoolNs。
