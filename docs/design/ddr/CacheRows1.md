# DDR — Cache 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/Cache.h.ct，17 项。

## Cache

类型：Cache
文件：selfhost/ct-ast/build/Cache.h.ct
分类：value
责任：Cache 位于 selfhost/ct-ast/build/Cache.h.ct；字段：const char * version；实例方法 6、static 1。
不变量：1 个字段在 Cache 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Cache。
生命周期：随 Cache；会话/行按入口或池管理。
依赖及注入：由 Cache 注入；不反向拥有上游宿主。
对外接口：digest, key, paths, hit, store, file_digest。
变化点：保持 value；写者收回 Cache；view 只读。
模式：value（单元数据）。
为什么是它：Cache 的职责单一，放在 Cache 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Cache。
结构后果：字段保持：const char * version。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Cache -> Cache。
