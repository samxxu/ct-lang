# DDR — StdTable 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StdTable.h.ct，17 项。

## StdRow

类型：StdRow
文件：selfhost/ct-ast/grammar/StdTable.h.ct
分类：row
责任：StdRow 位于 selfhost/ct-ast/grammar/StdTable.h.ct；字段：const char *name, const char *header；实例方法 0、static 0。
不变量：2 个字段在 StdTable 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：StdTable。
生命周期：随 StdTable；会话/行按入口或池管理。
依赖及注入：由 StdTable 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 StdTable；view 只读。
模式：row（单元数据）。
为什么是它：StdRow 的职责单一，放在 StdTable 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StdTable。
结构后果：字段保持：const char *name; const char *header。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StdRow -> StdRow。

## StdTable

类型：StdTable
文件：selfhost/ct-ast/grammar/StdTable.h.ct
分类：row
责任：StdTable 是 selfhost/ct-ast/grammar/StdTable.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 StdTable 提供。
不变量：不持有状态；不复制 StdTable 的字段；只做纯转发或名称锚点。
状态归属：StdTable。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 StdTable 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：StdTable 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StdTable。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StdTable -> StdTable。
