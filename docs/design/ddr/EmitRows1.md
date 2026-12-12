# DDR — Emit 行批 1

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## EmitAbi

类型：EmitAbi
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitAbi 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int *abi_mode, int *abi_root, int *abi_exports 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitAbi 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int *abi_mode; int *abi_root; int *abi_exports; int *abi_n; char **outdir; const char *prog。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitAbi -> EmitAbi。

## EmitAlloc

类型：EmitAlloc
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitAlloc 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：char *alloc_map, const char *alloc_m, const char *alloc_f 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitAlloc 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：char *alloc_map; const char *alloc_m; const char *alloc_f; const char *alloc_r; const char *alloc_c。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitAlloc -> EmitAlloc。

## EmitBuf

类型：EmitBuf
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：value
责任：EmitBuf 位于 selfhost/ct-ast/emit/EmitWriters.h.ct；字段：char *p, int len, int cap；实例方法 5、static 0。
不变量：3 个字段在 EmitBuf 生命周期内一致；计数/容量成对；写者唯一。
状态归属：EmitBuf。
生命周期：随 EmitBuf；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitBuf 注入；不反向拥有 Emitter/WriterContext。
对外接口：eb_int, eb_put, eb_row, eb_rows, eb_str。
变化点：保持 value；写者收回 EmitBuf；view 只读。
模式：value（Emit 数据/会话）。
为什么是它：EmitBuf 的职责单一，放在 EmitBuf 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitBuf。
结构后果：字段保持：char *p; int len; int cap。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitBuf -> EmitBuf。

## EmitClosure

类型：EmitClosure
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitClosure 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int closure_ci, const char *clvar[64], int clid[64] 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitClosure 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int closure_ci; const char *clvar[64]; int clid[64]; int nclvar; int range_depth; int range_k。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitClosure -> EmitClosure。

## EmitEnv

类型：EmitEnv
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitEnv 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：struct Arena *arena, struct Symbols *sym, struct TypeCheck *ty 等 8 字段；实例方法 0、static 0。
不变量：8 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitEnv 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct TypeCheck *ty; struct Lexer *lex; FILE *out; const char *path; const char *version; struct LModulePlan *plan。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitEnv -> EmitEnv。

## EmitFail

类型：EmitFail
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitFail 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int failline, int failcol, const char *errmsg 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 EmitName 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitFail 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int failline; int failcol; const char *errmsg; const char *cur_ret; int try_discard; int raw_call。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitFail -> EmitFail。

## EmitGeneric

类型：EmitGeneric
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitGeneric 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：const char *gprefix, struct Init *init, const char **gtparam 等 10 字段；实例方法 0、static 0。
不变量：10 个字段在 EmitName 生命周期内一致；计数/容量成对；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitGeneric 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：const char *gprefix; struct Init *init; const char **gtparam; const char **gtarg; int gtntparam; int gtcap; int gtacap; const char *gtname; const char *ginst; int cbody。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitGeneric -> EmitGeneric。

## EmitHoistScratch

类型：EmitHoistScratch
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：row
责任：EmitHoistScratch 位于 selfhost/ct-ast/emit/EmitterCore.h.ct；字段：int *hoist_calls, int hoistcap, int nhoist 等 10 字段；实例方法 0、static 0。
不变量：10 个字段在 EmitName 生命周期内一致；计数/容量成对；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问。
变化点：保持 row；写者收回 EmitName；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitHoistScratch 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：int *hoist_calls; int hoistcap; int nhoist; int *stmt_hoists; int stmt_hoist_cap; int nstmt_hoists; char *reach; int reachcap; int *shell_emit_state; int shell_emit_cap。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitHoistScratch -> EmitHoistScratch。
