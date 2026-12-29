# DDR — Memory 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/Memory.type.ct，17 项。

## Memory

类型：Memory
文件：selfhost/ct-ast/semantics/Memory.type.ct
分类：object
责任：Memory 位于 selfhost/ct-ast/semantics/Memory.type.ct；字段：struct Arena * arena, struct Symbols * sym, const char * path 等 7 字段。
不变量：7 个字段由 Memory 方法写；外部只读。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。唯一实例是 `Memory::get()` 内的
function-local `static struct Memory memory_session`（进程期，不计入 DG-09 (a)/(b)；
SH-209 DG-09 阶段 II 第十九片 2026-12-29，文件作用域 `g_memory` 已删除）。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：expr_alloc,ret_same_struct,own_reserve,mark_owned,path,set_path,arena,set_arena,sym,set_sym,in_builtin_layer,set_in_builtin_layer,own_decl,set_own_decl,nowner,set_nowner,own_kind,set_own_kind,own_var,set_own_var,own_base,set_own_base,leak_active,set_leak_active,leak_frame,set_leak_frame,leak_impl,set_leak_impl,ret_owned,set_ret_owned,own_factory_ok,expr_mentions,expr_returns,leak_decl,leak_scope,leak_assign,leak_return,leak_delete,warn_leak,fail,last_error,in_layer_file。
变化点：保持 object；写者收回 Memory；view 只读。
模式：object（单元数据）。
为什么是它：Memory 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 `Memory::get()` 内的 function-local static。
持有槽：`Memory::get()` 内 function-local static；唯一的 trait-impl vptr 静态初始化
（`MemoryOps` → `__semantics_memoryops_vptr`）仍由 emitter 的 `emit_vptr_stmts`
写进该函数局部 static 的初始化器，`--emit-c` 产物集/ABI 不变。
结构后果：字段保持：struct Arena * arena; struct Symbols * sym; const char * path; int in_builtin_layer; struct OwnTable own; struct LeakState leak; const char * errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
测试策略（本片）：check-ast 0 failed；`tools/memory_state_check.py` +
`test/ast/p209_memory_state.sh`（形态 / 审计事实 / dg09 a·b·register / 所有权·drop·
泄漏分析行为 `245_own_factory`、`246_own_null`、`247_own_try`、
`248_own_factory_cross`、`226_drop_order`、`244_cross_unit_drop`、
`63_own_return_field`、`202_borrow_owner_ok`、`p40_order_own`、
`l56_match_ownership`、`p82_config`、`p70_uninit`、`p70_definite`）。
C 名映射：Memory -> Memory。

## LeakState

类型：LeakState
文件：selfhost/ct-ast/semantics/Memory.type.ct
分类：row
责任：LeakState 位于 selfhost/ct-ast/semantics/Memory.type.ct；字段：int active, int frame, int impl 等 4 字段。
不变量：4 个字段由 Memory 方法写；外部只读。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Memory；view 只读。
模式：row（单元数据）。
为什么是它：LeakState 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：int active; int frame; int impl; int ret_owned。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LeakState -> LeakState。

## OwnTable

类型：OwnTable
文件：selfhost/ct-ast/semantics/Memory.type.ct
分类：row
责任：OwnTable 位于 selfhost/ct-ast/semantics/Memory.type.ct；字段：int own_decl[4096], int nowner, int own_kind[4096] 等 6 字段。
不变量：6 个字段由 Memory 方法写；外部只读，计数与容量成对。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Memory；view 只读。
模式：row（单元数据）。
为什么是它：OwnTable 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：int own_decl[4096]; int nowner; int own_kind[4096]; int own_var[4096]; int *own_base; int own_cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：OwnTable -> OwnTable。
