# DDR — SourceFile 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/SourceFile.h.ct，17 项。

## SourceFile

类型：SourceFile
文件：selfhost/ct-ast/source/SourceFile.h.ct
分类：object
责任：SourceFile 位于 selfhost/ct-ast/source/SourceFile.h.ct；字段：const char *path, const char *text, int len 等 4 字段；实例方法 6、static 0。
不变量：4 个字段在 SourceFile 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：SourceFile。
生命周期：随 SourceFile；会话/行按入口或池管理。
依赖及注入：由 SourceFile 注入；不反向拥有上游宿主。
对外接口：new, offset, pos, release, slice, span。
变化点：保持 object；写者收回 SourceFile；view 只读。
模式：object（单元数据）。
为什么是它：SourceFile 的职责单一，放在 SourceFile 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 SourceFile。
结构后果：字段保持：const char *path; const char *text; int len; struct LineIndex lines。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：SourceFile -> SourceFile。
