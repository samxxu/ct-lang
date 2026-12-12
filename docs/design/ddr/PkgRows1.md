# DDR — Pkg 行批 1

> S0.5-02 W1；selfhost/ct-ast/pkg/Pkg.h.ct，17 项。

## ct_PkgCommandNs

类型：ct_PkgCommandNs
文件：selfhost/ct-ast/pkg/Pkg.h.ct
分类：namespace
责任：ct_PkgCommandNs 是 selfhost/ct-ast/pkg/Pkg.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_PkgStoreNs 注入；不反向拥有上游宿主。
对外接口：pkg_index_verify; pir_parse_args; pir_load_rows; pir_print_errors; pir_sort_rows; pir_format_rows; pir_check_index; pir_write_index; pkg_index_refresh; ct_pkg_lock_roots。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PkgCommandNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PkgStoreNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_PkgCommandNs -> ct_PkgCommandNs。
