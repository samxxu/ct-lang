# DDR — Build/Pkg/Diag/Lex 行批 3

> S0.5-02 W1，17 项。

## ct_AmalgamWriterTextNs

类型：ct_AmalgamWriterTextNs
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：object
责任：AmalgamWriterTextNs 是 AmalgamWriter.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 AmalgamWriterTextNs 下有效 id；写者唯一。
状态归属：AmalgamWriterTextNs。
生命周期：随 AmalgamWriterTextNs；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriterTextNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 AmalgamWriterTextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 AmalgamWriterTextNs；view 只读。
模式：object（子系统数据）。
为什么是它：AmalgamWriterTextNs 的职责单一，放在 AmalgamWriterTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriterTextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：AmalgamWriterTextNs -> ct_AmalgamWriterTextNs。

## ct_BlockBuilder

类型：ct_BlockBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：session
责任：BlockBuilder 是 TBuilder.h.ct 的session，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TBuilder 下有效 id；写者唯一。
状态归属：TBuilder。
生命周期：随 TBuilder；会话/行按入口或池管理。
依赖及注入：由 TBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TBuilder 方法；无新 get/singleton。
变化点：保持 session；写者收回 TBuilder；view 只读。
模式：session（子系统数据）。
为什么是它：BlockBuilder 的职责单一，放在 TBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TBuilder。
结构后果：字段保持：struct ct_TbState *st; struct ct_StmtBuilder *stmts。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：BlockBuilder -> ct_BlockBuilder。

## ct_DiagBanner

类型：ct_DiagBanner
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagBanner 是 Diag.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_DiagCfg 下有效 id；写者唯一。
状态归属：ct_DiagCfg。
生命周期：随 ct_DiagCfg；会话/行按入口或池管理。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_DiagCfg 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_DiagCfg；view 只读。
模式：object（子系统数据）。
为什么是它：DiagBanner 的职责单一，放在 ct_DiagCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：DiagBanner -> ct_DiagBanner。

## ct_DiagCfg

类型：ct_DiagCfg
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagCfg 是 Diag.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_DiagCfg 下有效 id；写者唯一。
状态归属：ct_DiagCfg。
生命周期：随 ct_DiagCfg；会话/行按入口或池管理。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_DiagCfg 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_DiagCfg；view 只读。
模式：object（子系统数据）。
为什么是它：DiagCfg 的职责单一，放在 ct_DiagCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：DiagCfg -> ct_DiagCfg。

## ct_DiagStats

类型：ct_DiagStats
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagStats 是 Diag.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_DiagCfg 下有效 id；写者唯一。
状态归属：ct_DiagCfg。
生命周期：随 ct_DiagCfg；会话/行按入口或池管理。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_DiagCfg 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_DiagCfg；view 只读。
模式：object（子系统数据）。
为什么是它：DiagStats 的职责单一，放在 ct_DiagCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：DiagStats -> ct_DiagStats。

## ct_DiagWarn

类型：ct_DiagWarn
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：DiagWarn 是 Diag.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_DiagCfg 下有效 id；写者唯一。
状态归属：ct_DiagCfg。
生命周期：随 ct_DiagCfg；会话/行按入口或池管理。
依赖及注入：由 ct_DiagCfg 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ct_DiagCfg 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_DiagCfg；view 只读。
模式：object（子系统数据）。
为什么是它：DiagWarn 的职责单一，放在 ct_DiagCfg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_DiagCfg。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：DiagWarn -> ct_DiagWarn。

## ct_ExprBuilder

类型：ct_ExprBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：value
责任：ExprBuilder 是 TBuilder.h.ct 的value，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprBuilder 下有效 id；写者唯一。
状态归属：ExprBuilder。
生命周期：随 ExprBuilder；会话/行按入口或池管理。
依赖及注入：由 ExprBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 ExprBuilder 方法；无新 get/singleton。
变化点：保持 value；写者收回 ExprBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：ExprBuilder 的职责单一，放在 ExprBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprBuilder。
结构后果：字段保持：struct ct_TbState * st; struct ct_TypeBuilder * types; struct ct_StmtBuilder * stmts。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：ExprBuilder -> ct_ExprBuilder。

## ct_LexCursor

类型：ct_LexCursor
文件：selfhost/ct-ast/lex/Lexer.h.ct
分类：row
责任：LexCursor 是 Lexer.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LexerNs 下有效 id；写者唯一。
状态归属：LexerNs。
生命周期：随 LexerNs；会话/行按入口或池管理。
依赖及注入：由 LexerNs 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 LexerNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 LexerNs；view 只读。
模式：row（子系统数据）。
为什么是它：LexCursor 的职责单一，放在 LexerNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LexerNs。
结构后果：字段保持：const char * src; int pos; int bol; int srclen; int line; int tokstart; int lstart。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：LexCursor -> ct_LexCursor。
