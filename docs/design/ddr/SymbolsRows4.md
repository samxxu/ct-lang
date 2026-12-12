# DDR — Symbols 行批 4

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## MethAnn

类型：MethAnn
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：MethAnn 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char * host, const char * name, char * pann 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：MethAnn 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char * host; const char * name; char * pann; int nparams; int pcap; int variadic。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：MethAnn -> MethAnn。

## MethParam

类型：MethParam
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：MethParam 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char * type, char ann；实例方法 0、static 0。
不变量：2 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：MethParam 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char * type; char ann。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：MethParam -> MethParam。

## MethParamSet

类型：MethParamSet
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：MethParamSet 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct MethParam * rows, int nrows, int cap；实例方法 0、static 0。
不变量：3 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：MethParamSet 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct MethParam * rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：MethParamSet -> MethParamSet。

## MethodSig

类型：MethodSig
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：MethodSig 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char * name, const char * ret, struct MethParamSet * pset 等 10 字段；实例方法 1、static 0。
不变量：10 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：type_at,ann_at,has_params,set_param。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：MethodSig 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char * name; const char * ret; struct MethParamSet * pset; int nparams; int variadic; int is_mut; int is_index; int body; int pnode; int line。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：MethodSig -> MethodSig。

## ParseCtx

类型：ParseCtx
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：ParseCtx 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols * owner, int self_mode, const char * ret_type 等 4 字段；实例方法 1、static 0。
不变量：4 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：map_var_row,declare_global,declare_const,is_const_name,var_cname,var_cname_text,var_ambiguous,find_var,var_type,var_type_text,find_qualified_global。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：ParseCtx 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols * owner; int self_mode; const char * ret_type; const char * trait_default。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ParseCtx -> ParseCtx。

## Registries

类型：Registries
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Registries 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct TmplReg tmpl, struct InstReg inst, struct ImplReg impl 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 Symbols 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Registries 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct TmplReg tmpl; struct InstReg inst; struct ImplReg impl; struct AdtReg adt。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Registries -> Registries。

## Scope

类型：Scope
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Scope 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols *owner, struct VarTable *vtab, int nvar 等 14 字段；实例方法 1、static 0。
不变量：14 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：grow,ensure_var_capacity,ensure_scope_capacity,ensure_closure_capacity,push_scope,pop_scope,var_at,scope_at,closure_new,declare_var。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Scope 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct VarTable *vtab; int nvar; struct ScopeStack *sstack; int nscope; struct Closure *closures; int nclosure; int closurecap; const char *ns; const char *ns_src; int cur_unit; int cur_unit_is_hdr; const char *path; const char *errmsg。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Scope -> Scope。

## ScopeStack

类型：ScopeStack
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：ScopeStack 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：int *rows, int nrows, int cap；实例方法 0、static 0。
不变量：3 个字段在 Scope 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Scope。
生命周期：随 Scope；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Scope 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Scope。
模式：row（符号表数据/会话）。
为什么是它：ScopeStack 是 Scope 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Scope。
结构后果：字段保持：int *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ScopeStack -> ScopeStack。
