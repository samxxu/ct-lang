# DDR — AbiPlan 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/AbiPlan.h.ct，17 项。

## AbiMethod

类型：AbiMethod
文件：selfhost/ct-ast/program/AbiPlan.h.ct
分类：row
责任：AbiMethod 位于 selfhost/ct-ast/program/AbiPlan.h.ct；字段：const char *type, const char *trait, const char *method 等 16 字段；实例方法 0、static 0。
不变量：16 个字段在 ct_AbiPlanNs 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_AbiPlanNs。
生命周期：随 ct_AbiPlanNs；会话/行按入口或池管理。
依赖及注入：由 ct_AbiPlanNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_AbiPlanNs；view 只读。
模式：row（单元数据）。
为什么是它：AbiMethod 的职责单一，放在 ct_AbiPlanNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_AbiPlanNs。
结构后果：字段保持：const char *type; const char *trait; const char *method; const char *symbol; const char *cname; const char *bridge; const char *ret; int nparams; const char **ptype; const char **pname; const char **pdim; int *pann; int unit; int line; int is_static; int is_pub。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：AbiMethod -> AbiMethod。

## AbiPlan

类型：AbiPlan
文件：selfhost/ct-ast/program/AbiPlan.h.ct
分类：row
责任：AbiPlan 是 selfhost/ct-ast/program/AbiPlan.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 ct_AbiPlanNs 提供。
不变量：不持有状态；不复制 ct_AbiPlanNs 的字段；只做纯转发或名称锚点。
状态归属：ct_AbiPlanNs。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 ct_AbiPlanNs 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：AbiPlan 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_AbiPlanNs。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：AbiPlan -> AbiPlan。

## ct_AbiPlanNs

类型：ct_AbiPlanNs
文件：selfhost/ct-ast/program/AbiPlan.h.ct
分类：namespace
责任：AbiPlan 位于 selfhost/ct-ast/program/AbiPlan.h.ct；字段：int n, struct AbiMethod *rows；实例方法 1、static 1。
不变量：2 个字段在 AbiPlan 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：AbiPlan。
生命周期：随 AbiPlan；会话/行按入口或池管理。
依赖及注入：由 AbiPlan 注入；不反向拥有上游宿主。
对外接口：abi_plan_reset,abi_plan_add,abi_plan_param,abi_plan_count,abi_plan_at,abi_plan_free。
变化点：保持 namespace；写者收回 AbiPlan；view 只读。
模式：namespace（单元数据）。
为什么是它：AbiPlan 的职责单一，放在 AbiPlan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AbiPlan。
结构后果：字段保持：int n; struct AbiMethod *rows。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_AbiPlanNs -> ct_AbiPlanNs。
