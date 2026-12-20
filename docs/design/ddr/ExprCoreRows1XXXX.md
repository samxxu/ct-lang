# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct，17 项。

## ExprCoreNs

类型：ExprCoreNs
文件：selfhost/ct-ast/grammar/ExprCore.type.ct
分类：namespace
责任：ExprCoreNs 是 selfhost/ct-ast/grammar/ExprCore.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：expr_type_spelling; expr_call_site。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprCoreNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprCoreNs -> ExprCoreNs。

## ExprModes

类型：ExprModes
文件：selfhost/ct-ast/grammar/ExprCore.type.ct
分类：row
责任：ExprModes 位于 selfhost/ct-ast/grammar/ExprCore.type.ct；字段：int *build_mode, int *types_mode, int *check_mode 等 9 字段。
不变量：9 个字段由 ExprCoreNs 方法写；外部只读，计数与容量成对。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprModes 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：int *build_mode; int *types_mode; int *check_mode; int cur_unit; int c_strict; const char **ucalls; int *ucall_lines; int nucalls; int ucallcap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprModes -> ExprModes。

## ExprSlices

类型：ExprSlices
文件：selfhost/ct-ast/grammar/ExprCore.type.ct
分类：row
责任：ExprSlices 位于 selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct ExprStaticTypeHost *static_type, struct ExprTypeParseHost *type_parse, struct ExprInstantiateHost *instantiate 等 15 字段。
不变量：15 个字段由 ExprCoreNs 方法写；外部只读。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprSlices 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：struct ExprStaticTypeHost *static_type; struct ExprTypeParseHost *type_parse; struct ExprInstantiateHost *instantiate; struct ExprCallCheck *call_check; struct ExprClosureHost *closure; struct ExprSubscriptHost *subscript; struct ExprOptionalHost *optional; struct ExprAdtCtor *adt_ctor; struct ExprTypesHost *types; struct ExprTemplate *tmpl; struct ExprConvert *conv; struct ExprScan *scan; struct ExprAtom *atom; struct ExprPostfix *postfix; struct ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprSlices -> ExprSlices。

## ExprTables

类型：ExprTables
文件：selfhost/ct-ast/grammar/ExprCore.type.ct
分类：row
责任：ExprTables 位于 selfhost/ct-ast/grammar/ExprCore.type.ct；字段：const char **cur_func, struct Call **calls, int *ncalls 等 6 字段。
不变量：6 个字段由 ExprCoreNs 方法写；外部只读，计数与容量成对。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprTables 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：const char **cur_func; struct Call **calls; int *ncalls; int *callcap; struct MapTable **maps; int *nmaps。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTables -> ExprTables。

## ExprWire

类型：ExprWire
文件：selfhost/ct-ast/grammar/ExprCore.type.ct
分类：row
责任：ExprWire 位于 selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Arena *arena, struct Lexer *lex, struct TokenStream stream 等 5 字段。
不变量：5 个字段由 ExprCoreNs 方法写；外部只读。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprWire 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ParseSupport *sup。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprWire -> ExprWire。
