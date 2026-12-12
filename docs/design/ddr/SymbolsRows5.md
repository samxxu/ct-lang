# DDR — Symbols 行批 5

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## StructDef

类型：StructDef
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：StructDef。
不变量：id/计数/容量一致；跨行引用必须是同一 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 下有效 id；行只由 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 分配。
状态归属：AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)。
生命周期：随 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)。
模式：row（符号表数据/会话）。
为什么是它：StructDef 是 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtTable (struct rows behind AdtTable.stab -> StructTable.rows; one heap block per Symbols)。
结构后果：字段保持：const char *name; const char *use[64]; int nuse; struct FieldSet *fset; int nfields; int defined; int line; int col; int allow_cycle; int uses_drop; int uses_handback; int has_handback_impl; int has_drop_impl; int ntpara。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructDef -> StructDef。

## StructImpl

类型：StructImpl
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：row
责任：符号表元素：StructImpl。
不变量：id/计数/容量一致；跨行引用必须是同一 ImplReg (row array ImplReg.rows) 下有效 id；行只由 ImplReg (row array ImplReg.rows) 分配。
状态归属：ImplReg (row array ImplReg.rows)。
生命周期：随 ImplReg (row array ImplReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 ImplReg (row array ImplReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 ImplReg (row array ImplReg.rows) 的方法。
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
责任：符号表元素：StructInst。
不变量：id/计数/容量一致；跨行引用必须是同一 InstReg (row array InstReg.rows) 下有效 id；行只由 InstReg (row array InstReg.rows) 分配。
状态归属：InstReg (row array InstReg.rows)。
生命周期：随 InstReg (row array InstReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 InstReg (row array InstReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 InstReg (row array InstReg.rows) 的方法。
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
责任：符号表元素：StructTable。
不变量：id/计数/容量一致；跨行引用必须是同一 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 下有效 id；行只由 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 分配。
状态归属：AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011)。
生命周期：随 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 AdtTable (heap struct table behind AdtTable.stab, calloc at Symbols.h.ct:1657 and :3011) 的方法。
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
责任：符号表元素：StructTmpl。
不变量：id/计数/容量一致；跨行引用必须是同一 TmplReg (row array TmplReg.rows) 下有效 id；行只由 TmplReg (row array TmplReg.rows) 分配。
状态归属：TmplReg (row array TmplReg.rows)。
生命周期：随 TmplReg (row array TmplReg.rows)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 TmplReg (row array TmplReg.rows) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 TmplReg (row array TmplReg.rows) 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 TmplReg (row array TmplReg.rows)。
模式：row（符号表数据/会话）。
为什么是它：StructTmpl 是 TmplReg (row array TmplReg.rows) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 TmplReg (row array TmplReg.rows)。
结构后果：字段保持：const char *name; const char *full; int ntparams; char **tparam; char **bound; int tcap; int bcap; struct FieldSet *fset; int nfields; const char *use[64]; int nuse; int uses_drop; int uses_handback; int is_pub; int owne。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructTmpl -> StructTmpl。

## Symbols

类型：Symbols
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：object
责任：符号表根宿主；持有 Scope/ParseCtx/TypeTable/Registries 等 11 字段。
不变量：id/计数/容量一致；跨行引用必须是同一 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 下有效 id；行只由 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 分配。
状态归属：- (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)。
生命周期：随 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 的方法。
变化点：保持 object；不新增 get/singleton；写者收回 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)。
模式：object（符号表数据/会话）。
为什么是它：Symbols 是 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 - (root host; owns its 11 fields and Registries by value; the 5 statics are construction templates, not a shared-state cluster)。
结构后果：字段保持：struct Scope scope; struct ParseCtx ctx; struct TypeTable types; struct BareTable bares; struct AliasTable aliases; struct AliasExport alias_export; struct ImportAliasTable imports; struct AdtTable adt; struct FnRegistry。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Symbols -> Symbols。

## TmplReg

类型：TmplReg
文件：selfhost/ct-ast/symbols/Symbols.h.ct
分类：session
责任：模板注册会话；持有 StructTmpl 行。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 下有效 id；行只由 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 分配。
状态归属：Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it)。
生命周期：随 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols (Registries.tmpl at Symbols.h.ct:1471; symbols_new copies g_tmpl_reg_template into it) 的方法。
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
责任：符号表元素：Trait。
不变量：id/计数/容量一致；跨行引用必须是同一 Symbols (AdtTable.traits at Symbols.h.ct:1381) 下有效 id；行只由 Symbols (AdtTable.traits at Symbols.h.ct:1381) 分配。
状态归属：Symbols (AdtTable.traits at Symbols.h.ct:1381)。
生命周期：随 Symbols (AdtTable.traits at Symbols.h.ct:1381)；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols (AdtTable.traits at Symbols.h.ct:1381) 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问；无方法或仅 Symbols (AdtTable.traits at Symbols.h.ct:1381) 的方法。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols (AdtTable.traits at Symbols.h.ct:1381)。
模式：row（符号表数据/会话）。
为什么是它：Trait 是 Symbols (AdtTable.traits at Symbols.h.ct:1381) 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols (AdtTable.traits at Symbols.h.ct:1381)。
结构后果：字段保持：const char *name; struct MethodSig *m; int nm; int mcap; int is_pub; int is_static; int line; const char *path; const char *ns; int ntparams; char **tparam; char **bound; int tcap; int bcap; int tmpl; int nargs; char **c。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Trait -> Trait。
