# DDR — StmtCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.h.ct，17 项。

## LabelRow

类型：LabelRow
文件：selfhost/ct-ast/grammar/StmtCore.h.ct
分类：row
责任：LabelRow 位于 selfhost/ct-ast/grammar/StmtCore.h.ct；字段：const char *name, int line, int depth 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：LabelRow 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：const char *name; int line; int depth; int path[256]; char has[256]。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LabelRow -> LabelRow。

## ct_StmtDecl

类型：ct_StmtDecl
文件：selfhost/ct-ast/grammar/StmtCore.h.ct
分类：row
责任：StmtDecl 位于 selfhost/ct-ast/grammar/StmtCore.h.ct；字段：int static_decl, int for_init, int decl_attr；实例方法 0、static 0。
不变量：3 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：StmtDecl 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：int static_decl; int for_init; int decl_attr。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtDecl -> ct_StmtDecl。

## ct_StmtJump

类型：ct_StmtJump
文件：selfhost/ct-ast/grammar/StmtCore.h.ct
分类：row
责任：StmtJump 位于 selfhost/ct-ast/grammar/StmtCore.h.ct；字段：int break_base[256], int break_is_switch[256], int nbreak 等 5 字段；实例方法 0、static 0。
不变量：5 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：StmtJump 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：int break_base[256]; int break_is_switch[256]; int nbreak; int cont_base[256]; int ncont。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtJump -> ct_StmtJump。

## ct_StmtSlices

类型：ct_StmtSlices
文件：selfhost/ct-ast/grammar/StmtCore.h.ct
分类：row
责任：StmtSlices 位于 selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct ct_StmtUninit * uninit, struct ct_StmtControl * control, struct ct_StmtSwitch * switch_ 等 11 字段；实例方法 0、static 0。
不变量：11 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：StmtSlices 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：struct ct_StmtUninit * uninit; struct ct_StmtControl * control; struct ct_StmtSwitch * switch_; struct ct_StmtLoop * loop; struct ct_StmtMatch * match; struct ct_StmtDefer * defer; struct ct_StmtAgg * agg; struct ct_StmtOwn * own; struct ct_StmtBrace * brace; struct ct_StmtAssign * assign; struct ct_StmtSpecial * special。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtSlices -> ct_StmtSlices。

## ct_StmtWire

类型：ct_StmtWire
文件：selfhost/ct-ast/grammar/StmtCore.h.ct
分类：row
责任：StmtWire 位于 selfhost/ct-ast/grammar/StmtCore.h.ct；字段：struct Arena *arena, struct Lexer *lex, struct TokenStream stream 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：StmtWire 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ParseSupport *sup; struct Expr *ex。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtWire -> ct_StmtWire。
