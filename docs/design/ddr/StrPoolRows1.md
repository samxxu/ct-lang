# DDR — StrPool 行批 1

> S0.5-02 W1；selfhost/ct-ast/ast/StrPool.type.ct，17 项。

## StrPool

类型：StrPool
文件：selfhost/ct-ast/ast/StrPool.type.ct
分类：row
责任：StrPool 位于 selfhost/ct-ast/ast/StrPool.type.ct；字段：char *pool, int len, int cap。
不变量：3 个字段由 StrPool 方法写；外部只读，计数与容量成对。
状态归属：StrPool。
生命周期：随 StrPool；会话/行按入口或池管理。
依赖及注入：由 StrPool 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 StrPool；view 只读。
模式：row（单元数据）。
为什么是它：StrPool 的职责单一，放在 StrPool 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StrPool。
结构后果：字段保持：char *pool; int len; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StrPool -> StrPool。

## StrPoolNs

类型：StrPoolNs（SH-209 DG-09 已退役，本页保留历史记录）
文件：selfhost/ct-ast/ast/StrPool.type.ct
分类：namespace（retired）
责任：StrPoolNs 曾是 selfhost/ct-ast/ast/StrPool.type.ct 的 0 字段静态命名空间，五个静态方法
（`strpool_get` / `strpool_begin` / `strpool_put` / `strpool_end` / `strpool_at`）直接读写文件级
`static struct StrPool g_strpool`。
不变量（退役前即已不成立）：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：退役前实际归属于 `g_strpool` 全局；DG-09 起归还 `StrPool` 实例。
生命周期：退役前随进程（by-value 文件级对象）；DG-09 起随 `StrPool::get()` 的进程期指针句柄。
依赖及注入：无（退役）。
对外接口：get（退役；现为 `StrPool::get()`）。
变化点：**已删除**——`StrPoolNs` 结构体与其 impl 块、`strpool_*` 名字、调用点的 `ast::StrPoolNs::` 前缀。
模式：退役（原为伪命名空间）。
为什么删：0 字段命名空间隐藏状态，`check-naming.py` 的 `ns_behavior=0` 不可见，source-audit H3 将
`g_strpool` 记为可变全局；记录型 `StrPool` 本就拥有 `pool/len/cap` 布局。
为什么不是更简单写法：保留空命名空间 + 全局是原状，状态仍不可见。
为什么不是别的模式：不新增第二个 singleton 类型；`StrPool` 自任宿主。
结构后果：`StrPoolNs` 0→删除；`StrPool` 由 row 变为 host（`get/begin/put/end/at` 五个方法，
`begin/put/end/at` 为实例方法，`get` 为静态访问器），字段 `char *pool; int len; int cap` 不变。
测试策略：`tools/strpool_instance_check.py`（形状 + 自测）、`test/ast/p209_strpool_instance.sh`
（形状 / 行为 / 发射单元），接 `selfhost/check-ast.sh`；check-ast / g1 / oo-gates / charstr / libc 绿。
C 名映射：StrPoolNs -> StrPoolNs（退役；现有 `StrPool` -> `StrPool`，方法 C 名为 `ct_ast_StrPool_*`）。
