# DDR — LowerBoundary 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/LowerBoundary.h.ct，17 项。

## LowerBoundary

类型：LowerBoundary
文件：selfhost/ct-ast/build/LowerBoundary.h.ct
分类：row
责任：LowerBoundary 是 selfhost/ct-ast/build/LowerBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LowerBoundaryNs 提供。
不变量：不持有状态；不复制 LowerBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：LowerBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LowerBoundaryNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerBoundary 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerBoundaryNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerBoundary -> LowerBoundary。

## ct_LowerBoundaryNs

类型：ct_LowerBoundaryNs
文件：selfhost/ct-ast/build/LowerBoundary.h.ct
分类：namespace
责任：LowerBoundaryNs 是 selfhost/ct-ast/build/LowerBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LowerBoundaryNs 提供。
不变量：不持有状态；不复制 LowerBoundaryNs 的字段；只做纯转发或名称锚点。
状态归属：LowerBoundaryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LowerBoundaryNs 注入；不反向拥有上游宿主。
对外接口：lower_boundary_on; lower_boundary_emit_on; lower_boundary_set_switch; lower_boundary_default_build; lower_boundary_disable_bodies; lower_boundary_build_unit; lower_boundary_report_printed; lower_boundary_tir_shadow_on; lower_boundary_tir_shadow_unit; lower_boundary_verifier_errors; lower_boundary_tgraph_builtin_live。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerBoundaryNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerBoundaryNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LowerBoundaryNs -> ct_LowerBoundaryNs。

## ct_LowerBoundaryPlanNs

类型：ct_LowerBoundaryPlanNs
文件：selfhost/ct-ast/build/LowerBoundary.h.ct
分类：namespace
责任：LowerBoundaryPlanNs 是 selfhost/ct-ast/build/LowerBoundary.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LowerBoundaryPlanNs 提供。
不变量：不持有状态；不复制 LowerBoundaryPlanNs 的字段；只做纯转发或名称锚点。
状态归属：LowerBoundaryPlanNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LowerBoundaryPlanNs 注入；不反向拥有上游宿主。
对外接口：lower_boundary_plan_reset; lower_boundary_plan_set_live; lower_boundary_plan_set_builtin_headers; lower_boundary_plan_set_abi。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerBoundaryPlanNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerBoundaryPlanNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LowerBoundaryPlanNs -> ct_LowerBoundaryPlanNs。
