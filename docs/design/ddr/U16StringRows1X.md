# DDR — U16String 行批 1

> S0.5-02 W1；lib/core/utf16/U16Str.h.ct,lib/core/utf16/U16String.h.ct，17 项。

## U16Str

类型：U16Str
文件：lib/core/utf16/U16Str.h.ct,lib/core/utf16/U16String.h.ct
分类：other
责任：U16Str 位于 lib/core/utf16/U16Str.h.ct,lib/core/utf16/U16String.h.ct；字段：uint16_t *ptr, int len；实例方法 1、static 0。
不变量：2 个字段在 U16Str 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：U16Str。
生命周期：随 U16Str；会话/行按入口或池管理。
依赖及注入：由 U16Str 注入；不反向拥有上游宿主。
对外接口：len,char_code_at,char_at,get,at,code_point_at,to_string,to_utf8。
变化点：保持 other；写者收回 U16Str；view 只读。
模式：other（单元数据）。
为什么是它：U16Str 的职责单一，放在 U16Str 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 U16Str。
结构后果：字段保持：uint16_t *ptr; int len。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：U16Str -> U16Str。
