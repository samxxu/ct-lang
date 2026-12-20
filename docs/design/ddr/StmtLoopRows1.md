# DDR — StmtLoop 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct，17 项。

## StmtLoopHost

类型：StmtLoopHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct
分类：object
责任：StmtLoop 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtLoop.type.ct；字段：struct Stmt * e, int loop_depth, int foreach_depth。
不变量：3 个字段由 StmtLoop 方法写；外部只读。
状态归属：StmtLoop。
生命周期：随 StmtLoop；会话/行按入口或池管理。
依赖及注入：由 StmtLoop 注入；不反向拥有上游宿主。
对外接口：loop_ahead, parse_loop, foreach_ahead, parse_foreach, range_init_ahead, parse_range_init。
变化点：保持 object；写者收回 StmtLoop；view 只读。
模式：object（单元数据）。
为什么是它：StmtLoop 的职责单一，放在 StmtLoop 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtLoop。
结构后果：字段保持：struct Stmt * e; int loop_depth; int foreach_depth。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtLoopHost -> StmtLoopHost。
