# DDR — Arena 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/Arena.h.ct，17 项。

## Arena

类型：Arena
文件：selfhost/ct-ast/ast/Arena.h.ct
分类：object
责任：Arena 位于 selfhost/ct-ast/ast/Arena.h.ct；字段：struct Node *nodes, int nnode, int nodecap；实例方法 16、static 1。
不变量：3 个字段在 Arena 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Arena。
生命周期：随 Arena；会话/行按入口或池管理。
依赖及注入：由 Arena 注入；不反向拥有上游宿主。
对外接口：grow_nodes, make_node, mem2_add_arg, mem2_add_call, mem2_container_method, mem2_finish_unit, mem2_fn_params, mem2_lhs_escapes, mem2_mark_direct, mem2_param_index, mem2_param_node, mem2_receiver_is_container …。
变化点：保持 object；写者收回 Arena；view 只读。
模式：object（单元数据）。
为什么是它：Arena 的职责单一，放在 Arena 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Arena。
结构后果：字段保持：struct Node *nodes; int nnode; int nodecap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Arena -> Arena。

## Node

类型：Node
文件：selfhost/ct-ast/ast/Arena.h.ct
分类：row
责任：Node 位于 selfhost/ct-ast/ast/Arena.h.ct；字段：int kind, int a, int b 等 16 字段；实例方法 0、static 0。
不变量：16 个字段在 Arena 生命周期内一致；只读视图/宿主写；写者唯一。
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
