# DDR — Symbols 行批 6

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## TypeAlias

类型：TypeAlias
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：TypeAlias 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *target, const char *path 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338)。
模式：row（符号表数据/会话）。
为什么是它：TypeAlias 是 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338)。
结构后果：字段保持：const char *name; const char *target; const char *path; int line; int is_pub; int owner; int forward; int resolving。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：TypeAlias -> TypeAlias。

## TypeRow

类型：TypeRow
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：TypeRow 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, int kind, const char *target；实例方法 0、static 0。
不变量：3 个字段在 TypeTable 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TypeTable。
生命周期：随 TypeTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 TypeTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 TypeTable。
模式：row（符号表数据/会话）。
为什么是它：TypeRow 是 TypeTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 TypeTable。
结构后果：字段保持：const char *name; int kind; const char *target。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：TypeRow -> TypeRow。

## TypeTable

类型：TypeTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：session
责任：TypeTable 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols *owner, struct TypeRow *types, int ntype 等 6 字段；实例方法 1、static 0。
不变量：6 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：find_type,tindex_build,tindex_put,tindex_drop,add_type,set_type_target,type_target_of,type_target_text,ensure_type_capacity,ensure_ginst_capacity。
变化点：保持 session；不新增 get/singleton；写者收回 Symbols。
模式：session（符号表数据/会话）。
为什么是它：TypeTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct TypeRow *types; int ntype; int *tindex; int tindexcap; int typecap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：TypeTable -> TypeTable。

## Var

类型：Var
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Var 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *type, int is_array 等 31 字段；实例方法 0、static 0。
不变量：31 个字段在 Scope 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Scope。
生命周期：随 Scope；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Scope 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Scope。
模式：row（符号表数据/会话）。
为什么是它：Var 是 Scope 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Scope。
结构后果：字段保持：const char *name; const char *type; int is_array; const char *dims; int st; int owned; int own_line; int autodrop; int path_warned; int borrowed; int ref_param; int out_param; int initialized; int cview; int is_param; int is_fnparam; const char *cname; const char *ns; int is_global; int is_static; int imported; int ambiguous; int is_const; int is_closure; int closure_id; int is_slice; const char *slice_elem; int slice_const; int slice_escape; int str_escape; int str_immortal。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Var -> Var。

## VarTable

类型：VarTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：VarTable 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Var *rows, int nrows, int cap；实例方法 0、static 0。
不变量：3 个字段在 Scope 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Scope。
生命周期：随 Scope；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Scope 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Scope。
模式：row（符号表数据/会话）。
为什么是它：VarTable 是 Scope 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Scope。
结构后果：字段保持：struct Var *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：VarTable -> VarTable。

## ct_SymRows

类型：ct_SymRows
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：object
责任：SymRows 是 selfhost/ct-ast/symbols/Symbols.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 SymRows 提供。
不变量：不持有状态；不复制 SymRows 的字段；只做纯转发或名称锚点。
状态归属：SymRows。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 SymRows 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：type_index_hash;rows_ensure;free_char_rows;free_pset;free_fieldset;impl_tparam。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：SymRows 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 SymRows。
结构后果：保持 none。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ct_SymRows -> ct_SymRows。
