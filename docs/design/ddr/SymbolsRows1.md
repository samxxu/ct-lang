# DDR — Symbols 行批 1

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## Adt

类型：Adt
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：Adt 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *full, int nvariants 等 15 字段。
不变量：15 个字段由 AdtReg 方法写；外部只读，计数与容量成对。
状态归属：AdtReg。
生命周期：随 AdtReg；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtReg 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 AdtReg。
模式：row（符号表数据/会话）。
为什么是它：Adt 是 AdtReg 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtReg。
结构后果：字段保持：const char *name; const char *full; int nvariants; int vcap; struct AdtVariant *variants; int is_pub; int owner; char path[1024]; int line; int is_template; int ntparams; const char **tparams; int tcap; int tmpl; int emitted。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Adt -> Adt。

## AdtField

类型：AdtField
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AdtField 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *type。
不变量：2 个字段由 AdtVariant 方法写；外部只读。
状态归属：AdtVariant。
生命周期：随 AdtVariant；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtVariant 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 AdtVariant。
模式：row（符号表数据/会话）。
为什么是它：AdtField 是 AdtVariant 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtVariant。
结构后果：字段保持：const char *name; const char *type。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AdtField -> AdtField。

## AdtReg

类型：AdtReg
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AdtReg 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct Adt *rows, int nrows 等 4 字段。
不变量：4 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：ct_adts, ct_adt_find, ct_adt_add, ct_adt_add_variant, ct_adt_add_field, ct_adt_variant, ct_adt_has_variant, ct_adt_set_template, ct_adt_add_tparam, ct_adt_inst_add, ensure, ensure_variants …。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：AdtReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct Adt *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AdtReg -> AdtReg。

## AdtTable

类型：AdtTable
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AdtTable 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct Trait *traits, int ntraits 等 14 字段。
不变量：14 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：find_struct, sindex_build, sindex_put, sindex_drop, add_struct, struct_at, struct_field_at, ensure_struct_capacity, ensure_struct_field_capacity, add_struct_inst, struct_mixed_vis, adt_from_type。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：AdtTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct Trait *traits; int ntraits; int traitscap; struct StructTable *stab; int nstructs; int nstruct_inst; int *sindex; int sindexcap; struct MethAnn *meth; int methcap; int nmeth; int builtin_tmpl_hi; struct Registries *regs。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AdtTable -> AdtTable。

## AdtVariant

类型：AdtVariant
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AdtVariant 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *cname, int nfields 等 7 字段。
不变量：7 个字段由 Adt 方法写；外部只读，计数与容量成对。
状态归属：Adt。
生命周期：随 Adt；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Adt 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Adt。
模式：row（符号表数据/会话）。
为什么是它：AdtVariant 是 Adt 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Adt。
结构后果：字段保持：const char *name; const char *cname; int nfields; int fcap; struct AdtField *fields; int line; int col。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AdtVariant -> AdtVariant。

## AliasExport

类型：AliasExport
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：session
责任：AliasExport 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct AliasTable *table。
不变量：2 个字段由 Symbols 方法写；外部只读。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：find_type_alias, begin_type_alias, finish_type_alias, abort_type_alias, add_forward_type_alias, add_visible_type_alias, find_global_type_alias, expand_type_alias_text, expand_type_text_text, resolve_exported_type_aliases。
变化点：保持 session；不新增 get/singleton；写者收回 Symbols。
模式：session（符号表数据/会话）。
为什么是它：AliasExport 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct AliasTable *table。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AliasExport -> AliasExport。

## AliasRow

类型：AliasRow
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AliasRow 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *full, const char *target 等 4 字段。
不变量：4 个字段由 ImportAliasTable 方法写；外部只读。
状态归属：ImportAliasTable。
生命周期：随 ImportAliasTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 ImportAliasTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 ImportAliasTable。
模式：row（符号表数据/会话）。
为什么是它：AliasRow 是 ImportAliasTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 ImportAliasTable。
结构后果：字段保持：const char *name; const char *full; const char *target; int kind。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AliasRow -> AliasRow。

## AliasTable

类型：AliasTable
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：AliasTable 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct TypeAlias *taliases, int ntalias 等 10 字段。
不变量：10 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：find_trait, add_trait, ensure_trait_table_capacity, ensure_trait_capacity, ensure_meth_param_capacity, ensure_tmpl_field_capacity, trait_inst, impl_use_concrete。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：AliasTable 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct TypeAlias *taliases; int ntalias; int taliascap; const char *tachain[32]; int ntachain; struct TypeAlias *gtaliases; int ngtalias; int gtaliascap; int alias_decl。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：AliasTable -> AliasTable。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`AdtReg` 的 `g_adt_reg_template` → `Symbols::new()` 内 function-local `static`

`symbols/Symbols.type.ct` 的 `static struct AdtReg g_adt_reg_template;` 已删除，改为 `Symbols::new()` 内
`static struct AdtReg adt_reg_template_session;`，`p->registries.adt = adt_reg_template_session;` 保持。
`AdtOps`(13) 实例方法集与 4 字段布局 unchanged。`--class b` 65 → 61（本片 4 条捆绑），`--register` diff=0；
`symbolstemplates_state_check.py` 覆迁移点。
