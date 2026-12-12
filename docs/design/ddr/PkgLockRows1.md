# DDR — PkgLock 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgLock.h.ct，17 项。

## LockParsedRow

类型：LockParsedRow
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：row
责任：LockParsedRow 是 PkgLock 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgLockNs 下有效 id；写者唯一。
状态归属：PkgLockNs。
生命周期：随 PkgLockNs；会话/行按入口或池管理。
依赖及注入：由 PkgLockNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgLockNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgLockNs；view 只读。
模式：row（单元数据）。
为什么是它：LockParsedRow 的职责单一，放在 PkgLockNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgLockNs。
结构后果：字段保持：char *full; const char *bare; char ver[32]; char typ[16]; char *loc; char *nsr; char dig[80]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LockParsedRow -> LockParsedRow。

## LockRow

类型：LockRow
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：row
责任：LockRow 是 PkgLock 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgLockNs 下有效 id；写者唯一。
状态归属：PkgLockNs。
生命周期：随 PkgLockNs；会话/行按入口或池管理。
依赖及注入：由 PkgLockNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgLockNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgLockNs；view 只读。
模式：row（单元数据）。
为什么是它：LockRow 的职责单一，放在 PkgLockNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgLockNs。
结构后果：字段保持：const char *name; char ver[32]; const char *ns; char dig[80]; char *ipath。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LockRow -> LockRow。

## PkgLock

类型：PkgLock
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：row
责任：PkgLock 是 PkgLock 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses) 下有效 id；写者唯一。
状态归属：PkgStore (g_pkg non-owner; 11 direct &g_pkg uses)。
生命周期：随 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses)；view 只读。
模式：row（单元数据）。
为什么是它：PkgLock 的职责单一，放在 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgLock -> PkgLock。

## ct_PkgLockNs

类型：ct_PkgLockNs
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：object
责任：PkgLockNs 是 PkgLock 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer)。
生命周期：随 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer)；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer)；view 只读。
模式：object（单元数据）。
为什么是它：PkgLockNs 的职责单一，放在 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgLockNs -> ct_PkgLockNs。
