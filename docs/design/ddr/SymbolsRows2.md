# DDR — Symbols 行批 2

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## BareTable

类型：BareTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：BareTable 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols *owner, struct BareTypeRow *bares, int ntb 等 4 字段；实例方法 14、static 0。
不变量：4 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：add_bare_type, ensure_bare_capacity, resolve_type, resolve_type_text, ns_decl_name, ns_decl_text, add_alias, add_alias_kind, alias_kind, alias_target_text, alias_full_text, ensure_alias_capacity …。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：BareTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct BareTypeRow *bares; int ntb; int tbcap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：BareTable -> BareTable。

## BareTypeRow

类型：BareTypeRow
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：BareTypeRow 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *full, int ambiguous；实例方法 0、static 0。
不变量：3 个字段在 BareTable 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：BareTable。
生命周期：随 BareTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 BareTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 BareTable。
模式：row（符号表数据/会话）。
为什么是它：BareTypeRow 是 BareTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 BareTable。
结构后果：字段保持：const char *name; const char *full; int ambiguous。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：BareTypeRow -> BareTypeRow。

## CNameRow

类型：CNameRow
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：CNameRow 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char * cname, const char * src, const char * file 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：CNameRow 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char * cname; const char * src; const char * file; int line; int space; int linkage; int unit。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：CNameRow -> CNameRow。

## CNameTable

类型：CNameTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：value
责任：CNameTable 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols * owner, struct CNameRow * cnames, int ncname 等 6 字段；实例方法 10、static 0。
不变量：6 个字段在 CNameTable 生命周期内一致；计数/容量成对；写者唯一。
状态归属：CNameTable。
生命周期：随 CNameTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 CNameTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：reserved_name, unit_name, fail, last_error, cname_src, ensure_cname_capacity, cname_index_put, cname_reindex, cname_claim, cname_reset。
变化点：保持 value；不新增 get/singleton；写者收回 CNameTable。
模式：value（符号表数据/会话）。
为什么是它：CNameTable 是 CNameTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 CNameTable。
结构后果：字段保持：struct Symbols * owner; struct CNameRow * cnames; int ncname; int cnamecap; int * cindex; int cindexcap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：CNameTable -> CNameTable。

## Closure

类型：Closure
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Closure 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char * owner, const char * ret, const char * ptype[16] 等 12 字段；实例方法 0、static 0。
不变量：12 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Closure 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char * owner; const char * ret; const char * ptype[16]; const char * pname[16]; int nparams; int body; int is_block; int ncap; const char * cap_name[16]; const char * cap_type[16]; int line; int col。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Closure -> Closure。

## Field

类型：Field
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Field 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *type, int line 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Field 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *name; const char *type; int line; int col; const char *dims; int is_pub; int is_bitfield。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Field -> Field。

## FieldSet

类型：FieldSet
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：FieldSet 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Field *rows, int nrows, int cap；实例方法 0、static 0。
不变量：3 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FieldSet 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Field *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FieldSet -> FieldSet。

## Fn

类型：Fn
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Fn 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *cname, const char *ret 等 16 字段；实例方法 0、static 0。
不变量：16 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Fn 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *name; const char *cname; const char *ret; struct FnParamSet *pset; int nparams; int is_static; int is_pub; int is_extern; int variadic; int ntparams; const char *tparam; const char *bound; int body; int line; int ret_owned; int attr。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Fn -> Fn。
