# DDR — PrecedenceChain 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/PrecedenceChain.h.ct，17 项。

## PrecedenceChain

类型：PrecedenceChain
文件：selfhost/ct-ast/grammar/PrecedenceChain.h.ct
分类：row
责任：PrecedenceChain 位于 selfhost/ct-ast/grammar/PrecedenceChain.h.ct；字段：int depth, int max；实例方法 0、static 0。
不变量：2 个字段在 Expr 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Expr。
生命周期：随 Expr；会话/行按入口或池管理。
依赖及注入：由 Expr 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Expr；view 只读。
模式：row（单元数据）。
为什么是它：PrecedenceChain 的职责单一，放在 Expr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Expr。
结构后果：字段保持：int depth; int max。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PrecedenceChain -> PrecedenceChain。
