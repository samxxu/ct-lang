# DDR — LirPrint 行批 1

> S0.5-02 W1；selfhost/ct-ast/emit/LirPrint.h.ct，17 项。

## LirPrint

类型：LirPrint
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：row
责任：LirPrint 是 selfhost/ct-ast/emit/LirPrint.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LirPrinter 提供。
不变量：不持有状态；不复制 LirPrinter 的字段；只做纯转发或名称锚点。
状态归属：LirPrinter。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LirPrinter 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LirPrint 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirPrinter。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirPrint -> LirPrint。

## ct_LirCond

类型：ct_LirCond
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirCond 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirPrinter * p；实例方法 8、static 0。
不变量：2 个字段在 LirCond 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirCond。
生命周期：随 LirCond；会话/行按入口或池管理。
依赖及注入：由 LirCond 注入；不反向拥有上游宿主。
对外接口：cond_group, cond_row, cond_rows, or_bind, conds, ind, bin_op, assign_op。
变化点：保持 object；写者收回 LirCond；view 只读。
模式：object（单元数据）。
为什么是它：LirCond 的职责单一，放在 LirCond 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirCond。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirCond -> ct_LirCond。

## ct_LirExpr

类型：ct_LirExpr
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirExpr 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirPrinter * p；实例方法 11、static 0。
不变量：2 个字段在 LirExpr 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirExpr。
生命周期：随 LirExpr；会话/行按入口或池管理。
依赖及注入：由 LirExpr 注入；不反向拥有上游宿主。
对外接口：kid, match_ternary, expr, expr_0, expr_1, expr_2, expr_3, expr_4, expr_5, expr_6, expr_7。
变化点：保持 object；写者收回 LirExpr；view 只读。
模式：object（单元数据）。
为什么是它：LirExpr 的职责单一，放在 LirExpr 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirExpr。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirExpr -> ct_LirExpr。

## ct_LirExprLeaf

类型：ct_LirExprLeaf
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirExprLeaf 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirPrinter * p；实例方法 9、static 0。
不变量：2 个字段在 LirExprLeaf 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirExprLeaf。
生命周期：随 LirExprLeaf；会话/行按入口或池管理。
依赖及注入：由 LirExprLeaf 注入；不反向拥有上游宿主。
对外接口：expr_8, expr_9, expr_10, expr_11, expr_12, expr_13, cast_operand_primary, cast, postfix_base。
变化点：保持 object；写者收回 LirExprLeaf；view 只读。
模式：object（单元数据）。
为什么是它：LirExprLeaf 的职责单一，放在 LirExprLeaf 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirExprLeaf。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirExprLeaf -> ct_LirExprLeaf。

## ct_LirPrinter

类型：ct_LirPrinter
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirPrinter 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirCond cond, struct ct_LirExpr ex 等 6 字段；实例方法 0、static 3。
不变量：6 个字段在 LirPrinter 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirPrinter。
生命周期：随 LirPrinter；会话/行按入口或池管理。
依赖及注入：由 LirPrinter 注入；不反向拥有上游宿主。
对外接口：static: init, try_body, emit。
变化点：保持 object；写者收回 LirPrinter；view 只读。
模式：object（单元数据）。
为什么是它：LirPrinter 的职责单一，放在 LirPrinter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirPrinter。
结构后果：字段保持：struct LowerSession * w; struct ct_LirCond cond; struct ct_LirExpr ex; struct ct_LirExprLeaf leaf; struct ct_LirStmt st; struct ct_LirStmtArm arm。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirPrinter -> ct_LirPrinter。

## ct_LirStmt

类型：ct_LirStmt
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirStmt 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirPrinter * p；实例方法 9、static 0。
不变量：2 个字段在 LirStmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirStmt。
生命周期：随 LirStmt；会话/行按入口或池管理。
依赖及注入：由 LirStmt 注入；不反向拥有上游宿主。
对外接口：block, cleanups, decl, stmt, stmts_only, ret, match_stmts, try_stmts, params。
变化点：保持 object；写者收回 LirStmt；view 只读。
模式：object（单元数据）。
为什么是它：LirStmt 的职责单一，放在 LirStmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirStmt。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirStmt -> ct_LirStmt。

## ct_LirStmtArm

类型：ct_LirStmtArm
文件：selfhost/ct-ast/emit/LirPrint.h.ct
分类：object
责任：LirStmtArm 位于 selfhost/ct-ast/emit/LirPrint.h.ct；字段：struct LowerSession * w, struct ct_LirPrinter * p；实例方法 11、static 0。
不变量：2 个字段在 LirStmtArm 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LirStmtArm。
生命周期：随 LirStmtArm；会话/行按入口或池管理。
依赖及注入：由 LirStmtArm 注入；不反向拥有上游宿主。
对外接口：stmt_0, stmt_1, stmt_2, stmt_3, stmt_4, stmt_5, stmt_6, stmt_7, stmt_8, stmt_9, stmt_10。
变化点：保持 object；写者收回 LirStmtArm；view 只读。
模式：object（单元数据）。
为什么是它：LirStmtArm 的职责单一，放在 LirStmtArm 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LirStmtArm。
结构后果：字段保持：struct LowerSession * w; struct ct_LirPrinter * p。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LirStmtArm -> ct_LirStmtArm。
