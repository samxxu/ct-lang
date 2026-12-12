# DDR — Memory 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/Memory.h.ct，17 项。

## Memory

类型：Memory
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：object
责任：Memory 位于 selfhost/ct-ast/semantics/Memory.h.ct；字段：struct Arena * arena, struct Symbols * sym, const char * path 等 7 字段；实例方法 1、static 1。
不变量：7 个字段在 Memory 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Memory。
生命周期：随 Memory；会话/行按入口或池管理。
依赖及注入：由 Memory 注入；不反向拥有上游宿主。
对外接口：expr_alloc,ret_same_struct,own_reserve,mark_owned,path,set_path,arena,set_arena,sym,set_sym,in_builtin_layer,set_in_builtin_layer,own_decl,set_own_decl,nowner,set_nowner,own_kind,set_own_kind,own_var,set_own_var,own_base,set_own_base,leak_active,set_leak_active,leak_frame,set_leak_frame,leak_impl,set_leak_impl,ret_owned,set_ret_owned,own_factory_ok,expr_mentions,expr_returns,leak_decl,leak_scope,leak_assign,leak_return,leak_delete,warn_leak,fail,last_error,in_layer_file。
变化点：保持 object；写者收回 Memory；view 只读。
模式：object（单元数据）。
为什么是它：Memory 的职责单一，放在 Memory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Memory。
结构后果：字段保持：struct Arena * arena; struct Symbols * sym; const char * path; int in_builtin_layer; struct ct_OwnTable own; struct ct_LeakState leak; const char * errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Memory -> Memory。

## ct_LeakState

类型：ct_LeakState
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：row
责任：LeakState 位于 selfhost/ct-ast/semantics/Memory.h.ct；字段：int active, int frame, int impl 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 Memory 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_LeakState -> ct_LeakState。

## ct_OwnTable

类型：ct_OwnTable
文件：selfhost/ct-ast/semantics/Memory.h.ct
分类：row
责任：OwnTable 位于 selfhost/ct-ast/semantics/Memory.h.ct；字段：int own_decl[4096], int nowner, int own_kind[4096] 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 Memory 生命周期内一致；计数/容量成对；写者唯一。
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
C 名映射：ct_OwnTable -> ct_OwnTable。
