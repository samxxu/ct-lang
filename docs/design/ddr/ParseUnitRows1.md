# DDR — ParseUnit 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ParseUnit.h.ct，17 项。

## ct_ParseUnitOpts

类型：ct_ParseUnitOpts
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：row
责任：ParseUnitOpts 位于 selfhost/ct-ast/grammar/ParseUnit.h.ct；字段：int unit, int c_strict, const char *path；实例方法 0、static 0。
不变量：3 个字段在 PuFail 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：PuFail。
生命周期：随 PuFail；会话/行按入口或池管理。
依赖及注入：由 PuFail 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PuFail；view 只读。
模式：row（单元数据）。
为什么是它：ParseUnitOpts 的职责单一，放在 PuFail 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PuFail。
结构后果：字段保持：int unit; int c_strict; const char *path。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ParseUnitOpts -> ct_ParseUnitOpts。
