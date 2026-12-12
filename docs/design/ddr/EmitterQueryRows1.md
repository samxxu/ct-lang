# DDR — EmitterQuery 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/EmitterQuery.h.ct，17 项。

## EmitterQuery

类型：EmitterQuery
文件：selfhost/ct-ast/emit/EmitterQuery.h.ct
分类：row
责任：EmitterQuery 是 selfhost/ct-ast/emit/EmitterQuery.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitQueryNs 提供。
不变量：不持有状态；不复制 EmitQueryNs 的字段；只做纯转发或名称锚点。
状态归属：EmitQueryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitQueryNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitterQuery 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitQueryNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：EmitterQuery -> EmitterQuery。

## ct_EmitQueryNs

类型：ct_EmitQueryNs
文件：selfhost/ct-ast/emit/EmitterQuery.h.ct
分类：namespace
责任：EmitQueryNs 是 selfhost/ct-ast/emit/EmitterQuery.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 EmitQueryNs 提供。
不变量：不持有状态；不复制 EmitQueryNs 的字段；只做纯转发或名称锚点。
状态归属：EmitQueryNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 EmitQueryNs 注入；不反向拥有上游宿主。
对外接口：needs_handle_guard,writes,exists_anywhere,missing_field_text,param_index,qual_name,is_builtin_Box,impl_score,needs_layout,inst_index,materializable。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitQueryNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitQueryNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_EmitQueryNs -> ct_EmitQueryNs。
