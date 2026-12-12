# DDR — LowerEntry 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LowerEntry.h.ct，17 项。

## LowerEntry

类型：LowerEntry
文件：selfhost/ct-ast/lir/LowerEntry.h.ct
分类：row
责任：LowerEntry 是 selfhost/ct-ast/lir/LowerEntry.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwEntryNs1 提供。
不变量：不持有状态；不复制 LwEntryNs1 的字段；只做纯转发或名称锚点。
状态归属：LwEntryNs1。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwEntryNs1 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerEntry 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwEntryNs1。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerEntry -> LowerEntry。

## ct_LwEntryNs1

类型：ct_LwEntryNs1
文件：selfhost/ct-ast/lir/LowerEntry.h.ct
分类：namespace
责任：LwEntryNs1 是 selfhost/ct-ast/lir/LowerEntry.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwEntryNs1 提供。
不变量：不持有状态；不复制 LwEntryNs1 的字段；只做纯转发或名称锚点。
状态归属：LwEntryNs1。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwEntryNs1 注入；不反向拥有上游宿主。
对外接口：ct_lower_entry_build_unit; ct_lower_entry_default_build; ct_lower_entry_disable_bodies; ct_lower_entry_emit_on; ct_lower_entry_on; ct_lower_entry_plan_reset; ct_lower_entry_plan_set_abi; ct_lower_entry_plan_set_builtin_headers; ct_lower_entry_plan_set_live; ct_lower_entry_report_printed; ct_lower_entry_set_switch; ct_lower_entry_tgraph_builtin_live。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LwEntryNs1 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwEntryNs1。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwEntryNs1 -> ct_LwEntryNs1。

## ct_LwEntryNs2

类型：ct_LwEntryNs2
文件：selfhost/ct-ast/lir/LowerEntry.h.ct
分类：namespace
责任：LwEntryNs2 是 selfhost/ct-ast/lir/LowerEntry.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwEntryNs2 提供。
不变量：不持有状态；不复制 LwEntryNs2 的字段；只做纯转发或名称锚点。
状态归属：LwEntryNs2。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwEntryNs2 注入；不反向拥有上游宿主。
对外接口：ct_lower_entry_tir_shadow_on; ct_lower_entry_tir_shadow_unit; ct_lower_entry_verifier_errors。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LwEntryNs2 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwEntryNs2。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwEntryNs2 -> ct_LwEntryNs2。
