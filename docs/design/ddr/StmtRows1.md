# DDR — Stmt 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Stmt.h.ct，17 项。

## ct_StmtAggNs

类型：ct_StmtAggNs
文件：selfhost/ct-ast/grammar/Stmt.h.ct
分类：namespace
责任：StmtAggNs 是 selfhost/ct-ast/grammar/Stmt.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 StmtAggNs 提供。
不变量：不持有状态；不复制 StmtAggNs 的字段；只做纯转发或名称锚点。
状态归属：StmtAggNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 StmtAggNs 注入；不反向拥有上游宿主。
对外接口：agg_span_end。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：StmtAggNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAggNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtAggNs -> ct_StmtAggNs。
