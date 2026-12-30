# DDR — Emit 行批 2

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitIntoScratch

类型：EmitIntoScratch
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：EmitIntoScratch 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：int opt_nodes[8], int nopt, int opt_scan 等 7 字段。
不变量：7 个字段由 EmitName 方法写；外部只读，计数与容量成对。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitIntoScratch 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int opt_nodes[8]; int nopt; int opt_scan; int *into_nodes; int intocap; int ninto; int ntmp。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitIntoScratch -> EmitIntoScratch。

## EmitMapScratch

类型：EmitMapScratch
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：EmitMapScratch 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：struct MapTable **maps, int *nmaps, struct Call **calls 等 4 字段。
不变量：4 个字段由 EmitName 方法写；外部只读。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitMapScratch 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：struct MapTable **maps; int *nmaps; struct Call **calls; int *ncalls。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitMapScratch -> EmitMapScratch。

## EmitModes

类型：EmitModes
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：EmitModes 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：int io_mask, int no_write, int *build_mode 等 8 字段（SH-209 DG-09 第五片起含 `int *slice_used`）。
不变量：8 个字段由 EmitName 方法写；外部只读。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitModes 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int io_mask; int no_write; int *build_mode; int *line_mode; int *line_force; int *emit_layout; int *runtime_checks; int *freestanding; int *slice_used。（`slice_used` 是 SH-209 DG-09 第五片从 `emit/Emitter.h.ct` 的文件级 `static int *g_slice_used` 收进来的解析器切片标志；它与同批 `freestanding` 同属 `EmitBind::bind_flags` 写入的选项指针组，`WriterContext.slice_used` 仍是注入给子 writer 的缝。）
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitModes -> EmitModes。

## EmitParseScratch

类型：EmitParseScratch
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：EmitParseScratch 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：int *nparams, struct Field *pend_fields, int *npend。
不变量：3 个字段由 EmitName 方法写；外部只读。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitParseScratch 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int *nparams; struct Field *pend_fields; int *npend。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitParseScratch -> EmitParseScratch。

## EmitUnitView

类型：EmitUnitView
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：EmitUnitView 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：struct Unit *units, int *nunits, int builtins[9] 等 8 字段。
不变量：8 个字段由 EmitName 方法写；外部只读。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitUnitView 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：struct Unit *units; int *nunits; int builtins[9]; int nbuiltin; int cur_unit; int user_node_start; int self_trim; int user_trim。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitUnitView -> EmitUnitView。

## EmitWriters

类型：EmitWriters
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：row
责任：EmitWriters 是 selfhost/ct-ast/emit/EmitWriters.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 Emitter 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitWriters 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：保持 `int unused` 占位。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitWriters -> EmitWriters。

## WriterContext

类型：WriterContext
文件：selfhost/ct-ast/emit/EmitterCore.type.ct
分类：row
责任：WriterContext 位于 selfhost/ct-ast/emit/EmitterCore.type.ct；字段：struct Emitter *host, struct LModulePlan *plan, FILE *out 等 7 字段。
不变量：7 个字段由 EmitName 方法写；外部只读。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：WriterContext 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：struct Emitter *host; struct LModulePlan *plan; FILE *out; const char *path; int unit; int header; int *slice_used。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：WriterContext -> WriterContext。

## EmitArgTemp

类型：EmitArgTemp
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitArgTemp 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e。
不变量：1 个字段由 Emitter 方法写；外部只读。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：argtemp_index,emit_argtemp_decls,emit_argtemp_releases,emit_argtemp,emit_argtemp_stmts,emit_format_stmts,emit_format。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitArgTemp 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitArgTemp -> EmitArgTemp。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`EmitArgTemp` 的 `g_argtemp` → `writers_init()` 内 function-local `static`

`EmitArgTemp` 的 (b) 文件作用域值定义 `static struct EmitArgTemp g_argtemp;` 已删除，唯一实例由既有
`writers_init()` 内 `static struct EmitArgTemp argtemp_session;` 持有，`writers_init()` 设置
`argtemp_session.e = (struct Emitter *)self` 与 `g_slices.argtemp = &argtemp_session`；字段 `struct
Emitter *e` 与 `EmitArgTempOps` 的 7 个实例方法保持，未新增 get()/类型/字段/方法。`--class b` 89 → 84
（本片 5 条捆绑），`--register` rows=84 scan=84 diff=0，`ns_stateful_types` 15；seed 两段自举重签
（144,500 行不变），`check-seed` 两轮；`check-ast` 全绿；`tools/emitslices_state_check.py` +
`test/ast/p209_emitslices_state.sh` 覆该迁移点；`tools/emit_backptr_check.py` 的持有槽名同步为
`argtemp_session`。
