# DDR — LineIndex 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/LineIndex.h.ct，17 项。

## LineIndex

类型：LineIndex
文件：selfhost/ct-ast/source/LineIndex.h.ct
分类：object
责任：LineIndex 位于 selfhost/ct-ast/source/LineIndex.h.ct；字段：int *starts, int count, int cap 等 4 字段；实例方法 6、static 0。
不变量：4 个字段在 LineIndex 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LineIndex。
生命周期：随 LineIndex；会话/行按入口或池管理。
依赖及注入：由 LineIndex 注入；不反向拥有上游宿主。
对外接口：build, dispose, init, offset, pos, push。
变化点：保持 object；写者收回 LineIndex；view 只读。
模式：object（单元数据）。
为什么是它：LineIndex 的职责单一，放在 LineIndex 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LineIndex。
结构后果：字段保持：int *starts; int count; int cap; int len。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LineIndex -> LineIndex。
