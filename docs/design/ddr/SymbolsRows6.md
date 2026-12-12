# DDR — Symbols 行批 6

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## TypeAlias

类型：TypeAlias
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：TypeAlias。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 下有效 id；行只由 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 分配。
状态归属：Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338)。
生命周期：随 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols (AliasTable.taliases/gtaliases at Symbols.h.ct:1333-1338) 的方法。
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
责任：符号表元素：TypeRow。
不变量：id/计数/容量一致；跨行引用必须是同一 TypeTable 下有效 id；行只由 TypeTable 分配。
状态归属：TypeTable。
生命周期：随 TypeTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 TypeTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 TypeTable 的方法。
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
责任：类型表会话；持有 TypeRow 池。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：符号表元素：Var。
不变量：id/计数/容量一致；跨行引用必须是同一 Scope 下有效 id；行只由 Scope 分配。
状态归属：Scope。
生命周期：随 Scope；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Scope 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Scope 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Scope。
模式：row（符号表数据/会话）。
为什么是它：Var 是 Scope 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Scope。
结构后果：字段保持：const char *name; const char *type; int is_array; const char *dims; int st; int owned; int own_line; int autodrop; int path_warned; int borrowed; int ref_param; int out_param; int initialized; int cview; int is_param; in。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Var -> Var。

## VarTable

类型：VarTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：VarTable。
不变量：id/计数/容量一致；跨行引用必须是同一 Scope 下有效 id；行只由 Scope 分配。
状态归属：Scope。
生命周期：随 Scope；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Scope 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Scope 的方法。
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
责任：符号行辅助宿主；无自有字段。
不变量：id/计数/容量一致；跨行引用必须是同一 SymRows 下有效 id；行只由 SymRows 分配。
状态归属：SymRows。
生命周期：随 SymRows；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 SymRows 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 SymRows 的方法。
变化点：保持 object；不新增 get/singleton；写者收回 SymRows。
模式：object（符号表数据/会话）。
为什么是它：SymRows 是 SymRows 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 SymRows。
结构后果：字段保持：none。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：SymRows -> ct_SymRows。
