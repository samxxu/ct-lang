# DDR — Parser/ParseSupport 行批 3

> S0.5-02 W1；grammar，17 项。

## ct_PsOwnHooks

类型：ct_PsOwnHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsOwnHooks 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsOwnHooks 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*own_reserve)(void *env, int n); int (*mark_owned)(void *env, int n, int line); int (*own_decl)(void *env, int i); void (*set_own_decl)(void *env, int i, int v); int (*own_kind)(void *。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsOwnHooks -> ct_PsOwnHooks。

## ct_PsOwnNs

类型：ct_PsOwnNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsOwnNs 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer) 下有效 id；写者唯一。
状态归属：ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer)。
生命周期：随 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer)；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer) 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer)；view 只读。
模式：object（解析期数据）。
为什么是它：PsOwnNs 的职责单一，放在 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer) 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer)。
结构后果：字段保持：none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsOwnNs -> ct_PsOwnNs。

## ct_PsProbeNs

类型：ct_PsProbeNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsProbe 是 parser/support 的namespace，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 ct_PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsProbe 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsSem *owner。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsProbe -> ct_PsProbeNs。

## ct_PsSem

类型：ct_PsSem
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsSem 是 parser/support 的object，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_PsSem；view 只读。
模式：object（解析期数据）。
为什么是它：PsSem 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsOwnHooks *own; struct ct_PsLeakHooks *leak; struct ct_PsMemProbe *probe; struct ct_PsTyHooks *ty; struct ct_PsTyExtra *extra。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsSem -> ct_PsSem。

## ct_PsTyExtra

类型：ct_PsTyExtra
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyExtra 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyExtra 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*maybe_box)(void *env, int n, const char *trait, int addr); const char *(*last_error)(void *env); const char *(*inst_method_ret_text)(void *env, const char *ibase, const char *fname); 。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTyExtra -> ct_PsTyExtra。

## ct_PsTyHooks

类型：ct_PsTyHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyHooks 是 parser/support 的row，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyHooks 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*expr_type_text)(void *env, int n, const char **out); int (*expr_type)(void *env, int n, char *out, int cap); int (*expr_ctype)(void *env, int n, char *out, int cap); int (*expr_ctype_。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTyHooks -> ct_PsTyHooks。

## ct_PsTyNs

类型：ct_PsTyNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsTy 是 parser/support 的namespace，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_PsSem 下有效 id；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 ct_PsSem 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 ct_PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsTy 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsSem *owner。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTy -> ct_PsTyNs。

## ct_PsUtilNs

类型：ct_PsUtilNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsUtil 是 parser/support 的namespace，持有解析期的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 PsUtil 下有效 id；写者唯一。
状态归属：PsUtil。
生命周期：随 PsUtil；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsUtil 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问或 PsUtil 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 PsUtil；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsUtil 的职责单一，放在 PsUtil 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsUtil。
结构后果：字段保持：const char *g_unit_path。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsUtil -> ct_PsUtilNs。
