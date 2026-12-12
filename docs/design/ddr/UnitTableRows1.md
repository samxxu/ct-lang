# DDR — UnitTable 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/UnitTable.h.ct，17 项。

## UnitTable

类型：UnitTable
文件：selfhost/ct-ast/program/UnitTable.h.ct
分类：row
责任：UnitTable 位于 selfhost/ct-ast/program/UnitTable.h.ct；字段：struct Unit *units, int nunits, int unitcap；实例方法 0、static 0。
不变量：3 个字段在 Program 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Program。
生命周期：随 Program；会话/行按入口或池管理。
依赖及注入：由 Program 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Program；view 只读。
模式：row（单元数据）。
为什么是它：UnitTable 的职责单一，放在 Program 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Program。
结构后果：字段保持：struct Unit *units; int nunits; int unitcap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：UnitTable -> UnitTable。
