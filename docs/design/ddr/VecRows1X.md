# DDR — Vec 行批 1

> S0.5-02 W1；lib/core/Vec.h.ct，17 项。

## MapEntry

类型：MapEntry
文件：lib/core/Vec.h.ct
分类：row
责任：MapEntry 位于 lib/core/Vec.h.ct；字段：K key, V value；实例方法 0、static 0。
不变量：2 个字段在 Vec 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Vec。
生命周期：随 Vec；会话/行按入口或池管理。
依赖及注入：由 Vec 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Vec；view 只读。
模式：row（单元数据）。
为什么是它：MapEntry 的职责单一，放在 Vec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Vec。
结构后果：字段保持：K key; V value。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MapEntry -> MapEntry。

## Vec

类型：Vec
文件：lib/core/Vec.h.ct
分类：namespace
责任：Vec 位于 lib/core/Vec.h.ct；字段：struct ct_buf *h；实例方法 1、static 1。
不变量：1 个字段在 Vec 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Vec。
生命周期：随 Vec；会话/行按入口或池管理。
依赖及注入：由 Vec 注入；不反向拥有上游宿主。
对外接口：len,get,has,at,set,push,pop,clear,retain,release。
变化点：保持 namespace；写者收回 Vec；view 只读。
模式：namespace（单元数据）。
为什么是它：Vec 的职责单一，放在 Vec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Vec。
结构后果：字段保持：struct ct_buf *h。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Vec -> Vec。

## ct_buf

类型：ct_buf
文件：lib/core/Vec.h.ct
分类：row
责任：Buf 位于 lib/core/Vec.h.ct；字段：int refs, int len, int cap 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 Vec 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Vec。
生命周期：随 Vec；会话/行按入口或池管理。
依赖及注入：由 Vec 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Vec；view 只读。
模式：row（单元数据）。
为什么是它：Buf 的职责单一，放在 Vec 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Vec。
结构后果：字段保持：int refs; int len; int cap; void *data。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_buf -> ct_buf。
