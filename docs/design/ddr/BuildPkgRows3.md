# DDR — Build/Pkg/Diag/Lex 行批 3

> S0.5-02 W1，17 项。

## ct_AmalgamWriterTextNs

类型：ct_AmalgamWriterTextNs
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：object
责任：AmalgamWriterTextNs 是 selfhost/ct-ast/build/AmalgamWriter.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 AmalgamWriterTextNs 提供。
不变量：不持有状态；不复制 AmalgamWriterTextNs 的字段；只做纯转发或名称锚点。
状态归属：AmalgamWriterTextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 AmalgamWriterTextNs 注入；不反向拥有 Symbols/Arena。
对外接口：amal_space,amal_ident_start,amal_ident,amal_dup,norm_eq,strip_attr,is_keyword,item_name,text_is_forward,text_is_type,text_is_def。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：AmalgamWriterTextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriterTextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_AmalgamWriterTextNs -> ct_AmalgamWriterTextNs。

## ct_BlockBuilder

类型：ct_BlockBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：session
责任：BlockBuilder 位于 selfhost/ct-ast/tir/TBuilder.h.ct；字段：struct ct_TbState *st, struct ct_StmtBuilder *stmts；实例方法 1、static 0。
不变量：2 个字段在 TBuilder 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TBuilder。
生命周期：随 TBuilder；会话/行按入口或池管理。
依赖及注入：由 TBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：block。
变化点：保持 session；写者收回 TBuilder；view 只读。
模式：session（子系统数据）。
为什么是它：BlockBuilder 的职责单一，放在 TBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TBuilder。
结构后果：字段保持：struct ct_TbState *st; struct ct_StmtBuilder *stmts。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_BlockBuilder -> ct_BlockBuilder。

## ct_DiagBanner

类型：ct_DiagBanner
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagBanner 是 selfhost/ct-ast/diag/Diag.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_DiagCfg 提供。
不变量：不持有状态；不复制 ct_DiagCfg 的字段；只做纯转发或名称锚点。
状态归属：Diag。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagBanner 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_DiagBanner -> ct_DiagBanner。

## ct_DiagCfg

类型：ct_DiagCfg
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagCfg 是 selfhost/ct-ast/diag/Diag.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_DiagCfg 提供。
不变量：不持有状态；不复制 ct_DiagCfg 的字段；只做纯转发或名称锚点。
状态归属：Diag。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagCfg 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_DiagCfg -> ct_DiagCfg。

## ct_DiagStats

类型：ct_DiagStats
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagStats 是 selfhost/ct-ast/diag/Diag.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_DiagCfg 提供。
不变量：不持有状态；不复制 ct_DiagCfg 的字段；只做纯转发或名称锚点。
状态归属：Diag。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagStats 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_DiagStats -> ct_DiagStats。

## ct_DiagWarn

类型：ct_DiagWarn
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagWarn 是 selfhost/ct-ast/diag/Diag.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_DiagCfg 提供。
不变量：不持有状态；不复制 ct_DiagCfg 的字段；只做纯转发或名称锚点。
状态归属：Diag。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：DiagWarn 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：保持 none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_DiagWarn -> ct_DiagWarn。

## ct_ExprBuilder

类型：ct_ExprBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：value
责任：ExprBuilder 位于 selfhost/ct-ast/tir/TBuilder.h.ct；字段：struct ct_TbState * st, struct ct_TypeBuilder * types, struct ct_StmtBuilder * stmts；实例方法 12、static 0。
不变量：3 个字段在 ExprBuilder 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprBuilder。
生命周期：随 ExprBuilder；会话/行按入口或池管理。
依赖及注入：由 ExprBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：set_target, target_call, target_mcall, target_var, target, expr_kid, expr_children, expr, declare, attr_delete, stmt_decl, stmt_decls。
变化点：保持 value；写者收回 ExprBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：ExprBuilder 的职责单一，放在 ExprBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprBuilder。
结构后果：字段保持：struct ct_TbState * st; struct ct_TypeBuilder * types; struct ct_StmtBuilder * stmts。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_ExprBuilder -> ct_ExprBuilder。

## ct_LexCursor

类型：ct_LexCursor
文件：selfhost/ct-ast/lex/Lexer.h.ct
分类：row
责任：LexCursor 位于 selfhost/ct-ast/lex/Lexer.h.ct；字段：const char * src, int pos, int bol 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 LexerNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LexerNs。
生命周期：随 LexerNs；会话/行按入口或池管理。
依赖及注入：由 LexerNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LexerNs；view 只读。
模式：row（子系统数据）。
为什么是它：LexCursor 的职责单一，放在 LexerNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LexerNs。
结构后果：字段保持：const char * src; int pos; int bol; int srclen; int line; int tokstart; int lstart。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ct_LexCursor -> ct_LexCursor。
