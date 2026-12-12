# DDR — PkgLock 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgLock.h.ct，17 项。

## LockParsedRow

类型：LockParsedRow
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：row
责任：LockParsedRow 位于 selfhost/ct-ast/pkg/PkgLock.h.ct；字段：char *full, const char *bare, char ver[32] 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 PkgLockNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：PkgLockNs。
生命周期：随 PkgLockNs；会话/行按入口或池管理。
依赖及注入：由 PkgLockNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：LockRow 位于 selfhost/ct-ast/pkg/PkgLock.h.ct；字段：const char *name, char ver[32], const char *ns 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 PkgLockNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：PkgLockNs。
生命周期：随 PkgLockNs；会话/行按入口或池管理。
依赖及注入：由 PkgLockNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：PkgLock 是 selfhost/ct-ast/pkg/PkgLock.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgStore 提供。
不变量：不持有状态；不复制 PkgStore 的字段；只做纯转发或名称锚点。
状态归属：PkgStore。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses) 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgLock 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; 11 direct &g_pkg uses)。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgLock -> PkgLock。

## ct_PkgLockNs

类型：ct_PkgLockNs
文件：selfhost/ct-ast/pkg/PkgLock.h.ct
分类：object
责任：PkgLockNs 是 selfhost/ct-ast/pkg/PkgLock.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_PkgStoreNs 提供。
不变量：不持有状态；不复制 ct_PkgStoreNs 的字段；只做纯转发或名称锚点。
状态归属：ct_PkgStoreNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：pkgo_lock_reserve; pkg_lockrows_ensure; pkg_lockparsed_ensure; pkg_ptrrows_ensure; pkgo_recs_ensure; pkg_verify_lock; pkg_lock_keep; pkg_update_v2; pkg_update; pkg_verify_strict; pkg_verify; manifest_strict_default。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgLockNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgLockNs is a non-owner viewer)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_PkgLockNs -> ct_PkgLockNs。
