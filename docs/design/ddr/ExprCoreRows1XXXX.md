# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprCoreNs

类型：ct_ExprCoreNs
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprCoreNs 是 selfhost/ct-ast/grammar/ExprCore.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ExprCoreNs 提供。
不变量：不持有状态；不复制 ExprCoreNs 的字段；只做纯转发或名称锚点。
状态归属：ExprCoreNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：expr_type_spelling; expr_call_site。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ExprCoreNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprCoreNs -> ct_ExprCoreNs。

## ct_ExprModes

类型：ct_ExprModes
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprModes 位于 selfhost/ct-ast/grammar/ExprCore.h.ct；字段：int * build_mode, int * types_mode, int * check_mode 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 ExprCoreNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprModes 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：int * build_mode; int * types_mode; int * check_mode; int cur_unit。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprModes -> ct_ExprModes。

## ct_ExprSlices

类型：ct_ExprSlices
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprSlices 位于 selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct ct_ExprStaticType *static_type, struct ct_ExprTypeParse *type_parse, struct ct_ExprInstantiate *instantiate 等 15 字段；实例方法 0、static 0。
不变量：15 个字段在 ExprCoreNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprSlices 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：struct ct_ExprStaticType *static_type; struct ct_ExprTypeParse *type_parse; struct ct_ExprInstantiate *instantiate; struct ct_ExprCallCheck *call_check; struct ct_ExprClosure *closure; struct ct_ExprSubscript *subscript; struct ct_ExprOptional *optional; struct ct_ExprAdtCtor *adt_ctor; struct ct_ExprTypes *types; struct ct_ExprTemplate *tmpl; struct ct_ExprConvert *conv; struct ct_ExprScan *scan; struct ct_ExprAtom *atom; struct ct_ExprPostfix *postfix; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprSlices -> ct_ExprSlices。

## ct_ExprTables

类型：ct_ExprTables
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprTables 位于 selfhost/ct-ast/grammar/ExprCore.h.ct；字段：const char **cur_func, struct Call **calls, int *ncalls 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 ExprCoreNs 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_ExprTables -> ct_ExprTables。

## ct_ExprWire

类型：ct_ExprWire
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprWire 位于 selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Arena *arena, struct Lexer *lex, struct TokenStream stream 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 ExprCoreNs 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_ExprWire -> ct_ExprWire。
