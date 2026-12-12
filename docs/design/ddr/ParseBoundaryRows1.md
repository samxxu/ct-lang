# DDR — ParseBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/ParseBoundary.h.ct，17 项。

## ParseBoundary

类型：ParseBoundary
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：row
责任：ParseBoundary 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：仅占位字段，不承载状态；不复制上游宿主。
状态归属：无自有状态（占位）；上下文由 BndCfg 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndCfg 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ParseBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndCfg。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ParseBoundary -> ParseBoundary。

## ct_BndCfg

类型：ct_BndCfg
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：namespace
责任：BndCfg 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BndCfg 提供。
不变量：不持有状态；不复制 BndCfg 的字段；只做纯转发或名称锚点。
状态归属：BndCfg。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndCfg 注入；不反向拥有上游宿主。
对外接口：init;report;fail_driver;fail_at_col;clear_error;set_json;set_source;source;source_len;set_path;reset_run;set_types_mode。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BndCfg 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndCfg。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BndCfg -> ct_BndCfg。

## ct_BndImports

类型：ct_BndImports
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：namespace
责任：BndImports 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BndImports 提供。
不变量：不持有状态；不复制 BndImports 的字段；只做纯转发或名称锚点。
状态归属：BndImports。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndImports 注入；不反向拥有上游宿主。
对外接口：imports_base;scan_imports;import_count;import_rel;import_line;imports_restore;imports_drop。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BndImports 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndImports。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BndImports -> ct_BndImports。

## ct_BndScan

类型：ct_BndScan
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：namespace
责任：BndScan 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BndScan 提供。
不变量：不持有状态；不复制 BndScan 的字段；只做纯转发或名称锚点。
状态归属：BndScan。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndScan 注入；不反向拥有上游宿主。
对外接口：atomic_used;set_builtin_tmpl_hi;builtin_tmpl_hi;mark_func_base。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BndScan 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndScan。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BndScan -> ct_BndScan。

## ct_BndTables

类型：ct_BndTables
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：namespace
责任：BndTables 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BndTables 提供。
不变量：不持有状态；不复制 BndTables 的字段；只做纯转发或名称锚点。
状态归属：BndTables。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndTables 注入；不反向拥有上游宿主。
对外接口：map_count;map_at;call_count;call_at;io_count;io_name;io_unit;io_known;io_line。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BndTables 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndTables。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BndTables -> ct_BndTables。

## ct_BndUnit

类型：ct_BndUnit
文件：selfhost/ct-ast/semantics/ParseBoundary.h.ct
分类：namespace
责任：BndUnit 是 selfhost/ct-ast/semantics/ParseBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BndUnit 提供。
不变量：不持有状态；不复制 BndUnit 的字段；只做纯转发或名称锚点。
状态归属：BndUnit。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BndUnit 注入；不反向拥有上游宿主。
对外接口：set_unit_mode;begin_unit;dep_exports;forward_aliases;parse_unit;finish_unit;mem2_finish;elem_foreign。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BndUnit 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BndUnit。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BndUnit -> ct_BndUnit。
