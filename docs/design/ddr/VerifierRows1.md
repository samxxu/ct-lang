# DDR — Verifier 行批 1

> S0.5-02 W1；selfhost/ct-ast/tir/Verifier.h.ct，17 项。

## Verifier

类型：Verifier
文件：selfhost/ct-ast/tir/Verifier.h.ct
分类：namespace
责任：Verifier 位于 selfhost/ct-ast/tir/Verifier.h.ct；字段：int errors, int quiet；实例方法 1、static 1。
不变量：2 个字段在 Verifier 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Verifier。
生命周期：随 Verifier；会话/行按入口或池管理。
依赖及注入：由 Verifier 注入；不反向拥有上游宿主。
对外接口：set_quiet,error_count,run,fail,decl_kind,check_types,check_value_class,check_targets,check_instances。
变化点：保持 namespace；写者收回 Verifier；view 只读。
模式：namespace（单元数据）。
为什么是它：Verifier 的职责单一，放在 Verifier 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Verifier。
结构后果：字段保持：int errors; int quiet。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Verifier -> Verifier。
