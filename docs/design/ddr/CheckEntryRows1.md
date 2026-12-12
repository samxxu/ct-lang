# DDR — CheckEntry 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/CheckEntry.h.ct，17 项。

## CheckEntry

类型：CheckEntry
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：row
责任：CheckEntry 是 CheckEntry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_CheckOpts 下有效 id；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_CheckOpts 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_CheckOpts；view 只读。
模式：row（单元数据）。
为什么是它：CheckEntry 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckEntry -> CheckEntry。

## ct_CheckEntryNs

类型：ct_CheckEntryNs
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：session
责任：CheckOpts 是 CheckEntry 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_CheckOpts 下有效 id；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_CheckOpts 方法；无新 get/singleton。
变化点：保持 session；写者收回 ct_CheckOpts；view 只读。
模式：session（单元数据）。
为什么是它：CheckOpts 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：struct Program *program; int check_mode; int types_level; struct TypeCheck *ty; struct Memory *mem。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckOpts -> ct_CheckOpts。

## ct_CheckOpts

类型：ct_CheckOpts
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：session
责任：CheckOpts 是 CheckEntry 的session，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_CheckOpts 下有效 id；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_CheckOpts 方法；无新 get/singleton。
变化点：保持 session；写者收回 ct_CheckOpts；view 只读。
模式：session（单元数据）。
为什么是它：CheckOpts 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：struct Program *program; int check_mode; int types_level; struct TypeCheck *ty; struct Memory *mem。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckOpts -> ct_CheckOpts。

## ct_CheckPoint

类型：ct_CheckPoint
文件：selfhost/ct-ast/semantics/CheckEntry.h.ct
分类：row
责任：CheckPoint 是 CheckEntry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_CheckOpts 下有效 id；写者唯一。
状态归属：ct_CheckOpts。
生命周期：随 ct_CheckOpts；会话/行按入口或池管理。
依赖及注入：由 ct_CheckOpts 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_CheckOpts 方法；无新 get/singleton。
变化点：保持 row；写者收回 ct_CheckOpts；view 只读。
模式：row（单元数据）。
为什么是它：CheckPoint 的职责单一，放在 ct_CheckOpts 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_CheckOpts。
结构后果：字段保持：int units; int check_mode; int types_level; int in_builtin_layer; int errors; int warnings; const char *path。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CheckPoint -> ct_CheckPoint。
