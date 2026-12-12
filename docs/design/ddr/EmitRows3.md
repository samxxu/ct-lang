# DDR — Emit 行批 3

> S0.5-02 W1；emit/EmitWriters + EmitterCore，17 项。

## ct_EmitCall

类型：ct_EmitCall
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitCall 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitCall 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCall -> ct_EmitCall。

## ct_EmitCallTail

类型：ct_EmitCallTail
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：value
责任：EmitCallTail 是 Emit 子系统的value，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 value；写者收回 Emitter；view 只读。
模式：value（Emit 数据/会话）。
为什么是它：EmitCallTail 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCallTail -> ct_EmitCallTail。

## ct_EmitClosure

类型：ct_EmitClosure
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：value
责任：EmitClosure 是 Emit 子系统的value，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 value；写者收回 Emitter；view 只读。
模式：value（Emit 数据/会话）。
为什么是它：EmitClosure 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitClosure -> ct_EmitClosure。

## ct_EmitCond

类型：ct_EmitCond
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitCond 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitCond 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitCond -> ct_EmitCond。

## ct_EmitControl

类型：ct_EmitControl
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitControl 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitControl 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitControl -> ct_EmitControl。

## ct_EmitExpr

类型：ct_EmitExpr
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitExpr 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitExpr 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e; int bypass_node。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitExpr -> ct_EmitExpr。

## ct_EmitExprKind

类型：ct_EmitExprKind
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitExprKind 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitExprKind 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitExprKind -> ct_EmitExprKind。

## ct_EmitFunc

类型：ct_EmitFunc
文件：selfhost/ct-ast/emit/EmitWriters.h.ct
分类：session
责任：EmitFunc 是 Emit 子系统的session，负责发射期数据/会话/命名空间的一小块。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由发射入口创建/释放，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Emitter/WriterContext。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 session；写者收回 Emitter；view 只读。
模式：session（Emit 数据/会话）。
为什么是它：EmitFunc 的职责单一，放在 Emitter 下可共享发射上下文。
为什么不是更简单写法：为每行建独立对象会复制 writer/错误状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void *e。
测试策略：goldens/emit 33/33；emitter 夹具；check-ast 0 failed。
C 名映射：EmitFunc -> ct_EmitFunc。
