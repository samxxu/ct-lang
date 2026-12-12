# DDR — U16String 行批 1

> S0.5-02 W1；lib/core/utf16/U16String.h.ct，17 项。

## U16String

类型：U16String
文件：lib/core/utf16/U16String.h.ct
分类：namespace
责任：U16String 是 U16String 的namespace，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 U16String 下有效 id；写者唯一。
状态归属：U16String。
生命周期：随 U16String；会话/行按入口或池管理。
依赖及注入：由 U16String 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 U16String 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 U16String；view 只读。
模式：namespace（单元数据）。
为什么是它：U16String 的职责单一，放在 U16String 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 U16String。
结构后果：字段保持：uint16_t *ptr; int len。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：U16String -> U16String。
