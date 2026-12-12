# DDR — TypeInitRewrite 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeInitRewrite.h.ct，17 项。

## TypeInitRewrite

类型：TypeInitRewrite
文件：selfhost/ct-ast/semantics/TypeInitRewrite.h.ct
分类：row
责任：TypeInitRewrite 是 TypeInitRewrite 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite 下有效 id；写者唯一。
状态归属：ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite。
生命周期：随 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite；会话/行按入口或池管理。
依赖及注入：由 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite；view 只读。
模式：row（单元数据）。
为什么是它：TypeInitRewrite 的职责单一，放在 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_TypeInitRewriteNs (`static struct ct_TypeInitRewriteNs g_ct_TypeInitRewriteNs;`); row 488 merge target TypeInitRewrite。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInitRewrite -> TypeInitRewrite。

## ct_TypeInitRewriteNs

类型：ct_TypeInitRewriteNs
文件：selfhost/ct-ast/semantics/TypeInitRewrite.h.ct
分类：namespace
责任：TypeInitRewrite 是 TypeInitRewrite 的namespace，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInitRewrite 下有效 id；写者唯一。
状态归属：TypeInitRewrite。
生命周期：随 TypeInitRewrite；会话/行按入口或池管理。
依赖及注入：由 TypeInitRewrite 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInitRewrite 方法；无新 get/singleton。
变化点：保持 namespace；写者收回 TypeInitRewrite；view 只读。
模式：namespace（单元数据）。
为什么是它：TypeInitRewrite 的职责单一，放在 TypeInitRewrite 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInitRewrite。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInitRewrite -> ct_TypeInitRewriteNs。
