# DDR — CheckBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/CheckBoundary.h.ct，17 项。

## CheckBoundary

类型：CheckBoundary
文件：selfhost/ct-ast/build/CheckBoundary.h.ct
分类：row
责任：CheckBoundary 是 selfhost/ct-ast/build/CheckBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 CheckBoundaryNs 提供。
不变量：不持有状态；不复制 CheckBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：CheckBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 CheckBoundaryNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CheckBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CheckBoundaryNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckBoundary -> CheckBoundary。

## ct_CheckBoundaryNs

类型：ct_CheckBoundaryNs
文件：selfhost/ct-ast/build/CheckBoundary.h.ct
分类：namespace
责任：CheckBoundaryNs 是 selfhost/ct-ast/build/CheckBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 CheckBoundaryNs 提供。
不变量：不持有状态；不复制 CheckBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：CheckBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 CheckBoundaryNs 注入；不反向拥有上游宿主。
对外接口：check_boundary_bind;check_boundary_reset;check_boundary_set_path;check_boundary_in_builtin_layer;check_boundary_set_in_builtin_layer;check_boundary_iface_type_text;check_boundary_type_has_array_init;check_boundary_type_key_text。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CheckBoundaryNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 CheckBoundaryNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CheckBoundaryNs -> ct_CheckBoundaryNs。
