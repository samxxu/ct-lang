# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprCoreNs

类型：ct_ExprCoreNs
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprCoreNs 是 ExprCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCoreNs 下有效 id；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCoreNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprCoreNs；view 只读。
模式：object（单元数据）。
为什么是它：ExprCoreNs 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprCoreNs -> ct_ExprCoreNs。

## ct_ExprModes

类型：ct_ExprModes
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprModes 是 ExprCore 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCoreNs 下有效 id；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprModes 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：int * build_mode; int * types_mode; int * check_mode; int cur_unit。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprModes -> ct_ExprModes。

## ct_ExprSlices

类型：ct_ExprSlices
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprSlices 是 ExprCore 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCoreNs 下有效 id；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprSlices 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：struct ct_ExprStaticType *static_type; struct ct_ExprTypeParse *type_parse; struct ct_ExprInstantiate *instantiate; struct ct_ExprCallCheck *call_check; struct ct_ExprClosure *clos。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprSlices -> ct_ExprSlices。

## ct_ExprTables

类型：ct_ExprTables
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprTables 是 ExprCore 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCoreNs 下有效 id；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprTables 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：const char **cur_func; struct Call **calls; int *ncalls; int *callcap; struct MapTable **maps; int *nmaps。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTables -> ct_ExprTables。

## ct_ExprWire

类型：ct_ExprWire
文件：selfhost/ct-ast/grammar/ExprCore.h.ct
分类：row
责任：ExprWire 是 ExprCore 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprCoreNs 下有效 id；写者唯一。
状态归属：ExprCoreNs。
生命周期：随 ExprCoreNs；会话/行按入口或池管理。
依赖及注入：由 ExprCoreNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprCoreNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ExprCoreNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprWire 的职责单一，放在 ExprCoreNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprCoreNs。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ParseSupport *sup。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprWire -> ct_ExprWire。
