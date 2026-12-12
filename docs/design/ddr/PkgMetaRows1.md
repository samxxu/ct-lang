# DDR — PkgMeta 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/PkgMeta.h.ct，17 项。

## DepList

类型：DepList
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：row
责任：DepList 位于 selfhost/ct-ast/pkg/PkgMeta.h.ct；字段：char ** spec, int n, int cap；实例方法 0、static 0。
不变量：3 个字段在 ct_PkgStoreNs 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_PkgStoreNs。
生命周期：随 ct_PkgStoreNs；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：IndexRow 位于 selfhost/ct-ast/pkg/PkgMeta.h.ct；字段：int line, char *dir, const char *name 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 ct_PkgStoreNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PkgStoreNs。
生命周期：随 ct_PkgStoreNs；会话/行按入口或池管理。
依赖及注入：由 ct_PkgStoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：PkgMeta 是 selfhost/ct-ast/pkg/PkgMeta.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PkgStore 提供。
不变量：不持有状态；不复制 PkgStore 的字段；只做纯转发或名称锚点。
状态归属：PkgStore。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses) 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgMeta 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore (g_pkg non-owner; 43 direct &g_pkg uses)。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PkgMeta -> PkgMeta。

## ct_PkgMetaIndexNs

类型：ct_PkgMetaIndexNs
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：object
责任：PkgMetaIndexNs 是 selfhost/ct-ast/pkg/PkgMeta.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_PkgStoreNs 提供。
不变量：不持有状态；不复制 ct_PkgStoreNs 的字段；只做纯转发或名称锚点。
状态归属：ct_PkgStoreNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：sha_hex_ok; pkgo_read_manifest; pkgo_version_parse; pkgo_version_cmp; pkgo_range_match; pkg_index_lookup; pkgo_split_spec; pkgo_is_git_ref; pkgo_git_url; pkgo_git_name; pkgo_dep_name。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgMetaIndexNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaIndexNs is a non-owner viewer)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_PkgMetaIndexNs -> ct_PkgMetaIndexNs。

## ct_PkgMetaNs

类型：ct_PkgMetaNs
文件：selfhost/ct-ast/pkg/PkgMeta.h.ct
分类：object
责任：PkgMetaNs 是 selfhost/ct-ast/pkg/PkgMeta.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_PkgStoreNs 提供。
不变量：不持有状态；不复制 ct_PkgStoreNs 的字段；只做纯转发或名称锚点。
状态归属：ct_PkgStoreNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer) 注入；不反向拥有上游宿主。
对外接口：pkg_read_meta; pkg_read_identity; pkg_identity_msg; pkg_version_component_ok; pkg_deps_ensure; pkg_deps_free; pkg_url_msg; pkg_url_validate; index_row_parse; index_legacy_msg; index_row_check; pkg_check_requires。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgMetaNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs (g_pkg owner; ct_PkgMetaNs is a non-owner viewer)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_PkgMetaNs -> ct_PkgMetaNs。
