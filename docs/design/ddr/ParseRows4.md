# DDR — Parser/ParseSupport 行批 4

> S0.5-02 W1；grammar，17 项。

## ct_PsWire

类型：ct_PsWire
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsWire 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：struct Arena *arena, struct Lexer *lex, struct TokenStream stream 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 ct_PsSem 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsWire 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ct_PsSem *sem。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsWire -> ct_PsWire。

## pattern

类型：pattern
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：other
责任：none 是 parser/support 的other，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 - 下有效 id；写者唯一。
状态归属：-。
生命周期：随 -；会话型由 parse 入口重置，行型随池。
依赖及注入：由 - 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 - 方法；无新 get/singleton。
变化点：保持 other；写者收回 -；view 只读。
模式：other（解析期数据）。
为什么是它：none 的职责单一，放在 - 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 -。
结构后果：字段保持：none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：none -> pattern。

## struct

类型：struct
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：other
责任：none 是 parser/support 的other，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 - 下有效 id；写者唯一。
状态归属：-。
生命周期：随 -；会话型由 parse 入口重置，行型随池。
依赖及注入：由 - 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 - 方法；无新 get/singleton。
变化点：保持 other；写者收回 -；view 只读。
模式：other（解析期数据）。
为什么是它：none 的职责单一，放在 - 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 -。
结构后果：字段保持：none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：none -> struct。

## union

类型：union
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：other
责任：none 是 parser/support 的other，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 - 下有效 id；写者唯一。
状态归属：-。
生命周期：随 -；会话型由 parse 入口重置，行型随池。
依赖及注入：由 - 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 - 方法；无新 get/singleton。
变化点：保持 other；写者收回 -；view 只读。
模式：other（解析期数据）。
为什么是它：none 的职责单一，放在 - 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 -。
结构后果：字段保持：none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：none -> union。
