# DDR — Sh 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/Sh.h.ct，17 项。

## Sh

类型：Sh
文件：selfhost/ct-ast/source/Sh.h.ct
分类：row
责任：Sh 是 selfhost/ct-ast/source/Sh.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Scratch 提供。
不变量：不持有状态；不复制 Scratch 的字段；只做纯转发或名称锚点。
状态归属：Scratch。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Scratch (ct_ScratchNs g_scratch; singleton-instance target) 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：Sh 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch (ct_ScratchNs g_scratch; singleton-instance target)。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Sh -> Sh。

## ct_ScratchNs

类型：ct_ScratchNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：namespace
责任：Scratch 位于 selfhost/ct-ast/source/Sh.h.ct；字段：Vec<char *> g_scratch；实例方法 9、static 1。
不变量：1 个字段在 Scratch 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Scratch。
生命周期：随 Scratch；会话/行按入口或池管理。
依赖及注入：由 Scratch 注入；不反向拥有上游宿主。
对外接口：die, keep, scratch_dup, scratch_alloc, scratch_free_all, product_open, comment_text, find_sub, stable_path。
变化点：保持 namespace；写者收回 Scratch；view 只读。
模式：namespace（单元数据）。
为什么是它：Scratch 的职责单一，放在 Scratch 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Scratch。
结构后果：字段保持：Vec<char *> g_scratch。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ScratchNs -> ct_ScratchNs。

## ct_TextNs

类型：ct_TextNs
文件：selfhost/ct-ast/source/Sh.h.ct
分类：object
责任：TextNs 是 selfhost/ct-ast/source/Sh.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 TextNs 提供。
不变量：不持有状态；不复制 TextNs 的字段；只做纯转发或名称锚点。
状态归属：TextNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TextNs 注入；不反向拥有上游宿主。
对外接口：need;init;reset;cat;copy;quote;release;sh_quote。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TextNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TextNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TextNs -> ct_TextNs。
