# DDR — LowerExpr 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LowerExpr.h.ct，17 项。

## LowerExpr

类型：LowerExpr
文件：selfhost/ct-ast/lir/LowerExpr.h.ct
分类：row
责任：LowerExpr 是 selfhost/ct-ast/lir/LowerExpr.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwExprNs 提供。
不变量：不持有状态；不复制 LwExprNs 的字段；只做纯转发或名称锚点。
状态归属：LwExprNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwExprNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LowerExpr 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwExprNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerExpr -> LowerExpr。

## ct_LwExprNs

类型：ct_LwExprNs
文件：selfhost/ct-ast/lir/LowerExpr.h.ct
分类：object
责任：LwExprNs 是 selfhost/ct-ast/lir/LowerExpr.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LwExprNs 提供。
不变量：不持有状态；不复制 LwExprNs 的字段；只做纯转发或名称锚点。
状态归属：LwExprNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LwExprNs 注入；不反向拥有上游宿主。
对外接口：lw_conds_append; lw_conds_free; lw_conds_init; lw_conds_take; lw_export_c_name。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LwExprNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwExprNs。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwExprNs -> ct_LwExprNs。

## ct_cond_text

类型：ct_cond_text
文件：selfhost/ct-ast/lir/LowerExpr.h.ct
分类：row
责任：CondText 位于 selfhost/ct-ast/lir/LowerExpr.h.ct；字段：char *buf, int len, int cap；实例方法 0、static 0。
不变量：3 个字段在 LwExprNs 生命周期内一致；计数/容量成对；写者唯一。
状态归属：LwExprNs。
生命周期：随 LwExprNs；会话/行按入口或池管理。
依赖及注入：由 LwExprNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LwExprNs；view 只读。
模式：row（单元数据）。
为什么是它：CondText 的职责单一，放在 LwExprNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LwExprNs。
结构后果：字段保持：char *buf; int len; int cap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_cond_text -> ct_cond_text。
