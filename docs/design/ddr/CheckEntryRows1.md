# DDR — CheckEntry 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/CheckEntry.h.ct，17 项。

## CheckEntry

类型：CheckEntry
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：row
责任：CheckEntry 是 selfhost/ct-ast/semantics/CheckEntry.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_CheckOpts 提供。
不变量：不持有状态；不复制 ct_CheckOpts 的字段；只做纯转发或名称锚点。
状态归属：ct_CheckOpts。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：CheckEntry 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckEntry -> CheckEntry。

## ct_CheckEntryNs

类型：ct_CheckEntryNs
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：session
责任：CheckOpts 位于 selfhost/ct-ast/semantics/CheckEntry.h.ct；字段：struct Program *program, int check_mode, int types_level 等 5 字段；实例方法 7、static 0。
不变量：5 个字段在 ct_CheckOpts 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：ct_check_entry_bind, ct_check_entry_set_path, ct_check_entry_in_builtin_layer, ct_check_entry_set_in_builtin_layer, ct_check_entry_iface_type_text, ct_check_entry_type_has_array_init, ct_check_entry_type_key_text。
变化点：保持 session；写者收回 ct_CheckOpts；view 只读。
模式：session（单元数据）。
为什么是它：CheckOpts 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：struct Program *program; int check_mode; int types_level; struct TypeCheck *ty; struct Memory *mem。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CheckOpts -> ct_CheckEntryNs。

## ct_CheckOpts

类型：ct_CheckOpts
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：session
责任：CheckOpts 位于 selfhost/ct-ast/semantics/CheckEntry.h.ct；字段：struct Program *program, int check_mode, int types_level 等 5 字段；实例方法 8、static 0。
不变量：5 个字段在 ct_CheckOpts 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：reset, ct_check_entry_bind, ct_check_entry_set_path, ct_check_entry_in_builtin_layer, ct_check_entry_set_in_builtin_layer, ct_check_entry_iface_type_text, ct_check_entry_type_has_array_init, ct_check_entry_type_key_text。
变化点：保持 session；写者收回 ct_CheckOpts；view 只读。
模式：session（单元数据）。
为什么是它：CheckOpts 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：struct Program *program; int check_mode; int types_level; struct TypeCheck *ty; struct Memory *mem。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CheckOpts -> ct_CheckOpts。

## ct_CheckPoint

类型：ct_CheckPoint
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：row
责任：CheckPoint 位于 selfhost/ct-ast/semantics/CheckEntry.h.ct；字段：int units, int check_mode, int types_level 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 ct_CheckOpts 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_CheckOpts；view 只读。
模式：row（单元数据）。
为什么是它：CheckPoint 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：int units; int check_mode; int types_level; int in_builtin_layer; int errors; int warnings; const char *path。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_CheckPoint -> ct_CheckPoint。
