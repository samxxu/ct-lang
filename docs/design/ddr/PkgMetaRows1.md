# DDR — PkgMeta 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgMeta.h.ct，17 项。

## DepList

类型：DepList
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：row
责任：DepList 是 PkgMeta 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs。
生命周期：随 ct_PkgStoreNs；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PkgStoreNs；view 只读。
模式：row（单元数据）。
为什么是它：DepList 的职责单一，放在 ct_PkgStoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs。
结构后果：字段保持：char ** spec; int n; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DepList -> DepList。

## IndexRow

类型：IndexRow
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：row
责任：IndexRow 是 PkgMeta 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs。
生命周期：随 ct_PkgStoreNs；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PkgStoreNs；view 只读。
模式：row（单元数据）。
为什么是它：IndexRow 的职责单一，放在 ct_PkgStoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs。
结构后果：字段保持：int line; char *dir; const char *name; const char *ver; const char *pub; char *url; char tag[64]; char dig[80]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：IndexRow -> IndexRow。

## PkgMeta

类型：PkgMeta
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：row
责任：PkgMeta 是 PkgMeta 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses) 下有效 id；写者唯一。
状态归属：PkgStore (g_pkg non-owner; 43 direct &g_pkg uses)。
生命周期：随 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses)；会话/行按入口或池管理。
依赖及注入：由 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses) 方法；无新 get/singleton。
变化点：保持 row；写者收回 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses)；view 只读。
模式：row（单元数据）。
为什么是它：PkgMeta 的职责单一，放在 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses)。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgMeta -> PkgMeta。

## ct_PkgMetaIndexNs

类型：ct_PkgMetaIndexNs
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：object
责任：PkgMetaIndexNs 是 PkgMeta 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer)。
生命周期：随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer)；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer)；view 只读。
模式：object（单元数据）。
为什么是它：PkgMetaIndexNs 的职责单一，放在 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgMetaIndexNs -> ct_PkgMetaIndexNs。

## ct_PkgMetaNs

类型：ct_PkgMetaNs
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：object
责任：PkgMetaNs 是 PkgMeta 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer)。
生命周期：随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer)；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer)；view 只读。
模式：object（单元数据）。
为什么是它：PkgMetaNs 的职责单一，放在 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgMetaNs -> ct_PkgMetaNs。
