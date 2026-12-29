# DDR — StmtLoop 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct，17 项。

> DG-09 阶段 II 第九片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct StmtLoopHost g_stmt_loop;` 已删除（含相关 R3-3 注释）；唯一实例由既有
> `StmtLoopNs::host()` 内 function-local `static struct StmtLoopHost`
> 持有（函数作用域，不计入 (a)/(b)；D-117 形态优先）。`host()` 的
> 名称、签名和可见性保持不变，`Stmt.h.ct:4407` 的跨单元调用面不变；未新增
> 类型/字段/方法，3 个字段与 6 个实例方法不变；(b) 122 → 121，
> 且 `StmtLoopNs` 不再触及文件级可变名，`ns_stateful_types` 21 → 20。

## StmtLoopHost

类型：StmtLoopHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct
分类：object
责任：StmtLoop 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct；字段：struct Stmt * e, int loop_depth, int foreach_depth。
不变量：3 个字段由 StmtLoop 方法写；外部只读。
状态归属：StmtLoop。
生命周期：进程期单例（`StmtLoopNs::host()` 内 function-local static）；随宿主调用经 `host()` 取得。
依赖及注入：由 StmtLoop 注入；不反向拥有上游宿主。
对外接口：loop_ahead, parse_loop, foreach_ahead, parse_foreach, range_init_ahead, parse_range_init。
变化点：保持 object；写者收回 StmtLoop；view 只读。
模式：object（单元数据）。
为什么是它：StmtLoop 的职责单一，放在 StmtLoop 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtLoop。
结构后果：字段保持：struct Stmt * e; int loop_depth; int foreach_depth；唯一实例从文件作用域移入 `StmtLoopNs::host()` 的 function-local static，不新增文件作用域持有槽。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtLoopHost -> StmtLoopHost。
