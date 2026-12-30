# DDR — Symbols 行批 5

> S0.5-02 W1；Symbols.h.ct 行/会话，17 项。

## StructDef

类型：StructDef
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：StructDef 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *use[64], int nuse 等 21 字段。
不变量：21 个字段由 AdtTable 方法写；外部只读，计数与容量成对。
状态归属：AdtTable。
生命周期：随 AdtTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：field_at。
变化点：保持 row；不新增 get/singleton；写者收回 AdtTable。
模式：row（符号表数据/会话）。
为什么是它：StructDef 是 AdtTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtTable。
结构后果：字段保持：const char *name; const char *use[64]; int nuse; struct FieldSet *fset; int nfields; int defined; int line; int col; int allow_cycle; int uses_drop; int uses_handback; int has_handback_impl; int has_drop_impl; int ntparams; char **tparam; int tcap; int is_template; int is_inst; int is_pub; int declared_here; int owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructDef -> StructDef。

## StructImpl

类型：StructImpl
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：StructImpl 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *tmpl, int tmpl_row, int ntparams 等 12 字段。
不变量：12 个字段由 ImplReg 方法写；外部只读，计数与容量成对。
状态归属：ImplReg。
生命周期：随 ImplReg；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 ImplReg 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 ImplReg。
模式：row（符号表数据/会话）。
为什么是它：StructImpl 是 ImplReg 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 ImplReg。
结构后果：字段保持：const char *tmpl; int tmpl_row; int ntparams; char **tparam; int tcap; int nargs; char **pat; int pcap; const char *use; int node; int owner; int line。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructImpl -> StructImpl。

## StructInst

类型：StructInst
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：StructInst 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *tmpl, int tmpl_row 等 14 字段。
不变量：14 个字段由 InstReg 方法写；外部只读，计数与容量成对。
状态归属：InstReg。
生命周期：随 InstReg；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 InstReg 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 InstReg。
模式：row（符号表数据/会话）。
为什么是它：StructInst 是 InstReg 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 InstReg。
结构后果：字段保持：const char *name; const char *tmpl; int tmpl_row; char **carg; char **ctype; int acap; int ccap; int nargs; int owner; int line; int col; int carried; int emitted; int layout_owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructInst -> StructInst。

## StructTable

类型：StructTable
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：StructTable 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct StructDef *rows, int nrows, int cap。
不变量：3 个字段由 AdtTable 方法写；外部只读，计数与容量成对。
状态归属：AdtTable。
生命周期：随 AdtTable；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 AdtTable 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 AdtTable。
模式：row（符号表数据/会话）。
为什么是它：StructTable 是 AdtTable 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 AdtTable。
结构后果：字段保持：struct StructDef *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructTable -> StructTable。

## StructTmpl

类型：StructTmpl
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：StructTmpl 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, const char *full, int ntparams 等 21 字段。
不变量：21 个字段由 TmplReg 方法写；外部只读，计数与容量成对。
状态归属：TmplReg。
生命周期：随 TmplReg；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 TmplReg 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：field_at。
变化点：保持 row；不新增 get/singleton；写者收回 TmplReg。
模式：row（符号表数据/会话）。
为什么是它：StructTmpl 是 TmplReg 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 TmplReg。
结构后果：字段保持：const char *name; const char *full; int ntparams; char **tparam; char **bound; int tcap; int bcap; struct FieldSet *fset; int nfields; const char *use[64]; int nuse; int uses_drop; int uses_handback; int is_pub; int owner; int is_adt; int adt; int shadow; const char *cbase; char path[1024]; int line。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：StructTmpl -> StructTmpl。

## Symbols

类型：Symbols
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：object
责任：Symbols 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Scope scope, struct ParseCtx ctx, struct TypeTable types 等 11 字段。
不变量：11 个字段由 Symbols 方法写；外部只读。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：loop_count_class, map_brace_target, map_brace_target_text, outlives, range_digit, range_dim_value, range_element_spelling, range_element_spelling_text, range_vec_target, range_vec_target_text, range_word_is, scope,ctx,types,bares,aliases,imports,adt,fns,cnames …。
变化点：保持 object；不新增 get/singleton；写者收回 Symbols。
模式：object（符号表数据/会话）。
为什么是它：Symbols 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Scope scope; struct ParseCtx ctx; struct TypeTable types; struct BareTable bares; struct AliasTable aliases; struct AliasExport alias_export; struct ImportAliasTable imports; struct AdtTable adt; struct FnRegistry fns; struct CNameTable cnames; struct Registries registries。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Symbols -> Symbols。


状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：loop_count_class, map_brace_target, map_brace_target_text, outlives, range_digit, range_dim_value, range_element_spelling, range_element_spelling_text, range_vec_target, range_vec_target_text, range_word_is, scope,ctx,types,bares,aliases,imports,adt,fns,cnames …。
变化点：保持 object；不新增 get/singleton；写者收回 Symbols。
模式：object（符号表数据/会话）。
为什么是它：Symbols 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Scope scope; struct ParseCtx ctx; struct TypeTable types; struct BareTable bares; struct AliasTable aliases; struct AliasExport alias_export; struct ImportAliasTable imports; struct AdtTable adt; struct FnRegistry fns; struct CNameTable cnames; struct Registries registries。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Symbols -> Symbols。

## TmplReg

类型：TmplReg
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：session
责任：TmplReg 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：struct Symbols *owner, struct StructTmpl *rows, int nrows 等 4 字段。
不变量：4 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：grow, ct_tmpls, ct_tmpl_find, ct_tmpl_add。
变化点：保持 session；不新增 get/singleton；写者收回 Symbols。
模式：session（符号表数据/会话）。
为什么是它：TmplReg 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：struct Symbols *owner; struct StructTmpl *rows; int nrows; int cap。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：TmplReg -> TmplReg。

## Trait

类型：Trait
文件：selfhost/ct-ast/symbols/Symbols.type.ct
分类：row
责任：Trait 位于 selfhost/ct-ast/symbols/Symbols.type.ct；字段：const char *name, struct MethodSig *m, int nm 等 19 字段。
不变量：19 个字段由 Symbols 方法写；外部只读，计数与容量成对。
状态归属：Symbols。
生命周期：随 Symbols；不单独释放，符号表 reset/释放统一清理。
依赖及注入：由 Symbols 注入；不持有 Arena/Diagnostics，不反向拥有。
对外接口：直接字段访问。
变化点：保持 row；不新增 get/singleton；写者收回 Symbols。
模式：row（符号表数据/会话）。
为什么是它：Trait 是 Symbols 下的符号表元素，按值/索引组织最简单。
为什么不是更简单写法：为每行建独立对象会复制 owner 与释放逻辑。
为什么不是别的模式：不做额外 singleton，因为生命周期随 Symbols。
结构后果：字段保持：const char *name; struct MethodSig *m; int nm; int mcap; int is_pub; int is_static; int line; const char *path; const char *ns; int ntparams; char **tparam; char **bound; int tcap; int bcap; int tmpl; int nargs; char **carg; int cacap; int owner。
测试策略：符号表夹具与 goldens；id 越界/悬空负例；check-ast 0 failed。
C 名映射：Trait -> Trait。
## SH-209 DG-09 阶段 II 捆绑片（D-119）：`TmplReg`/`InstReg`/`ImplReg`/`AdtReg` 的 4 条 template 单例 → `Symbols::new()` 内 function-local `static`

`symbols/Symbols.type.ct` 的 4 条 (b) 文件作用域 template 定义（`g_tmpl_reg_template`、`g_inst_reg_template`、
`g_impl_reg_template`、`g_adt_reg_template`）已删除，改为既有 `Symbols::new()` 内 function-local `static`
（`tmpl_reg_template_session`/`inst_reg_template_session`/`impl_reg_template_session`/
`adt_reg_template_session`），4 条 `p->registries.<slot> = <session>;` 拷贝语义不变。`g_symbols_template`
（`struct Symbols` 外层模板，含嵌套 registries vptr）**保留文件作用域**：其函数局部化会让 LIR seam
（`--ir=on`）对嵌套 vptr 字段多发 4 行初始化器、与 AST 产物不一致（`test/ir/run.sh` S1b-S1 会红），留待
后续片/另卡处理；`g_msig_template`/`g_structdef_template`/`g_structtmpl_template` 也保留文件作用域。
4 个 registry 类型带 trait impl（`TmplOps` 4/4、`InstOps` 5/5、`ImplOps` 7/7、`AdtOps` 13/13），trait vptr
随实例进入 function-local static（既有 `emit_vptr_stmts` 路径）。`--class b` 65 → 61，`--register`
rows=61 scan=61 diff=0，`ns_stateful_types` 15；source-audit baseline `Symbols.type.ct` H3 8 → 4；seed 两段
自举重签（144,500 行不变）；`tools/symbolstemplates_state_check.py` + `test/ast/p209_symbolstemplates_state.sh`
覆 4 个迁移点。
