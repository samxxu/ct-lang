# DDR — BuildChecks 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/BuildChecks.h.ct，17 项。

## BuildChecks

类型：BuildChecks
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：row
责任：BuildChecks 是 selfhost/ct-ast/semantics/BuildChecks.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildChecksNs 提供。
不变量：不持有状态；不复制 BuildChecksNs 的字段；只做纯转发或名称锚点。
状态归属：BuildChecksNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildChecksNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildChecks 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildChecks -> BuildChecks。

## ct_BuildChecksAbiNs

类型：ct_BuildChecksAbiNs
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：namespace
责任：BuildChecksAbiNs 是 selfhost/ct-ast/semantics/BuildChecks.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildChecksAbiNs 提供。
不变量：不持有状态；不复制 BuildChecksAbiNs 的字段；只做纯转发或名称锚点。
状态归属：BuildChecksAbiNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildChecksAbiNs 注入；不反向拥有上游宿主。
对外接口：bc_forward_struct_row;bc_forward_ptr_tag;build_checks_tag_forward_ptrs;build_checks_inst_count;build_checks_layout_owner;bca_needs_prefix;bca_sym;bca_name_boundary;bca_type_reason;bca_method_count;bca_one_method;bca_scan_abi。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildChecksAbiNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksAbiNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BuildChecksAbiNs -> ct_BuildChecksAbiNs。

## ct_BuildChecksNs

类型：ct_BuildChecksNs
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：namespace
责任：BuildChecksNs 是 selfhost/ct-ast/semantics/BuildChecks.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 BuildChecksNs 提供。
不变量：不持有状态；不复制 BuildChecksNs 的字段；只做纯转发或名称锚点。
状态归属：BuildChecksNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 BuildChecksNs 注入；不反向拥有上游宿主。
对外接口：bc_cycle_file;bc_cycle_is_builtin_Box;bc_cycle_Box_target;bc_cycle_emit;build_checks_layout_owner_set;build_checks_struct_header_form;build_checks_inst_header_form;build_checks_check_drop_visibility;bc_is_builtin_unit;build_checks_lib_scan;build_checks_cycle_check;build_checks_arena_reset。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：BuildChecksNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_BuildChecksNs -> ct_BuildChecksNs。
