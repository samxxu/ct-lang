# DDR — Symbols 行批 5

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## StructDef

类型：StructDef
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：StructDef 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *use[64], int nuse 等 21 字段；实例方法 1、static 0。
不变量：21 个字段在 AdtTable 生命周期内一致；计数/容量成对；写者唯一。
状态归属：AdtTable。
生命周期：随 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：field_at。
变化点：保持 row；不新增 get/singleton；写者收回 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)。
模式：row（符号表数据/会话）。
为什么是它：StructDef 是 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)。
结构后果：字段保持：const char *name; const char *use[64]; int nuse; struct FieldSet *fset; int nfields; int defined; int line; int col; int allow_cycle; int uses_drop; int uses_handback; int has_handback_impl; int has_drop_impl; int ntparams; char **tparam; int tcap; int is_template; int is_inst; int is_pub; int declared_here; int owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructDef -> StructDef。

## StructImpl

类型：StructImpl
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：StructImpl 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *tmpl, int tmpl_row, int ntparams 等 12 字段；实例方法 0、static 0。
不变量：12 个字段在 ImplReg 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ImplReg。
生命周期：随 ImplReg (row array ImplReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 ImplReg (row array ImplReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 ImplReg (row array ImplReg.rows)。
模式：row（符号表数据/会话）。
为什么是它：StructImpl 是 ImplReg (row array ImplReg.rows) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 ImplReg (row array ImplReg.rows)。
结构后果：字段保持：const char *tmpl; int tmpl_row; int ntparams; char **tparam; int tcap; int nargs; char **pat; int pcap; const char *use; int node; int owner; int line。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructImpl -> StructImpl。

## StructInst

类型：StructInst
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：StructInst 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *tmpl, int tmpl_row 等 14 字段；实例方法 0、static 0。
不变量：14 个字段在 InstReg 生命周期内一致；计数/容量成对；写者唯一。
状态归属：InstReg。
生命周期：随 InstReg (row array InstReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 InstReg (row array InstReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 InstReg (row array InstReg.rows)。
模式：row（符号表数据/会话）。
为什么是它：StructInst 是 InstReg (row array InstReg.rows) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 InstReg (row array InstReg.rows)。
结构后果：字段保持：const char *name; const char *tmpl; int tmpl_row; char **carg; char **ctype; int acap; int ccap; int nargs; int owner; int line; int col; int carried; int emitted; int layout_owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructInst -> StructInst。

## StructTable

类型：StructTable
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：StructTable 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct StructDef *rows, int nrows, int cap；实例方法 0、static 0。
不变量：3 个字段在 AdtTable 生命周期内一致；计数/容量成对；写者唯一。
状态归属：AdtTable。
生命周期：随 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011)。
模式：row（符号表数据/会话）。
为什么是它：StructTable 是 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011)。
结构后果：字段保持：struct StructDef *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructTable -> StructTable。

## StructTmpl

类型：StructTmpl
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：StructTmpl 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, const char *full, int ntparams 等 21 字段；实例方法 1、static 0。
不变量：21 个字段在 TmplReg 生命周期内一致；计数/容量成对；写者唯一。
状态归属：TmplReg。
生命周期：随 TmplReg (row array TmplReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 TmplReg (row array TmplReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：field_at。
变化点：保持 row；不新增 get/singleton；写者收回 TmplReg (row array TmplReg.rows)。
模式：row（符号表数据/会话）。
为什么是它：StructTmpl 是 TmplReg (row array TmplReg.rows) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 TmplReg (row array TmplReg.rows)。
结构后果：字段保持：const char *name; const char *full; int ntparams; char **tparam; char **bound; int tcap; int bcap; struct FieldSet *fset; int nfields; const char *use[64]; int nuse; int uses_drop; int uses_handback; int is_pub; int owner; int is_adt; int adt; int shadow; const char *cbase; char path[1024]; int line。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructTmpl -> StructTmpl。

## Symbols

类型：Symbols
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：object
责任：Symbols 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Scope scope, struct ParseCtx ctx, struct TypeTable types 等 11 字段；实例方法 14、static 1。
不变量：11 个字段在 - 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Symbols。
生命周期：随 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：loop_count_class, map_brace_target, map_brace_target_text, outlives, range_digit, range_dim_value, range_element_spelling, range_element_spelling_text, range_vec_target, range_vec_target_text, range_word_is, scope,ctx,types,bares,aliases,imports,adt,fns,cnames …。
变化点：保持 object；不新增 get/singleton；写者收回 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)。
模式：object（符号表数据/会话）。
为什么是它：Symbols 是 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)。
结构后果：字段保持：struct Scope scope; struct ParseCtx ctx; struct TypeTable types; struct BareTable bares; struct AliasTable aliases; struct AliasExport alias_export; struct ImportAliasTable imports; struct AdtTable adt; struct FnRegistry fns; struct CNameTable cnames; struct Registries registries。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Symbols -> Symbols。

## TmplReg

类型：TmplReg
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：session
责任：TmplReg 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：struct Symbols *owner, struct StructTmpl *rows, int nrows 等 4 字段；实例方法 4、static 0。
不变量：4 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：grow, ct_tmpls, ct_tmpl_find, ct_tmpl_add。
变化点：保持 session；不新增 get/singleton；写者收回 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it)。
模式：session（符号表数据/会话）。
为什么是它：TmplReg 是 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it)。
结构后果：字段保持：struct Symbols *owner; struct StructTmpl *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：TmplReg -> TmplReg。

## Trait

类型：Trait
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：Trait 位于 selfhost/ct-ast/symbols/Symbols.h.ct；字段：const char *name, struct MethodSig *m, int nm 等 19 字段；实例方法 0、static 0。
不变量：19 个字段在 Symbols 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Symbols。
生命周期：随 Symbols (AdtTable.traits at Symbols.h.ct:1381)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (AdtTable.traits at Symbols.h.ct:1381) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols (AdtTable.traits at Symbols.h.ct:1381)。
模式：row（符号表数据/会话）。
为什么是它：Trait 是 Symbols (AdtTable.traits at Symbols.h.ct:1381) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols (AdtTable.traits at Symbols.h.ct:1381)。
结构后果：字段保持：const char *name; struct MethodSig *m; int nm; int mcap; int is_pub; int is_static; int line; const char *path; const char *ns; int ntparams; char **tparam; char **bound; int tcap; int bcap; int tmpl; int nargs; char **carg; int cacap; int owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Trait -> Trait。
