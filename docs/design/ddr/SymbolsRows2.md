# DDR — Symbols 行批 2

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## BareTable

类型：BareTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：BareTable。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：符号表元素：BareTypeRow。
不变量：id/计数/容量一致；跨行引用必须是同一 BareTable 下有效 id；行只由 BareTable 分配。
状态归属：BareTable。
生命周期：随 BareTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 BareTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 BareTable 的方法。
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
责任：符号表元素：CNameRow。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：C 名登记表；持有 CNameRow 池。
不变量：id/计数/容量一致；跨行引用必须是同一 CNameTable 下有效 id；行只由 CNameTable 分配。
状态归属：CNameTable。
生命周期：随 CNameTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 CNameTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 CNameTable 的方法。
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
责任：符号表元素：Closure。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：符号表元素：Field。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：符号表元素：FieldSet。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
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
责任：符号表元素：Fn。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols 下有效 id；行只由 Symbols 分配。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Fn 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *name; const char *cname; const char *ret; struct FnParamSet *pset; int nparams; int is_static; int is_pub; int is_extern; int variadic; int ntparams; const char *tparam; const char *bound; int body; int line;。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Fn -> Fn。
