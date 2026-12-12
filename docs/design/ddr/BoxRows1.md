# DDR — Box 行批 1

> S0.5-02 W1；lib/core/Box.h.ct，17 项。

## Box

类型：Box
文件：lib/core/Box.h.ct
分类：value
责任：Box 位于 lib/core/Box.h.ct；字段：struct ct_Box_hdr *h, T *ptr；实例方法 6、static 1。
不变量：2 个字段在 Box 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Box。
生命周期：随 Box；会话/行按入口或池管理。
依赖及注入：由 Box 注入；不反向拥有上游宿主。
对外接口：retain, refs, release, drop, at, payload_offset。
变化点：保持 value；写者收回 Box；view 只读。
模式：value（单元数据）。
为什么是它：Box 的职责单一，放在 Box 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Box。
结构后果：字段保持：struct ct_Box_hdr *h; T *ptr。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Box -> Box。

## ct_Box_hdr

类型：ct_Box_hdr
文件：lib/core/Box.h.ct
分类：row
责任：BoxHdr 位于 lib/core/Box.h.ct；字段：int refs, int aux；实例方法 0、static 0。
不变量：2 个字段在 Box 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Box。
生命周期：随 Box；会话/行按入口或池管理。
依赖及注入：由 Box 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Box；view 只读。
模式：row（单元数据）。
为什么是它：BoxHdr 的职责单一，放在 Box 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Box。
结构后果：字段保持：int refs; int aux。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_Box_hdr -> ct_Box_hdr。
