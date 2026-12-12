# DDR — Parser/ParseSupport 行批 3

> S0.5-02 W1；grammar，17 项。

## ct_PsOwnHooks

类型：ct_PsOwnHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsOwnHooks 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*own_reserve)(void *env, int n), int (*mark_owned)(void *env, int n, int line) 等 12 字段；实例方法 0、static 0。
不变量：12 个字段在 ct_PsSem 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsOwnHooks 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*own_reserve)(void *env, int n); int (*mark_owned)(void *env, int n, int line); int (*own_decl)(void *env, int i); void (*set_own_decl)(void *env, int i, int v); int (*own_kind)(void *env, int i); void (*set_own_kind)(void *env, int i, int v); int (*own_var)(void *env, int i); void (*set_own_var)(void *env, int i, int v); int (*own_base)(void *env, int i); void (*set_own_base)(void *env, int i, int v); int (*nowner)(void *env)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsOwnHooks -> ct_PsOwnHooks。

## ct_PsOwnNs

类型：ct_PsOwnNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsOwnNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_PsSem 提供。
不变量：不持有状态；不复制 ct_PsSem 的字段；只做纯转发或名称锚点。
状态归属：ct_PsSem。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer) 注入；不反向拥有 Arena/Lexer。
对外接口：nowner; set_nowner; own_decl; set_own_decl; own_kind; set_own_kind; own_var; set_own_var; own_base; set_own_base; own_reserve; mark_owned。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PsOwnNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem (g_sem owner; ct_PsOwnNs is a non-owner viewer)。
结构后果：保持 none。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsOwnNs -> ct_PsOwnNs。

## ct_PsProbeNs

类型：ct_PsProbeNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsProbe 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：struct ct_PsSem *owner；实例方法 6、static 1。
不变量：1 个字段在 ct_PsSem 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：in_builtin_layer, in_layer_file, fail, last_error, expr_mentions, expr_returns。
变化点：保持 namespace；写者收回 ct_PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsProbe 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsSem *owner。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsProbeNs -> ct_PsProbeNs。

## ct_PsSem

类型：ct_PsSem
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsSem 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：struct ct_PsOwnHooks *own, struct ct_PsLeakHooks *leak, struct ct_PsMemProbe *probe 等 5 字段；实例方法 9、static 2。
不变量：5 个字段在 ct_PsSem 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：maybe_box, last_error, inst_method_ret_text, rewrite_init_text, clear_error, overload_count, overload_pos, overload_key_text, trait_slot_suffix。
变化点：保持 object；写者收回 ct_PsSem；view 只读。
模式：object（解析期数据）。
为什么是它：PsSem 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsOwnHooks *own; struct ct_PsLeakHooks *leak; struct ct_PsMemProbe *probe; struct ct_PsTyHooks *ty; struct ct_PsTyExtra *extra。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsSem -> ct_PsSem。

## ct_PsTyExtra

类型：ct_PsTyExtra
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyExtra 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*maybe_box)(void *env, int n, const char *trait, int addr), const char *(*last_error)(void *env) 等 10 字段；实例方法 0、static 0。
不变量：10 个字段在 ct_PsSem 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyExtra 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*maybe_box)(void *env, int n, const char *trait, int addr); const char *(*last_error)(void *env); const char *(*inst_method_ret_text)(void *env, const char *ibase, const char *fname); int (*rewrite_init_text)(void *env, const char *stype, const char *raw, char **out, int *ocap); void (*clear_error)(void *env); int (*overload_count)(void *env, int impl_node, const char *name); int (*overload_pos)(void *env, int impl_node, int m); const char *(*overload_key_text)(void *env, const char *type); const char *(*trait_slot_suffix)(void *env, int ti, int mi)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsTyExtra -> ct_PsTyExtra。

## ct_PsTyHooks

类型：ct_PsTyHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyHooks 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*expr_type_text)(void *env, int n, const char **out), int (*expr_type)(void *env, int n, char *out, int cap) 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 ct_PsSem 生命周期内一致；计数/容量成对；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyHooks 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：void *env; int (*expr_type_text)(void *env, int n, const char **out); int (*expr_type)(void *env, int n, char *out, int cap); int (*expr_ctype)(void *env, int n, char *out, int cap); int (*expr_ctype_text)(void *env, int n, const char **out); int (*is_iface_type)(void *env, const char *type, char *tout, int tcap); int (*is_iface_type_text)(void *env, const char *type, const char **tout); int (*iface_ref_type)(void *env, const char *type, char *tout, int tcap, int *is_ptr); int (*iface_ref_type_text)(void *env, const char *type, const char **tout, int *is_ptr)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsTyHooks -> ct_PsTyHooks。

## ct_PsTyNs

类型：ct_PsTyNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsTy 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：struct ct_PsSem *owner；实例方法 8、static 1。
不变量：1 个字段在 ct_PsSem 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PsSem。
生命周期：随 ct_PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ct_PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：expr_type_text, expr_type, expr_ctype, expr_ctype_text, is_iface_type, is_iface_type_text, iface_ref_type, iface_ref_type_text。
变化点：保持 namespace；写者收回 ct_PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsTy 的职责单一，放在 ct_PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_PsSem。
结构后果：字段保持：struct ct_PsSem *owner。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsTyNs -> ct_PsTyNs。

## ct_PsUtilNs

类型：ct_PsUtilNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsUtil 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：const char *g_unit_path；实例方法 4、static 1。
不变量：1 个字段在 PsUtil 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：PsUtil。
生命周期：随 PsUtil；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsUtil 注入；不反向拥有 Arena/Lexer。
对外接口：path, set_path, name_c_reserved, opaque_type_base。
变化点：保持 namespace；写者收回 PsUtil；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsUtil 的职责单一，放在 PsUtil 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsUtil。
结构后果：字段保持：const char *g_unit_path。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ct_PsUtilNs -> ct_PsUtilNs。
