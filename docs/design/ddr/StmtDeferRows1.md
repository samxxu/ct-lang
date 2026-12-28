# DDR — StmtDefer 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtDefer.type.ct，17 项。

> DG-09 阶段 II 第六片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct StmtDefer g_stmt_defer;` 已删除；唯一实例由既有
> `StmtDeferNs::host()` 内 function-local `static struct StmtDefer`
> 持有（函数作用域，不计入 (a)/(b)；D-117 形态优先）。`host()` 的
> 名称、签名和可见性保持不变，`Stmt.h.ct` 的跨单元调用面不变；未新增
> 类型/字段/方法，11 个字段与 13 个实例方法不变；(b) 125 → 124，
> 且 `StmtDeferNs` 不再触及文件级可变名，`ns_stateful_types` 24 → 23。

## StmtDefer

类型：StmtDefer
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtDefer.type.ct
分类：object
责任：StmtDefer 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtDefer.type.ct；字段：struct Stmt * e, int in_defer, int in_errdefer 等 11 字段。
不变量：11 个字段由 StmtDefer 方法写；外部只读。
状态归属：StmtDefer。
生命周期：进程期单例（`StmtDeferNs::host()` 内 function-local static）；随宿主调用经 `host()` 取得。
依赖及注入：由 StmtDefer 注入；不反向拥有上游宿主。
对外接口：defer_ahead, err_ahead, errdefer_ahead, errdefer_own_refs, parse_trailing_defer, trailing_alias, defer_add, defer_active_depth, defer_mark_block, defer_run_node, defer_prepend, try_attach …。
变化点：保持 object；写者收回 StmtDefer；view 只读。
模式：object（单元数据）。
为什么是它：StmtDefer 的职责单一，放在 StmtDefer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtDefer。
结构后果：字段保持：struct Stmt * e; int in_defer; int in_errdefer; int ndefer_blocks; int defer_head[256]; int defer_tail[256]; int defer_ids[257]; int defer_block_err[256]; int ndefer_next_id; int defer_break_base[256]; int defer_cont_base[256]；唯一实例从文件作用域移入 `StmtDeferNs::host()` 的 function-local static，不新增文件作用域持有槽。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtDefer -> StmtDefer。
