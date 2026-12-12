# DDR — TypeInitRewrite 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInitRewrite.h.ct，17 项。

## TypeInitRewrite

类型：TypeInitRewrite
文件：selfhost/ct-ast/semantics/TypeInitRewrite.h.ct
分类：row
责任：TypeInitRewrite 是 selfhost/ct-ast/semantics/TypeInitRewrite.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_TypeInitRewriteNs 提供。
不变量：不持有状态；不复制 ct_TypeInitRewriteNs 的字段；只做纯转发或名称锚点。
状态归属：ct_TypeInitRewriteNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInitRewrite 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInitRewrite -> TypeInitRewrite。

## ct_TypeInitRewriteNs

类型：ct_TypeInitRewriteNs
文件：selfhost/ct-ast/semantics/TypeInitRewrite.h.ct
分类：namespace
责任：TypeInitRewrite 是 selfhost/ct-ast/semantics/TypeInitRewrite.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 TypeInitRewrite 提供。
不变量：不持有状态；不复制 TypeInitRewrite 的字段；只做纯转发或名称锚点。
状态归属：TypeInitRewrite。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 TypeInitRewrite 注入；不反向拥有上游宿主。
对外接口：get。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：TypeInitRewrite 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInitRewrite。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeInitRewriteNs -> ct_TypeInitRewriteNs。
