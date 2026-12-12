# DDR — Emit 行批 2

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitIntoScratch

类型：EmitIntoScratch
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitIntoScratch 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int opt_nodes[8], int nopt, int opt_scan 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 EmitName 生命周期内一致；计数/容量成对；写者唯一。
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
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitMapScratch 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：struct MapTable **maps, int *nmaps, struct Call **calls 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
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
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitModes 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int io_mask, int no_write, int *build_mode 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitModes 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int io_mask; int no_write; int *build_mode; int *line_mode; int *emit_layout; int *runtime_checks; int *freestanding。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitModes -> EmitModes。

## EmitParseScratch

类型：EmitParseScratch
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitParseScratch 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int *nparams, struct Field *pend_fields, int *npend；实例方法 0、static 0。
不变量：3 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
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
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitUnitView 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：struct Unit *units, int *nunits, int builtins[9] 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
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
责任：EmitWriters 是 selfhost/ct-ast/emit/EmitWriters.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Emitter 提供。
不变量：不持有状态；不复制 Emitter 的字段；只做纯转发或名称锚点。
状态归属：Emitter。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：EmitWriters 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：保持 int unused。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitWriters -> EmitWriters。

## WriterContext

类型：WriterContext
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：WriterContext 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：struct Emitter *host, struct LModulePlan *plan, FILE *out 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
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

## ct_EmitArgTemp

类型：ct_EmitArgTemp
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitArgTemp 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：void *e；实例方法 1、static 0。
不变量：1 个字段在 Emitter 生命周期内一致；只读视图/宿主写；写者唯一。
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
C 名映射：ct_EmitArgTemp -> ct_EmitArgTemp。
