# DDR — Vec 行批 1

> S0.5-02 W1；lib/core/String.h.ct,lib/core/Vec.h.ct，17 项。

## Map

类型：Map
文件：lib/core/String.h.ct,lib/core/Vec.h.ct
分类：value
责任：Map 位于 lib/core/String.h.ct,lib/core/Vec.h.ct；字段：struct ct_buf *h；实例方法 1、static 1。
不变量：1 个字段在 Map 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Map。
生命周期：随 Map；会话/行按入口或池管理。
依赖及注入：由 Map 注入；不反向拥有上游宿主。
对外接口：put,get,at,has,remove,clear,release,len,entry,retain。
变化点：保持 value；写者收回 Map；view 只读。
模式：value（单元数据）。
为什么是它：Map 的职责单一，放在 Map 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Map。
结构后果：字段保持：struct ct_buf *h。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Map -> Map。
