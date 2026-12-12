# DDR — LowerTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LowerTypes.h.ct，17 项。

## LowerTypes

类型：LowerTypes
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LowerTypes 是 selfhost/ct-ast/lir/LowerTypes.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LowerSession 提供。
不变量：不持有状态；不复制 LowerSession 的字段；只做纯转发或名称锚点。
状态归属：LowerSession。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerTypes 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerTypes -> LowerTypes。

## ct_LwTypesNs1

类型：ct_LwTypesNs1
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：object
责任：LwTypesNs1 是 selfhost/ct-ast/lir/LowerTypes.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LowerSession 提供。
不变量：不持有状态；不复制 LowerSession 的字段；只做纯转发或名称锚点。
状态归属：LowerSession。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader) 注入；不反向拥有上游宿主。
对外接口：lw_container_prefix; lw_internal_name; lw_is_name_kind; lw_low_text; lw_own_type_index; lw_is_string_value; lw_raw_adt_place_p; lw_spelling_by_value; lw_spelling_container; lw_spelling_tag; lw_spelling_view; lw_text_long。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LwTypesNs1 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession (g_lw_own_types; ct_LwTypesNs1 is a non-owner reader)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwTypesNs1 -> ct_LwTypesNs1。

## ct_LwTypesNs2

类型：ct_LwTypesNs2
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：object
责任：LwTypesNs2 是 selfhost/ct-ast/lir/LowerTypes.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwTypesNs2 提供。
不变量：不持有状态；不复制 LwTypesNs2 的字段；只做纯转发或名称锚点。
状态归属：LwTypesNs2。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwTypesNs2 注入；不反向拥有上游宿主。
对外接口：lw_text_place; lw_raw_has_place_item; lw_tir_is_place; lw_value_autodrop_local。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LwTypesNs2 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwTypesNs2。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwTypesNs2 -> ct_LwTypesNs2。

## ct_lw_container_prefix

类型：ct_lw_container_prefix
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LwContainerPrefix 位于 selfhost/ct-ast/lir/LowerTypes.h.ct；字段：const char *prefix；实例方法 0、static 0。
不变量：1 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话/行按入口或池管理。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（单元数据）。
为什么是它：LwContainerPrefix 的职责单一，放在 LowerSession 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char *prefix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_lw_container_prefix -> ct_lw_container_prefix。

## ct_lw_own_type

类型：ct_lw_own_type
文件：selfhost/ct-ast/lir/LowerTypes.h.ct
分类：row
责任：LwOwnType 位于 selfhost/ct-ast/lir/LowerTypes.h.ct；字段：const char *type, const char *prefix；实例方法 0、static 0。
不变量：2 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话/行按入口或池管理。
依赖及注入：由 LowerSession 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（单元数据）。
为什么是它：LwOwnType 的职责单一，放在 LowerSession 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char *type; const char *prefix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_lw_own_type -> ct_lw_own_type。
