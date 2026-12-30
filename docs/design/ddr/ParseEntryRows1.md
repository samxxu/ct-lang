# DDR — ParseEntry 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/ParseEntry.h.ct，17 项。

## ParseEntry

类型：ParseEntry
文件：selfhost/ct-ast/semantics/ParseEntry.h.ct
分类：row
责任：ParseEntry 是 selfhost/ct-ast/semantics/ParseEntry.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 PeEntry 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 PeEntry 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 PeEntry 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ParseEntry 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PeEntry。
结构后果：保持 `int unused` 占位。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ParseEntry -> ParseEntry。

## PeEntry

类型：PeEntry
文件：selfhost/ct-ast/semantics/ParseEntry.h.ct
分类：namespace
责任：PeEntry 是 selfhost/ct-ast/semantics/ParseEntry.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PsSem 注入；不反向拥有上游宿主。
对外接口：bind。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PeEntry 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PeEntry -> PeEntry。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`PeEntry` 的 5 条 hook 表 → `PeEntry::bind()` 内 function-local `static`

`PeEntry` 名下 5 条 (b) 文件作用域值定义 `static struct PsOwnHooks g_own;` / `static struct PsLeakHooks
g_leak;` / `static struct PsMemProbe g_probe;` / `static struct PsTyHooks g_ty;` / `static struct PsTyExtra
g_extra;` 已删除，唯一实例由既有 `PeEntry::bind()` 内 5 条 function-local `static`（`own_session` /
`leak_session` / `probe_session` / `ty_session` / `extra_session`）持有；52 条回调接线与 5 条
`g_sem.<slot> = &<session>;` 接线保持，`PsSem::bind(&g_sem)` 保持。`static struct PsSem g_sem;` 仍为
文件作用域、留给后续片。0 新增类型/字段/方法/get()，无 `char *`/goto；5 个宿主均为纯回调表（无 trait
impl、无 vptr）。`--class b` 79 → 74，`--register` rows=74 scan=74 diff=0，`ns_stateful_types` 15；
seed 两段自举重签（144,500 行不变，仅 `ParseEntry.c` 与 manifest），`check-seed` 两轮；
`tools/peentry_state_check.py` + `test/ast/p209_peentry_state.sh` 覆该捆绑片全部迁移点。
