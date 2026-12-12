# DDR — Emit 行批 2

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitIntoScratch

类型：EmitIntoScratch
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitIntoScratch 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitMapScratch 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitModes 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitParseScratch 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitUnitView 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitWriters 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 row；写者收回 Emitter；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitWriters 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：int unused。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitWriters -> EmitWriters。

## WriterContext

类型：WriterContext
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：WriterContext 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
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
责任：EmitArgTemp 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitArgTemp 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitArgTemp -> ct_EmitArgTemp。
