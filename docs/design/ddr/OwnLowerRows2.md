# DDR — Ownership/Lower 行批 2

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## ct_OwnBlock

类型：ct_OwnBlock
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnBlock 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_OwnPlanner 提供。
不变量：不持有状态；不复制 ct_OwnPlanner 的字段；只做纯转发或名称锚点。
状态归属：ct_OwnPlanner。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_block_push_kind;sb_block_push_pending;sb_block_leave;sb_block_leave_plain;sb_loop_pending;sb_switch_pending;sb_branch_hold_next;sb_branch_hold;sb_ltype_row;sb_container_glue_body。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnBlock 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：保持 none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnBlock -> ct_OwnBlock。

## ct_OwnClass

类型：ct_OwnClass
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnClass 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 OwnClass 提供。
不变量：不持有状态；不复制 OwnClass 的字段；只做纯转发或名称锚点。
状态归属：OwnClass。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 OwnClass 注入；不反向拥有 Symbols/TModule。
对外接口：own_ret_place_decide;sb_snap_find。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnClass 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnClass。
结构后果：保持 none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnClass -> ct_OwnClass。

## ct_OwnFind

类型：ct_OwnFind
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnFind 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_OwnPlanner 提供。
不变量：不持有状态；不复制 ct_OwnPlanner 的字段；只做纯转发或名称锚点。
状态归属：ct_OwnPlanner。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_lfind;sb_find;sb_is_place。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnFind 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：保持 none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnFind -> ct_OwnFind。

## ct_OwnHost

类型：ct_OwnHost
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnHost 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：void * ctx, struct Arena * arena, struct Symbols * sym 等 26 字段；实例方法 12、static 0。
不变量：26 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Symbols/TModule。
对外接口：adt_own_kind, adt_owns, sb_emit_value_drop, sb_expr_is_zero, sb_expr_type_text, sb_has_value_drop, sb_ret_place_unsafe, sb_rhs_fresh, sb_rhs_place, sb_value_drop_from, sb_value_drop_mentions, sb_value_drop_suppress_place。
变化点：保持 object；写者收回 Emitter；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnHost 的职责单一，放在 Emitter 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void * ctx; struct Arena * arena; struct Symbols * sym; struct TypeCheck * ty; FILE ** out; int * ntmp; const char ** cur_ret; const char ** ginst; int * cbody; const char *** gtparam; const char *** gtarg; int * gtntparam; int (*emit_expr)(void *ctx, int n); int (*emit_indent)(void *ctx, int n); int (*emit_hoists)(void *ctx, int ind); int (*emit_type_name_dims)(void *ctx, const char *type, const char *name, const char *dims); int (*hoist_rvalue)(void *ctx, int n); int (*fail_from)(void *ctx, int n, const char *msg); int (*node_mentions)(void *ctx, int n, const char *name); const char *(*export_name)(const char *name); const char *(*prefix)(int kind); int (*text_place_p)(const char *e); int (*view_ret)(const char *t); int (*text_has_word)(const char *txt, const char *w); int (*life_needs_handle_guard)(const char *prefix); int (*is_builtin_box)(const char *name)。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnHost -> ct_OwnHost。

## ct_OwnPlanner

类型：ct_OwnPlanner
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnPlanner 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：void * rows, struct ct_OwnHost * host, int decision 等 4 字段；实例方法 9、static 1。
不变量：4 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_expr_is_zero, sb_expr_type_text, sb_ret_place_unsafe, sb_rhs_fresh, sb_rhs_place, adt_owns, adt_own_kind, own_decide, own_move_index。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnPlanner 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：void * rows; struct ct_OwnHost * host; int decision; int ret_move。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnPlanner -> ct_OwnPlanner。

## ct_OwnRet

类型：ct_OwnRet
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRet 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_OwnPlanner 提供。
不变量：不持有状态；不复制 ct_OwnPlanner 的字段；只做纯转发或名称锚点。
状态归属：ct_OwnPlanner。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_ret_move;sb_field_merge;sb_field_loop_unsafe;sb_field_mark;sb_field_state;sb_field_if_merge;sb_jump_base;sb_jump_release;sb_ret_mentions;sb_ret_release。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnRet 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：保持 none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnRet -> ct_OwnRet。

## ct_OwnRows

类型：ct_OwnRows
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRows 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：struct ct_OwnPlanner *owner；实例方法 12、static 1。
不变量：1 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：own_obj, own_state, sb_live_at, sb_block_at, sb_field_at, sb_local_at, sb_live_len, sb_block_len, sb_field_len, sb_local_len, sb_rows_clear, sb_fields_clear。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRows 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：struct ct_OwnPlanner *owner。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnRows -> ct_OwnRows。

## ct_OwnRowsPush

类型：ct_OwnRowsPush
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRowsPush 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：struct ct_OwnPlanner *owner；实例方法 11、static 1。
不变量：1 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_block_push_row, sb_live_truncate, sb_local_truncate, sb_block_pop, sb_field_truncate, sb_field_push, sb_live_push, sb_local_push, sb_field_find, sb_field_restore, sb_field_snap。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRowsPush 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：struct ct_OwnPlanner *owner。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnRowsPush -> ct_OwnRowsPush。
