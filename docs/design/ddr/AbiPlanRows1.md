# DDR — AbiPlan 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/AbiPlan.type.ct，17 项。

## AbiMethod

类型：AbiMethod
文件：selfhost/ct-ast/program/AbiPlan.type.ct
分类：row
责任：AbiMethod 位于 selfhost/ct-ast/program/AbiPlan.type.ct；字段：const char *type, const char *trait, const char *method 等 16 字段。
不变量：16 个字段由 AbiPlanNs 方法写；外部只读。
状态归属：AbiPlanNs。
生命周期：随 AbiPlanNs；会话/行按入口或池管理。
依赖及注入：由 AbiPlanNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 AbiPlanNs；view 只读。
模式：row（单元数据）。
为什么是它：AbiMethod 的职责单一，放在 AbiPlanNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AbiPlanNs。
结构后果：字段保持：const char *type; const char *trait; const char *method; const char *symbol; const char *cname; const char *bridge; const char *ret; int nparams; const char **ptype; const char **pname; const char **pdim; int *pann; int unit; int line; int is_static; int is_pub。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：AbiMethod -> AbiMethod。

## AbiPlan

类型：AbiPlan
文件：selfhost/ct-ast/program/AbiPlan.type.ct
分类：object
责任：`--lib` 的 ABI 适配计划：`semantics/BuildChecks` 校验每个 `ABI` 方法后写一行，发射器读它两次（定义单元写隐藏 bridge、项目级 `.abi.c` 写 wrapper/`<Trait>Obj` 派发）。
不变量：行表 `rows`（`AbiMethod` 数组，`ABI_MAX_METHODS=256`）与计数 `n` 是实例字段；`abi_plan_at`/`abi_plan_count` 只读；`abi_plan_reset` 幂等（首次 `calloc`，之后清零 `n`）；每行参数列各自一块堆内存，`abi_plan_free` 统一释放。
状态归属：`struct AbiPlan` 实例（`rows`/`n`）。
生命周期：`AbiPlan::get()` 的进程期实例（`get()` 内 function-local static）；驱动的一次 run 拥有行表，`abi_plan_free` 只释放表、不释放实例。
依赖及注入：无上游宿主；`semantics/BuildChecks`、`emit/EmitHeader`、`emit/DeclWriter` 经 `AbiPlan::get()->…` 取实例。
对外接口：`get`；实例方法 `abi_plan_reset`/`abi_plan_add`/`abi_plan_param`/`abi_plan_count`/`abi_plan_at`/`abi_plan_free`。
变化点：行字段与容量；条目集合（新增只在必要时，且不进 `static`）。
模式：object（singleton-instance 句柄）。
为什么是它：行表本来就是有状态的运行期结构，实例化后状态归属与类型一致，命名门禁 `ns_behavior=0` 不再被绕过。
为什么不是更简单写法：保留零字段 `AbiPlanNs` + 两个文件级全局是原状，状态不可见且被 H3 钉住。
为什么不是别的模式：不新增第二个 singleton 类型；不改 ctc emitter（D-116 另立 issue）。
结构后果：`AbiPlan` 由 `int unused` 占位改为 `struct AbiMethod *rows; int n;`，单块 `impl AbiPlan`，除 `get()` 外无 `static` 成员（D-116：`static` 方法经 `x->m()` 调用会丢接收者）。
测试策略：`tools/abiplan_instance_check.py`（形状 + 7 例自测）、`test/ast/p209_abiplan_instance.sh`（形状 / p39 r3 / p39 r8 / 发射单元）接 `selfhost/check-ast.sh`；check-seed / g1 / g7 / charstr / libc / oo-gates / source-audit 绿。
C 名映射：AbiPlan -> AbiPlan（方法 `ct_program_AbiPlan_<method>`，`get` 为 `ct_program_AbiPlan_get`）。

## AbiPlanNs

类型：AbiPlanNs（SH-209 DG-09 第三片退役；`AbiPlanNs` 名字不再存在，本节保留历史）
文件：selfhost/ct-ast/program/AbiPlan.type.ct
分类：namespace
责任：AbiPlanNs 是 selfhost/ct-ast/program/AbiPlan.type.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct AbiPlan g_abi_plan;。
对外接口：abi_plan_reset,abi_plan_add,abi_plan_param,abi_plan_count,abi_plan_at,abi_plan_free。
变化点：保持 namespace；写者收回 AbiPlan；view 只读。
模式：namespace（单元数据）。
为什么是它：AbiPlan 的职责单一，放在 AbiPlan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AbiPlan。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：AbiPlanNs -> AbiPlanNs。
