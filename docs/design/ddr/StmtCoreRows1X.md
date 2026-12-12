# DDR — StmtCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct，17 项。

## ct_StmtAgg

类型：ct_StmtAgg
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtAgg 是 StmtCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtAgg 下有效 id；写者唯一。
状态归属：StmtAgg。
生命周期：随 StmtAgg；会话/行按入口或池管理。
依赖及注入：由 StmtAgg 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StmtAgg 方法；无新 get/singleton。
变化点：保持 object；写者收回 StmtAgg；view 只读。
模式：object（单元数据）。
为什么是它：StmtAgg 的职责单一，放在 StmtAgg 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAgg。
结构后果：字段保持：struct Stmt *e; struct ct_StmtOwn *own; struct ct_StmtBrace *brace; struct ct_StmtAssign *assign; struct ct_StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtAgg -> ct_StmtAgg。

## ct_StmtAssign

类型：ct_StmtAssign
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtAssign 是 StmtCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtAssign 下有效 id；写者唯一。
状态归属：StmtAssign。
生命周期：随 StmtAssign；会话/行按入口或池管理。
依赖及注入：由 StmtAssign 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StmtAssign 方法；无新 get/singleton。
变化点：保持 object；写者收回 StmtAssign；view 只读。
模式：object（单元数据）。
为什么是它：StmtAssign 的职责单一，放在 StmtAssign 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtAssign。
结构后果：字段保持：struct Stmt *e; struct ct_StmtAgg *agg; struct ct_StmtOwn *own; struct ct_StmtBrace *brace; struct ct_StmtSpecial *special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtAssign -> ct_StmtAssign。

## ct_StmtBrace

类型：ct_StmtBrace
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtBrace 是 StmtCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtBrace 下有效 id；写者唯一。
状态归属：StmtBrace。
生命周期：随 StmtBrace；会话/行按入口或池管理。
依赖及注入：由 StmtBrace 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StmtBrace 方法；无新 get/singleton。
变化点：保持 object；写者收回 StmtBrace；view 只读。
模式：object（单元数据）。
为什么是它：StmtBrace 的职责单一，放在 StmtBrace 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtBrace。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtOwn * own; struct ct_StmtAssign * assign; struct ct_StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtBrace -> ct_StmtBrace。

## ct_StmtOwn

类型：ct_StmtOwn
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtOwn 是 StmtCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtOwn 下有效 id；写者唯一。
状态归属：StmtOwn。
生命周期：随 StmtOwn；会话/行按入口或池管理。
依赖及注入：由 StmtOwn 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StmtOwn 方法；无新 get/singleton。
变化点：保持 object；写者收回 StmtOwn；view 只读。
模式：object（单元数据）。
为什么是它：StmtOwn 的职责单一，放在 StmtOwn 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtOwn。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtBrace * brace; struct ct_StmtAssign * assign; struct ct_StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtOwn -> ct_StmtOwn。

## ct_StmtSpecial

类型：ct_StmtSpecial
文件：selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtCore.h.ct
分类：object
责任：StmtSpecial 是 StmtCore 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 StmtSpecial 下有效 id；写者唯一。
状态归属：StmtSpecial。
生命周期：随 StmtSpecial；会话/行按入口或池管理。
依赖及注入：由 StmtSpecial 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 StmtSpecial 方法；无新 get/singleton。
变化点：保持 object；写者收回 StmtSpecial；view 只读。
模式：object（单元数据）。
为什么是它：StmtSpecial 的职责单一，放在 StmtSpecial 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtSpecial。
结构后果：字段保持：struct Stmt * e; struct ct_StmtAgg * agg; struct ct_StmtOwn * own; struct ct_StmtBrace * brace; struct ct_StmtAssign * assign。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtSpecial -> ct_StmtSpecial。
