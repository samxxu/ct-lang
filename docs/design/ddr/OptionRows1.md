# DDR — Option 行批 1

> S0.5-02 W1；lib/core/Option.h.ct，17 项。

## Option

类型：Option
文件：lib/core/Option.h.ct
分类：value
责任：Option 位于 lib/core/Option.h.ct；字段：int has, T value；实例方法 1、static 1。
不变量：2 个字段在 Option 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Option。
生命周期：随 Option；会话/行按入口或池管理。
依赖及注入：由 Option 注入；不反向拥有上游宿主。
对外接口：is_some,is_none,unwrap_or,unwrap,set,clear,release,retain。
变化点：保持 value；写者收回 Option；view 只读。
模式：value（单元数据）。
为什么是它：Option 的职责单一，放在 Option 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Option。
结构后果：字段保持：int has; T value。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Option -> Option。
