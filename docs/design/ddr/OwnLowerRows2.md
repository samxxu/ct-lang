# DDR — Ownership/Lower 行批 2

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## OwnBlock

类型：OwnBlock
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnBlock 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_block_push_kind;sb_block_push_pending;sb_block_leave;sb_block_leave_plain;sb_loop_pending;sb_switch_pending;sb_branch_hold_next;sb_branch_hold;sb_ltype_row;sb_container_glue_body。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnBlock 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnBlock -> OwnBlock。

## OwnClass

类型：OwnClass
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnClass 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 OwnClass 注入；不反向拥有 Symbols/TModule。
对外接口：own_ret_place_decide;sb_snap_find。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnClass 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnClass。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnClass -> OwnClass。

## OwnFind

类型：OwnFind
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnFind 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_lfind;sb_find;sb_is_place。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnFind 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnFind -> OwnFind。

## OwnHost

类型：OwnHost
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：object
责任：OwnHost 位于 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct；字段：void * ctx, struct Arena * arena, struct Symbols * sym 等 26 字段。
不变量：26 个字段由 Emitter 方法写；外部只读。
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
C 名映射：OwnHost -> OwnHost。

## OwnPlanner

类型：OwnPlanner
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：object
责任：OwnPlanner 位于 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct；字段：void * rows, struct OwnHost * host, int decision 等 4 字段。
不变量：4 个字段由 OwnPlanner 方法写；外部只读。
状态归属：OwnPlanner；进程期唯一实例由既有 `OwnPlanner::get()` 内 function-local `static struct OwnPlanner own_planner_session` 持有（SH-209 DG-09 阶段 II 第二十二片），文件作用域无 `g_own`。
生命周期：随 OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_expr_is_zero, sb_expr_type_text, sb_ret_place_unsafe, sb_rhs_fresh, sb_rhs_place, adt_owns, adt_own_kind, own_decide, own_move_index。
变化点：保持 object；写者收回 OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnPlanner 的职责单一，放在 OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：字段保持：void * rows; struct OwnHost * host; int decision; int ret_move。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnPlanner -> OwnPlanner。

## OwnRet

类型：OwnRet
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnRet 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：sb_ret_move;sb_field_merge;sb_field_loop_unsafe;sb_field_mark;sb_field_state;sb_field_if_merge;sb_jump_base;sb_jump_release;sb_ret_mentions;sb_ret_release。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：OwnRet 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRet -> OwnRet。

## OwnRows

类型：OwnRows
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnRows 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有字段状态；`StrRetain` 行表由 `OwnRows::own_obj()` 内 function-local `static` 持有，`own_obj()` 经 `OwnPlanner::get()` 取 planner 并把其地址写入 `o->rows`（SH-209 DG-09 阶段 II）。
生命周期：无自有字段；`StrRetain` 实例随 `own_obj()` 内的 function-local static 进程期存活。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：get。
变化点：保持 object；写者收回 OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRows 的职责单一，放在 OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRows -> OwnRows。

## OwnRowsPush

类型：OwnRowsPush
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：namespace
责任：OwnRowsPush 是 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：get。
变化点：保持 object；写者收回 OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRowsPush 的职责单一，放在 OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRowsPush -> OwnRowsPush。

## SH-209 DG-09 阶段 II 迁移记录：OwnPlanner（2026-12-29）

- `static struct OwnPlanner g_own;`（原文件级 L269）删除；既有 `OwnPlanner::get()` 内改为 function-local `static struct OwnPlanner own_planner_session;` 并 `return &own_planner_session;`。`get()` 名/签名/可见性（`pub static`）不变；未新增 `get()`/类型/字段/方法/`char *`/goto，无 D-116 形态。
- `OwnRows::own_obj()` 改为经 `OwnPlanner::get()` 取实例：`struct OwnPlanner *o = OwnPlanner::get(); if (!o->rows) o->rows = &own_rows_session; return o;`；第二十一片的 `static struct StrRetain own_rows_session;` 原样保留，`own_obj()`/`own_state()` 签名与调用面不变。
- `OwnPlanner` 带 `impl OwnRec for OwnPlanner`（7 个实例方法）；函数局部 static 的 vptr 初始化沿用既有 `emit_vptr_stmts` 路径（与 `EmitBoundary.c` 的 `entry`、`StmtMatch.c` 的 `match_host` 等前例一致）。
- 数字：`--class a` = 0；`--class b` 109 → 108（baseline 130，ratchet ok）；`ns_stateful_types` = 15（不变）；`--register` rows=108 scan=108 diff=0。本单元不再有任何可变文件作用域数据。
- 台账：`oo-type-spec.tsv` 的 OwnPlanner / OwnRows / StrRetain / sb_* 行改记持有槽；DDR OwnLowerRows1.md 追加第二十二片说明；`source-audit-baseline.tsv` 该文件 H3 相应下降（only-down）；`p88_metrics.md` 追加 live 校准；阶段 II 卡与 backlog 同步。
