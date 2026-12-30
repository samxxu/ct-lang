# DDR — Parser/ParseSupport 行批 3

> S0.5-02 W1；grammar，17 项。

## PsOwnHooks

类型：PsOwnHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsOwnHooks 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*own_reserve)(void *env, int n), int (*mark_owned)(void *env, int n, int line) 等 12 字段。
不变量：12 个字段由 PsSem 方法写；外部只读。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsOwnHooks 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：void *env; int (*own_reserve)(void *env, int n); int (*mark_owned)(void *env, int n, int line); int (*own_decl)(void *env, int i); void (*set_own_decl)(void *env, int i, int v); int (*own_kind)(void *env, int i); void (*set_own_kind)(void *env, int i, int v); int (*own_var)(void *env, int i); void (*set_own_var)(void *env, int i, int v); int (*own_base)(void *env, int i); void (*set_own_base)(void *env, int i, int v); int (*nowner)(void *env)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsOwnHooks -> PsOwnHooks。

## PsOwnNs

类型：PsOwnNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsOwnNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：nowner; set_nowner; own_decl; set_own_decl; own_kind; set_own_kind; own_var; set_own_var; own_base; set_own_base; own_reserve; mark_owned。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PsOwnNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：0 字段（空结构体/占位）。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsOwnNs -> PsOwnNs。

## PsProbeNs

类型：PsProbeNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsProbeNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PsProbe g_psprobe;。
对外接口：in_builtin_layer, in_layer_file, fail, last_error, expr_mentions, expr_returns。
变化点：保持 namespace；写者收回 PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsProbe 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsProbeNs -> PsProbeNs。

## PsSem

类型：PsSem
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：object
责任：PsSem 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：struct PsOwnHooks *own, struct PsLeakHooks *leak, struct PsMemProbe *probe 等 5 字段。
不变量：5 个字段由 PsSem 方法写；外部只读。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：maybe_box, last_error, inst_method_ret_text, rewrite_init_text, clear_error, overload_count, overload_pos, overload_key_text, trait_slot_suffix。
变化点：保持 object；写者收回 PsSem；view 只读。
模式：object（解析期数据）。
为什么是它：PsSem 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：struct PsOwnHooks *own; struct PsLeakHooks *leak; struct PsMemProbe *probe; struct PsTyHooks *ty; struct PsTyExtra *extra。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsSem -> PsSem。

## PsTyExtra

类型：PsTyExtra
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyExtra 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*maybe_box)(void *env, int n, const char *trait, int addr), const char *(*last_error)(void *env) 等 10 字段。
不变量：10 个字段由 PsSem 方法写；外部只读，计数与容量成对。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyExtra 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：void *env; int (*maybe_box)(void *env, int n, const char *trait, int addr); const char *(*last_error)(void *env); const char *(*inst_method_ret_text)(void *env, const char *ibase, const char *fname); int (*rewrite_init_text)(void *env, const char *stype, const char *raw, char **out, int *ocap); void (*clear_error)(void *env); int (*overload_count)(void *env, int impl_node, const char *name); int (*overload_pos)(void *env, int impl_node, int m); const char *(*overload_key_text)(void *env, const char *type); const char *(*trait_slot_suffix)(void *env, int ti, int mi)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTyExtra -> PsTyExtra。

## PsTyHooks

类型：PsTyHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsTyHooks 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*expr_type_text)(void *env, int n, const char **out), int (*expr_type)(void *env, int n, char *out, int cap) 等 9 字段。
不变量：9 个字段由 PsSem 方法写；外部只读，计数与容量成对。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsTyHooks 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：void *env; int (*expr_type_text)(void *env, int n, const char **out); int (*expr_type)(void *env, int n, char *out, int cap); int (*expr_ctype)(void *env, int n, char *out, int cap); int (*expr_ctype_text)(void *env, int n, const char **out); int (*is_iface_type)(void *env, const char *type, char *tout, int tcap); int (*is_iface_type_text)(void *env, const char *type, const char **tout); int (*iface_ref_type)(void *env, const char *type, char *tout, int tcap, int *is_ptr); int (*iface_ref_type_text)(void *env, const char *type, const char **tout, int *is_ptr)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTyHooks -> PsTyHooks。

## PsTyNs

类型：PsTyNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsTyNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PsTy g_psty;。
对外接口：expr_type_text, expr_type, expr_ctype, expr_ctype_text, is_iface_type, is_iface_type_text, iface_ref_type, iface_ref_type_text。
变化点：保持 namespace；写者收回 PsSem；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsTy 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsTyNs -> PsTyNs。

## PsUtilNs

类型：PsUtilNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsUtilNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PsUtil g_psutil;。
对外接口：path, set_path, name_c_reserved, opaque_type_base。
变化点：保持 namespace；写者收回 PsUtil；view 只读。
模式：namespace（解析期数据）。
为什么是它：PsUtil 的职责单一，放在 PsUtil 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsUtil。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsUtilNs -> PsUtilNs。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`PsOwnHooks` 的 `g_own` / `PsTyHooks` 的 `g_ty` / `PsTyExtra` 的 `g_extra` → `PeEntry::bind()` 内 function-local `static`

`semantics/ParseEntry.h.ct` 的 `static struct PsOwnHooks g_own;`（原 L342）、`static struct PsTyHooks
g_ty;`（原 L345）、`static struct PsTyExtra g_extra;`（原 L346）已删除，改为 `PeEntry::bind()` 内
`static struct PsOwnHooks own_session;` / `static struct PsTyHooks ty_session;` / `static struct PsTyExtra
extra_session;`；`g_sem.own = &own_session;`（:409）、`g_sem.ty = &ty_session;`（:412）、`g_sem.extra =
&extra_session;`（:413）保持。三宿主字段/方法集不变（仍为 0 方法的纯回调表），无 get()/类型/字段/
方法新增。同名冲突提醒仍成立：本单元的 `g_own`（PsOwnHooks 表）与 `OwnershipPlanner.h.ct:268` /
`Stmt.h.ct:251` 的 `g_own` 是不同符号。`--class b` 79 → 74（本片 5 条捆绑），`--register` diff=0，
`ns_stateful_types` 15；seed 两段自举重签（144,500 行不变）；`tools/peentry_state_check.py` +
`test/ast/p209_peentry_state.sh` 覆三迁移点。
