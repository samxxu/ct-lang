# DDR — LirPrint 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/LirPrint.h.ct，17 项。

## LirPrint

类型：LirPrint
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：row
责任：LirPrint 是 LirPrint 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirPrinter 下有效 id；写者唯一。
状态归属：LirPrinter。
生命周期：随 LirPrinter；会话/行按入口或池管理。
依赖及注入：由 LirPrinter 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirPrinter 方法；无新 get/singleton。
变化点：保持 row；写者收回 LirPrinter；view 只读。
模式：row（单元数据）。
为什么是它：LirPrint 的职责单一，放在 LirPrinter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirPrinter。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirPrint -> LirPrint。

## ct_LirCond

类型：ct_LirCond
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirCond 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirCond 下有效 id；写者唯一。
状态归属：LirCond。
生命周期：随 LirCond；会话/行按入口或池管理。
依赖及注入：由 LirCond 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirCond 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirCond；view 只读。
模式：object（单元数据）。
为什么是它：LirCond 的职责单一，放在 LirCond 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirCond。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirCond -> ct_LirCond。

## ct_LirExpr

类型：ct_LirExpr
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirExpr 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirExpr 下有效 id；写者唯一。
状态归属：LirExpr。
生命周期：随 LirExpr；会话/行按入口或池管理。
依赖及注入：由 LirExpr 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirExpr 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirExpr；view 只读。
模式：object（单元数据）。
为什么是它：LirExpr 的职责单一，放在 LirExpr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirExpr。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirExpr -> ct_LirExpr。

## ct_LirExprLeaf

类型：ct_LirExprLeaf
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirExprLeaf 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirExprLeaf 下有效 id；写者唯一。
状态归属：LirExprLeaf。
生命周期：随 LirExprLeaf；会话/行按入口或池管理。
依赖及注入：由 LirExprLeaf 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirExprLeaf 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirExprLeaf；view 只读。
模式：object（单元数据）。
为什么是它：LirExprLeaf 的职责单一，放在 LirExprLeaf 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirExprLeaf。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirExprLeaf -> ct_LirExprLeaf。

## ct_LirPrinter

类型：ct_LirPrinter
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirPrinter 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirPrinter 下有效 id；写者唯一。
状态归属：LirPrinter。
生命周期：随 LirPrinter；会话/行按入口或池管理。
依赖及注入：由 LirPrinter 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirPrinter 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirPrinter；view 只读。
模式：object（单元数据）。
为什么是它：LirPrinter 的职责单一，放在 LirPrinter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirPrinter。
结构后果：字段保持：struct LowerSession * w; struct ct_LirCond cond; struct ct_LirExpr ex; struct ct_LirExprLeaf leaf; struct ct_LirStmt st; struct ct_LirStmtArm arm。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirPrinter -> ct_LirPrinter。

## ct_LirStmt

类型：ct_LirStmt
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirStmt 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirStmt 下有效 id；写者唯一。
状态归属：LirStmt。
生命周期：随 LirStmt；会话/行按入口或池管理。
依赖及注入：由 LirStmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirStmt 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirStmt；view 只读。
模式：object（单元数据）。
为什么是它：LirStmt 的职责单一，放在 LirStmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirStmt。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirStmt -> ct_LirStmt。

## ct_LirStmtArm

类型：ct_LirStmtArm
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirStmtArm 是 LirPrint 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LirStmtArm 下有效 id；写者唯一。
状态归属：LirStmtArm。
生命周期：随 LirStmtArm；会话/行按入口或池管理。
依赖及注入：由 LirStmtArm 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LirStmtArm 方法；无新 get/singleton。
变化点：保持 object；写者收回 LirStmtArm；view 只读。
模式：object（单元数据）。
为什么是它：LirStmtArm 的职责单一，放在 LirStmtArm 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirStmtArm。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirStmtArm -> ct_LirStmtArm。
