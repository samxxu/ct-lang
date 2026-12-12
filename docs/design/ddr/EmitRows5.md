# DDR — Emit 行批 5

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## ct_EmitStmtDecl

类型：ct_EmitStmtDecl
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitStmtDecl 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitStmtDecl 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitStmtDecl -> ct_EmitStmtDecl。

## ct_EmitStmtMisc

类型：ct_EmitStmtMisc
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitStmtMisc 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitStmtMisc 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitStmtMisc -> ct_EmitStmtMisc。

## ct_EmitSupport

类型：ct_EmitSupport
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitSupport 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitSupport 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitSupport -> ct_EmitSupport。

## ct_EmitTry

类型：ct_EmitTry
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitTry 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitTry 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitTry -> ct_EmitTry。

## ct_EmitWritersNs

类型：ct_EmitWritersNs
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：object
责任：EmitWritersNs 是 Emit 子系统的object，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member) 下有效 id；写者唯一。
状态归属：Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member)。
生命周期：随 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member)；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member) 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member) 方法；无新 get/singleton。
变化点：保持 object；写者收回 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member)；view 只读。
模式：object（Emit 数据/会话）。
为什么是它：EmitWritersNs 的职责单一，放在 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member) 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter (g_slices; shared-state.tsv lists ct_EmitWritersNs as a non-owner member)。
结构后果：字段保持：none。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitWritersNs -> ct_EmitWritersNs。
