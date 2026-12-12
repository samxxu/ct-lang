# DDR — Ownership/Lower 行批 1

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## FldSnap

类型：FldSnap
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：FldSnap 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：int n, const char *path[128], int owner[128] 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：FldSnap 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：int n; const char *path[128]; int owner[128]; int defined[128]。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：FldSnap -> FldSnap。

## LowerCursor

类型：LowerCursor
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerCursor 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：FILE *out, struct TModule *m, struct LModule *l 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerCursor 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：FILE *out; struct TModule *m; struct LModule *l; int unit; int file; int func; int ret_type; int root。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerCursor -> LowerCursor。

## LowerFlags

类型：LowerFlags
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerFlags 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int aborted, int drop_seen, int hard 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerFlags 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int aborted; int drop_seen; int hard; int tmp_delta; int func_scope; int func_has_self; int no_bodies; int stmt_is_last。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerFlags -> LowerFlags。

## LowerHooks

类型：LowerHooks
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerHooks 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int (*cb_expr)(struct LowerSession *, int), int (*cb_block_stmt)(struct LowerSession *, int, int, int), int (*cb_match_arm)(struct LowerSession *, int, int, int, int, int, int)；实例方法 0、static 0。
不变量：3 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerHooks 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int (*cb_expr)(struct LowerSession *, int); int (*cb_block_stmt)(struct LowerSession *, int, int, int); int (*cb_match_arm)(struct LowerSession *, int, int, int, int, int, int)。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerHooks -> LowerHooks。

## LowerLoops

类型：LowerLoops
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerLoops 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int *loops, int nloops, int loopcap 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LowerSession 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerLoops 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int *loops; int nloops; int loopcap; int *breaks; int nbreaks; int breakcap。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerLoops -> LowerLoops。

## LowerTables

类型：LowerTables
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerTables 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：struct ct_hoist_ref_table *hrefs, struct ct_hoist_slot_table *hoist, struct ct_into_table *into 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerTables 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：struct ct_hoist_ref_table *hrefs; struct ct_hoist_slot_table *hoist; struct ct_into_table *into; struct ct_own_table *own; struct ct_param_table *params; struct ct_closure_table *closure。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerTables -> LowerTables。

## LowerWalk

类型：LowerWalk
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：LowerWalk 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int hoist_temps, int tmp_start_temps, int bypass_te 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：LowerWalk 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int hoist_temps; int tmp_start_temps; int bypass_te; int hoist_block; int expr_depth; int hoist_depth。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：LowerWalk -> LowerWalk。

## StrRetain

类型：StrRetain
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：StrRetain 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：Vec<struct sb_live_row> live, Vec<struct sb_block_row> blocks, Vec<struct sb_field_row> fields 等 11 字段；实例方法 0、static 0。
不变量：11 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner (g_own owner per shared-state.tsv; g_own_rows is the rows payload bound into g_own.rows, not a second owner)；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner (g_own owner per shared-state.tsv; g_own_rows is the rows payload bound into g_own.rows, not a second owner) 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner (g_own owner per shared-state.tsv; g_own_rows is the rows payload bound into g_own.rows, not a second owner)；view 只读。
模式：row（所有权/降级数据）。
为什么是它：StrRetain 的职责单一，放在 ct_OwnPlanner (g_own owner per shared-state.tsv; g_own_rows is the rows payload bound into g_own.rows, not a second owner) 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner (g_own owner per shared-state.tsv; g_own_rows is the rows payload bound into g_own.rows, not a second owner)。
结构后果：字段保持：Vec<struct sb_live_row> live; Vec<struct sb_block_row> blocks; Vec<struct sb_field_row> fields; Vec<struct sb_local_row> locals; int pending; int loop_pending; int switch_pending; int branch_hold; int hitparam; const char *method; const char *recv。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：StrRetain -> StrRetain。
