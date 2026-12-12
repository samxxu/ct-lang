# DDR — Pkg 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/Pkg.h.ct，17 项。

## ct_PkgCommandNs

类型：ct_PkgCommandNs
文件：selfhost/ct-ast/pkg/Pkg.h.ct
分类：object
责任：PkgCommandNs 是 Pkg 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer)。
生命周期：随 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer)；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer)；view 只读。
模式：object（单元数据）。
为什么是它：PkgCommandNs 的职责单一，放在 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgCommandNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgCommandNs -> ct_PkgCommandNs。
