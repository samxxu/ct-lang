# DDR — Parser/ParseSupport 行批 1

> S0.5-02 W1；grammar，17 项。

## ct_ParseBody

类型：ct_ParseBody
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseBody 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseBody 下有效 id；写者唯一。
状态归属：ParseBody。
生命周期：随 ParseBody；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseBody 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseBody 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseBody；view 只读。
模式：object（解析期数据）。
为什么是它：ParseBody 的职责单一，放在 ParseBody 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseBody。
结构后果：字段保持：struct Parser *p; struct ct_ParseTrait *tr; struct ct_ParseGeneric *gen; struct ct_ParseEnum *en; struct ct_ParseImpl *imp。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseBody -> ct_ParseBody。

## ct_ParseDecl

类型：ct_ParseDecl
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseDecl 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseDecl 下有效 id；写者唯一。
状态归属：ParseDecl。
生命周期：随 ParseDecl；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseDecl 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseDecl 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseDecl；view 只读。
模式：object（解析期数据）。
为什么是它：ParseDecl 的职责单一，放在 ParseDecl 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseDecl。
结构后果：字段保持：struct Parser *p。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseDecl -> ct_ParseDecl。

## ct_ParseEnum

类型：ct_ParseEnum
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseEnum 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseEnum 下有效 id；写者唯一。
状态归属：ParseEnum。
生命周期：随 ParseEnum；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseEnum 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseEnum 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseEnum；view 只读。
模式：object（解析期数据）。
为什么是它：ParseEnum 的职责单一，放在 ParseEnum 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseEnum。
结构后果：字段保持：struct Parser *p; struct ct_ParseTrait *tr; struct ct_ParseGeneric *gen; struct ct_ParseImpl *imp; struct ct_ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseEnum -> ct_ParseEnum。

## ct_ParseGeneric

类型：ct_ParseGeneric
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseGeneric 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseGeneric 下有效 id；写者唯一。
状态归属：ParseGeneric。
生命周期：随 ParseGeneric；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseGeneric 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseGeneric 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseGeneric；view 只读。
模式：object（解析期数据）。
为什么是它：ParseGeneric 的职责单一，放在 ParseGeneric 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseGeneric。
结构后果：字段保持：struct Parser *p; struct ct_ParseTrait *tr; struct ct_ParseEnum *en; struct ct_ParseImpl *imp; struct ct_ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseGeneric -> ct_ParseGeneric。

## ct_ParseImpl

类型：ct_ParseImpl
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseImpl 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseImpl 下有效 id；写者唯一。
状态归属：ParseImpl。
生命周期：随 ParseImpl；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseImpl 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseImpl 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseImpl；view 只读。
模式：object（解析期数据）。
为什么是它：ParseImpl 的职责单一，放在 ParseImpl 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseImpl。
结构后果：字段保持：struct Parser *p; struct ct_ParseTrait *tr; struct ct_ParseGeneric *gen; struct ct_ParseEnum *en; struct ct_ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseImpl -> ct_ParseImpl。

## ct_ParseSlices

类型：ct_ParseSlices
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseSlices 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Parser 下有效 id；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 Parser 方法；无新 get/singleton。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseSlices 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：struct ct_ParseTrait *tr; struct ct_ParseGeneric *gen; struct ct_ParseEnum *en; struct ct_ParseImpl *imp; struct ct_ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseSlices -> ct_ParseSlices。

## ct_ParseState

类型：ct_ParseState
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseState 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Parser 下有效 id；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 Parser 方法；无新 get/singleton。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseState 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：int *build_mode; int *check_mode; int types_mode; int c_strict; const char *c_base; int unit_is_hdr; int seen_decl; int *rel_line; const char *cur_record; int field_pub; int field_col; const char *out。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseState -> ct_ParseState。

## ct_ParseTables

类型：ct_ParseTables
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseTables 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Parser 下有效 id；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 Parser 方法；无新 get/singleton。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseTables 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：const char **rels; int nrels; struct Call *calls; int ncalls; int callcap; struct MapTable *maps; int nmaps; int mapcap; const char *ns_decl。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseTables -> ct_ParseTables。
