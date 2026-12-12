# DDR — Result 行批 1

> S0.5-02 W1；lib/core/Result.h.ct，17 项。

## Result

类型：Result
文件：lib/core/Result.h.ct
分类：value
责任：Result 位于 lib/core/Result.h.ct；字段：int ok, T value, E err；实例方法 1、static 1。
不变量：3 个字段在 Result 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Result。
生命周期：随 Result；会话/行按入口或池管理。
依赖及注入：由 Result 注入；不反向拥有上游宿主。
对外接口：is_ok,is_err,unwrap_or,unwrap_err_or,unwrap,unwrap_err,set_ok,set_err,release,retain。
变化点：保持 value；写者收回 Result；view 只读。
模式：value（单元数据）。
为什么是它：Result 的职责单一，放在 Result 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Result。
结构后果：字段保持：int ok; T value; E err。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Result -> Result。
