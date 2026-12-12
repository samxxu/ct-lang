# DDR — Init 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/Init.h.ct，17 项。

## Init

类型：Init
文件：selfhost/ct-ast/emit/Init.h.ct
分类：namespace
责任：Init 位于 selfhost/ct-ast/emit/Init.h.ct；字段：struct Symbols *sym, void **out；实例方法 13、static 1。
不变量：2 个字段在 Init 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Init。
生命周期：随 Init；会话/行按入口或池管理。
依赖及注入：由 Init 注入；不反向拥有上游宿主。
对外接口：strip_quals, type_has_vptr, type_needs_init, emit_vptr_items, emit_vptr_stmts, emit_field_vptrs, emit_array_field_vptrs, type_needs_nested_init, emit_elem_vptrs, bind, indent, type_key …。
变化点：保持 namespace；写者收回 Init；view 只读。
模式：namespace（单元数据）。
为什么是它：Init 的职责单一，放在 Init 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Init。
结构后果：字段保持：struct Symbols *sym; void **out。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Init -> Init。

## ct_InitNs

类型：ct_InitNs
文件：selfhost/ct-ast/emit/Init.h.ct
分类：object
责任：Init 是 selfhost/ct-ast/emit/Init.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Init 提供。
不变量：不持有状态；不复制 Init 的字段；只做纯转发或名称锚点。
状态归属：Init。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Init 注入；不反向拥有上游宿主。
对外接口：bind;indent;type_key;unqualify。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Init 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Init。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_InitNs -> ct_InitNs。
