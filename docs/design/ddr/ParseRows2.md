# DDR — Parser/ParseSupport 行批 2

> S0.5-02 W1；grammar，17 项。

## ct_ParseTrait

类型：ct_ParseTrait
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseTrait 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ParseTrait 下有效 id；写者唯一。
状态归属：ParseTrait。
生命周期：随 ParseTrait；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseTrait 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ParseTrait 方法；无新 get/singleton。
变化点：保持 object；写者收回 ParseTrait；view 只读。
模式：object（解析期数据）。
为什么是它：ParseTrait 的职责单一，放在 ParseTrait 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseTrait。
结构后果：字段保持：struct Parser *p; struct ct_ParseGeneric *gen; struct ct_ParseEnum *en; struct ct_ParseImpl *imp; struct ct_ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseTrait -> ct_ParseTrait。

## ct_ParserScratch

类型：ct_ParserScratch
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParserScratch 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Parser 下有效 id；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 Parser 方法；无新 get/singleton。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParserScratch 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：int relcap; int cur_unit; const char *cur_func; int unit_is_map; int nparams; int nout; int variadic; int pending_attr; struct Field *pend_fields; int npend。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParserScratch -> ct_ParserScratch。

## ct_ParserWire

类型：ct_ParserWire
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParserWire 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Parser 下有效 id；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 Parser 方法；无新 get/singleton。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParserWire 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ParseSupport *sup; struct Expr *ex; struct Stmt *st。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParserWire -> ct_ParserWire。

## ct_PsDiag

类型：ct_PsDiag
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsDiag 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsDiag 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：const char *errmsg; char errfile[1024]; int errline; int errcol; int diag_json; int diag_json_stderr; char errcode[32]; int diag_codes。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsDiag -> ct_PsDiag。

## ct_PsFlags

类型：ct_PsFlags
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsFlags 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsFlags 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：int *slice_used; int map_sig; Vec<char *> map_headers; char *raw; int rawcap; int builtin_map_used; int has_stmt_expr; int has_agginit。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsFlags -> ct_PsFlags。

## ct_PsLeakHooks

类型：ct_PsLeakHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsLeakHooks 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsLeakHooks 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*leak_active)(void *env); void (*set_leak_active)(void *env, int v); int (*leak_frame)(void *env); void (*set_leak_frame)(void *env, int v); void (*set_leak_impl)(void *env, int v); in。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsLeakHooks -> ct_PsLeakHooks。

## ct_PsLeakNs

类型：ct_PsLeakNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsLeakNs 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer)。
生命周期：随 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer)；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer) 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer)；view 只读。
模式：object（解析期数据）。
为什么是它：PsLeakNs 的职责单一，放在 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer) 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem (g_sem owner; ct_PsLeakNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsLeakNs -> ct_PsLeakNs。

## ct_PsMemProbe

类型：ct_PsMemProbe
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsMemProbe 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsMemProbe 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*in_builtin_layer)(void *env); int (*in_layer_file)(void *env, const char *base); int (*fail)(void *env, const char *msg); const char *(*last_error)(void *env); int (*expr_mentions)(vo。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsMemProbe -> ct_PsMemProbe。
