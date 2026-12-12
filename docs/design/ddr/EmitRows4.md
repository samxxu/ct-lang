# DDR — Emit 行批 4

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## ct_EmitHoist

类型：ct_EmitHoist
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitHoist 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitHoist 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitHoist -> ct_EmitHoist。

## ct_EmitInit

类型：ct_EmitInit
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInit 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitInit 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitInit -> ct_EmitInit。

## ct_EmitInline

类型：ct_EmitInline
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitInline 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitInline 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitInline -> ct_EmitInline。

## ct_EmitMatch

类型：ct_EmitMatch
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitMatch 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitMatch 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitMatch -> ct_EmitMatch。

## ct_EmitName

类型：ct_EmitName
文件：selfhost/ct-ast/emit/EmitterCore.h.ct
分类：object
责任：EmitName 是 Emit 子系统的object，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 EmitName 下有效 id；写者唯一。
状态归属：EmitName。
生命周期：随 EmitName；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 EmitName 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 EmitName 方法；无新 get/singleton。
变化点：保持 object；写者收回 EmitName；view 只读。
模式：object（Emit 数据/会话）。
为什么是它：EmitName 的职责单一，放在 EmitName 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 EmitName。
结构后果：字段保持：none。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitName -> ct_EmitName。

## ct_EmitNode

类型：ct_EmitNode
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitNode 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitNode 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitNode -> ct_EmitNode。

## ct_EmitRecipe

类型：ct_EmitRecipe
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitRecipe 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitRecipe 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitRecipe -> ct_EmitRecipe。

## ct_EmitSlices

类型：ct_EmitSlices
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：row
责任：EmitSlices 是 Emit 子系统的row，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 row；写者收回 Emitter；view 只读。
模式：row（Emit 数据/会话）。
为什么是它：EmitSlices 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：struct ct_EmitHoist *hoist; struct ct_EmitCond *cond; struct ct_EmitInit *init; struct ct_EmitExpr *expr; struct ct_EmitArgTemp *argtemp; struct ct_EmitInline *inl; struct ct_EmitExprKind *exprkind; s。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitSlices -> ct_EmitSlices。
