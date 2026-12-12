# DDR — String 行批 1

> S0.5-02 W1；lib/core/Str.h.ct,lib/core/String.h.ct，17 项。

## Str

类型：Str
文件：lib/core/Str.h.ct,lib/core/String.h.ct
分类：value
责任：Str 是 String 的value，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Str 下有效 id；写者唯一。
状态归属：Str。
生命周期：随 Str；会话/行按入口或池管理。
依赖及注入：由 Str 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Str 方法；无新 get/singleton。
变化点：保持 value；写者收回 Str；view 只读。
模式：value（单元数据）。
为什么是它：Str 的职责单一，放在 Str 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Str。
结构后果：字段保持：const char *ptr; int len。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Str -> Str。
