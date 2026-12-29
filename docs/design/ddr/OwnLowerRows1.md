# DDR — Ownership/Lower 行批 1

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## FldSnap

类型：FldSnap
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：row
责任：FldSnap 位于 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct；字段：int n, const char *path[128], int owner[128] 等 4 字段。
不变量：4 个字段由 OwnPlanner 方法写；外部只读。
状态归属：OwnPlanner。
生命周期：随 OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：FldSnap 的职责单一，放在 OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnPlanner。
结构后果：字段保持：int n; const char *path[128]; int owner[128]; int defined[128]。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：FldSnap -> FldSnap。

## LowerCursor

类型：LowerCursor
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerCursor 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：FILE *out, struct TModule *m, struct LModule *l 等 8 字段。
不变量：8 个字段由 LowerSession 方法写；外部只读。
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
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerFlags 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：int aborted, int drop_seen, int hard 等 8 字段。
不变量：8 个字段由 LowerSession 方法写；外部只读。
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
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerHooks 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：int (*cb_expr)(struct LowerSession *, int), int (*cb_block_stmt)(struct LowerSession *, int, int, int), int (*cb_match_arm)(struct LowerSession *, int, int, int, int, int, int)。
不变量：3 个字段由 LowerSession 方法写；外部只读。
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
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerLoops 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：int *loops, int nloops, int loopcap 等 6 字段。
不变量：6 个字段由 LowerSession 方法写；外部只读，计数与容量成对。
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
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerTables 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：struct ct_hoist_ref_table *hrefs, struct ct_hoist_slot_table *hoist, struct ct_into_table *into 等 6 字段。
不变量：6 个字段由 LowerSession 方法写；外部只读。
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
文件：selfhost/ct-ast/lir/LowerSession.type.ct
分类：row
责任：LowerWalk 位于 selfhost/ct-ast/lir/LowerSession.type.ct；字段：int hoist_temps, int tmp_start_temps, int bypass_te 等 6 字段。
不变量：6 个字段由 LowerSession 方法写；外部只读。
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
文件：selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
分类：row
责任：StrRetain 位于 selfhost/ct-ast/semantics/OwnershipPlanner.type.ct；字段：Vec<struct sb_live_row> live, Vec<struct sb_block_row> blocks, Vec<struct sb_field_row> fields 等 11 字段。
不变量：11 个字段由 OwnPlanner 方法写；外部只读。进程期单例由既有 `OwnRows::own_obj()` 内 function-local `static struct StrRetain` 持有（SH-209 DG-09 阶段 II），文件作用域无持有槽。
状态归属：OwnPlanner（经 `OwnPlanner::get()->rows` 绑定；`OwnPlanner` 实例自身已由 `OwnPlanner::get()` 内的 function-local `static` 持有，文件作用域无 `g_own`）。
生命周期：进程期；first-call 初始化，随 `OwnRows::own_obj()` 内的 function-local static；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：StrRetain 的职责单一，放在 OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 `OwnRows::own_obj()` 内的 function-local static。
结构后果：字段保持：Vec<struct sb_live_row> live; Vec<struct sb_block_row> blocks; Vec<struct sb_field_row> fields; Vec<struct sb_local_row> locals; int pending; int loop_pending; int switch_pending; int branch_hold; int hitparam; const char *method; const char *recv。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
测试策略（本片）：check-ast 0 failed；`tools/ownrows_state_check.py` +
`test/ast/p209_ownrows_state.sh`（形态 / 审计事实 / dg09 a·b·register / 所有权·drop·借用·泄漏分析行为）。
C 名映射：StrRetain -> StrRetain。

## SH-209 DG-09 阶段 II 迁移记录（2026-12-29）

- `static struct StrRetain g_own_rows;`（原文件级 L135）删除；既有 `OwnRows::own_obj()` 内改为 function-local `static struct StrRetain own_rows_session;`，并在 `if (!g_own.rows)` 分支把 `own_rows_session` 的地址写入 `g_own.rows`。`own_obj()` 名/签名/可见性与 `own_state()` 调用面不变，未新增 `get()`/类型/字段/方法/`char *`/goto，无 D-116 形态。
- 同单元另一条 (b) `static struct OwnPlanner g_own;`（L271 → L269）当时明确保留、不在本片范围。第二十二片已把它删除并收进既有 `OwnPlanner::get()` 的 function-local `static struct OwnPlanner own_planner_session`；`OwnRows::own_obj()` 改为经 `OwnPlanner::get()` 取实例，本片的 `own_rows_session` function-local static 原样保留。`g_own` 现已不存在。
- 数字：`--class a` = 0；`--class b` 110 → 109（baseline 130，ratchet ok）；`ns_stateful_types` = 15（该单元未计入零字段 `*Ns`；`g_own` 保留）；`--register` rows=109 scan=109 diff=0。
- 第二十二片之后：`--class b` 109 → 108；`--register` rows=108 scan=108 diff=0；本单元不再有任何可变文件作用域数据（仅剩两张 const 表），`ns_stateful_types` 仍 15。
- 台账：`docs/design/oo-global-owners.tsv` 删 `g_own_rows` 行；`docs/design/oo-type-spec.tsv` 的 StrRetain / OwnRows / OwnPlanner / sb_* 行改记持有槽；`tools/gates/source-audit-baseline.tsv` 相应下降（only-down）。
