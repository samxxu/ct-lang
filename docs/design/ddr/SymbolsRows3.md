# DDR — Symbols 行批 3

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## FnParam

类型：FnParam
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：FnParam 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *type, const char *dim, char ann。
不变量：3 个字段由 Symbols 方法写；外部只读。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnParam 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *type; const char *dim; char ann。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnParam -> FnParam。

## FnParamSet

类型：FnParamSet
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：FnParamSet 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct FnParam *rows, int nrows, int cap。
不变量：3 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnParamSet 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct FnParam *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnParamSet -> FnParamSet。

## FnRegistry

类型：FnRegistry
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：FnRegistry 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct FnTable *ftab, int nfunc 等 8 字段。
不变量：8 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：map_param_row,find_func,resolve_func,ensure_fn_capacity,fn_at,fn_ptype,fn_pdim,fn_pann,fn_set_param,fn_copy_row,ensure_fn_param_capacity。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnRegistry 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct FnTable *ftab; int nfunc; int atomic_used; int nfunc_base; struct GenericInst *ginsts; int nginsts; int ginstcap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnRegistry -> FnRegistry。

## FnTable

类型：FnTable
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：FnTable 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Fn *rows, int nrows, int cap。
不变量：3 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：FnTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Fn *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：FnTable -> FnTable。

## GenericInst

类型：GenericInst
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：GenericInst 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：int func, int row, const char *targ 等 8 字段。
不变量：8 个字段由 Symbols 方法写；外部只读。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：GenericInst 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：int func; int row; const char *targ; const char *cname; int owner; int line; int col; int checked。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：GenericInst -> GenericInst。

## ImplReg

类型：ImplReg
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：other
责任：ImplReg 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct StructImpl *rows, int nrows 等 4 字段。
不变量：4 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：grow, ct_impls, ct_impl_find, ct_impl_add, ct_impl_matches, ct_method_bind, impl_match。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：ImplReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct StructImpl *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ImplReg -> ImplReg。

## ImportAliasTable

类型：ImportAliasTable
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：other
责任：ImportAliasTable 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct AliasRow *aliases, int nalias 等 4 字段。
不变量：4 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：add_meth_ann, meth_variadic, find_meth_ann, ensure_meth_ann_capacity, ensure_meth_ann_param_capacity, method_trait, method_trait_text, method_trait_amb, method_trait_amb_text。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：ImportAliasTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct AliasRow *aliases; int nalias; int aliascap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：ImportAliasTable -> ImportAliasTable。

## InstReg

类型：InstReg
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：other
责任：InstReg 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct StructInst *rows, int nrows 等 4 字段。
不变量：4 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：grow, ct_insts, ct_inst_find, ct_inst_add, ct_inst_resolve。
变化点：保持 other；不新增 get/singleton；写者收回 Symbols。
模式：other（符号表数据/会话）。
为什么是它：InstReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct StructInst *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：InstReg -> InstReg。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`InstReg` 的 `g_inst_reg_template` / `ImplReg` 的 `g_impl_reg_template` → `Symbols::new()` 内 function-local `static`

`symbols/Symbols.type.ct` 的 `static struct InstReg g_inst_reg_template;` 与 `static struct ImplReg
g_impl_reg_template;` 已删除，改为 `Symbols::new()` 内 `static struct InstReg inst_reg_template_session;` 与
`static struct ImplReg impl_reg_template_session;`，`p->registries.inst = inst_reg_template_session;` 与
`p->registries.impl = impl_reg_template_session;` 保持。`InstOps`(5) / `ImplOps`(7) 实例方法集与 4 字段布局
unchanged。`--class b` 65 → 61（本片 4 条捆绑），`--register` diff=0；`symbolstemplates_state_check.py` 覆 2 迁移点。
