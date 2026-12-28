# DDR — Arena 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/Arena.type.ct，17 项。
> DG-09 阶段 II 第四片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct Arena g_arena;` 已删除；唯一实例由既有
> `Arena::get()` 内 function-local `static struct Arena` 持有
> （函数作用域，不计入 (a)/(b)；D-117 形态优先）。`get()` 的名/签名与
> 跨单元调用面不变；未新增类型/字段/方法，3 个字段与 5 个实例方法不变；
> `(b)` 127 → 126。

## Arena

类型：Arena
文件：selfhost/ct-ast/ast/Arena.type.ct
分类：object
责任：Arena 位于 selfhost/ct-ast/ast/Arena.type.ct；字段：struct Node *nodes, int nnode, int nodecap。
不变量：3 个字段由 Arena 方法写；外部只读，计数与容量成对。
状态归属：Arena；唯一实例由 Arena::get() 内 function-local static 持有。
生命周期：进程期单例（`Arena::get()` 内 function-local static）。
依赖及注入：main.ct / ParseUnit.h.ct / TBuilder.type.ct 等经既有 `Arena::get()` 取得同一实例；不反向拥有上游宿主。
对外接口：grow_nodes, make_node, mem2_add_arg, mem2_add_call, mem2_container_method, mem2_finish_unit, mem2_fn_params, mem2_lhs_escapes, mem2_mark_direct, mem2_param_index, mem2_param_node, mem2_receiver_is_container …。
变化点：保持 object；不新增文件作用域持有槽；不新增 `get()`/方法；不把 static 方法改为经实例句柄调用（D-116）。
模式：object（session，get() 内 function-local static）。
为什么是它：Arena 的职责单一，放在 Arena 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不新增额外 singleton/持有槽；该单元无其他文件级数据需要迁移。
结构后果：字段保持：struct Node *nodes; int nnode; int nodecap；唯一实例从文件作用域移入 `Arena::get()` 的 function-local static。
测试策略：`tools/arena_state_check.py`；`test/ast/p209_arena_state.sh`；check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Arena -> Arena。

## Node

类型：Node
文件：selfhost/ct-ast/ast/Arena.type.ct
分类：row
责任：Node 位于 selfhost/ct-ast/ast/Arena.type.ct；字段：int kind, int a, int b 等 16 字段。
不变量：16 个字段由 Arena 方法写；外部只读。
状态归属：Arena。
生命周期：随 Arena；会话/行按入口或池管理。
依赖及注入：由 Arena 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Arena；view 只读。
模式：row（单元数据）。
为什么是它：Node 的职责单一，放在 Arena 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Arena。
结构后果：字段保持：int kind; int a; int b; int c; int d; int next; int aux; int line; long num; int attr; const char * text; const char * text2; const char * text3; const char * text4; const char * suffix; int sflags。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Node -> Node。
