# DDR — ModuleBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/ModuleBoundary.h.ct，17 项。

## ModuleBoundary

类型：ModuleBoundary
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：row
责任：ModuleBoundary 是 selfhost/ct-ast/build/ModuleBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ModuleBoundaryNs 提供。
不变量：不持有状态；不复制 ModuleBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：ModuleBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ModuleBoundaryNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ModuleBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleBoundaryNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ModuleBoundary -> ModuleBoundary。

## ct_CstdScanNs

类型：ct_CstdScanNs
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：namespace
责任：CstdScanNs 是 selfhost/ct-ast/build/ModuleBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 CstdScanNs 提供。
不变量：不持有状态；不复制 CstdScanNs 的字段；只做纯转发或名称锚点。
状态归属：CstdScanNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 CstdScanNs 注入；不反向拥有上游宿主。
对外接口：io_header_for,ct_cstd_scan_file,ct_cstd_construct_name。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CstdScanNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CstdScanNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CstdScanNs -> ct_CstdScanNs。

## ct_ModuleBoundaryNs

类型：ct_ModuleBoundaryNs
文件：selfhost/ct-ast/build/ModuleBoundary.h.ct
分类：namespace
责任：ModuleBoundaryNs 是 selfhost/ct-ast/build/ModuleBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ModuleBoundaryNs 提供。
不变量：不持有状态；不复制 ModuleBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：ModuleBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ModuleBoundaryNs 注入；不反向拥有上游宿主。
对外接口：c_manifest_boundary; ct_append_flags; ct_cmd_raw; ct_cmd_token; ct_cmd_flags; ct_ensure_dir; ct_norm_path; ct_pkg_key; ct_rel_cands; ct_root_find; has_word; word_is。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ModuleBoundaryNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ModuleBoundaryNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ModuleBoundaryNs -> ct_ModuleBoundaryNs。
