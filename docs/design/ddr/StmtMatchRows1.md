# DDR — StmtMatch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtMatch.h.ct，17 项。

## PatBind

类型：PatBind
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：row
责任：PatBind 是 StmtMatch 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Stmt 下有效 id；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Stmt 方法；无新 get/singleton。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：PatBind 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：const char * name; const char * type; const char * path。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PatBind -> PatBind。

## PatCtx

类型：PatCtx
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：row
责任：PatCtx 是 StmtMatch 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Stmt 下有效 id；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Stmt 方法；无新 get/singleton。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：PatCtx 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：int adt; const char * subject_type; int is_ptr; int non_adt; int bind_head; struct PatGroup * grp; int ngrp; int grpcap; const char ** bname; const char ** btype; const char ** bpa。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PatCtx -> PatCtx。

## PatGroup

类型：PatGroup
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：object
责任：PatGroup 是 StmtMatch 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 PatGroup 下有效 id；写者唯一。
状态归属：PatGroup。
生命周期：随 PatGroup；会话/行按入口或池管理。
依赖及注入：由 PatGroup 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 PatGroup 方法；无新 get/singleton。
变化点：保持 object；写者收回 PatGroup；view 只读。
模式：object（单元数据）。
为什么是它：PatGroup 的职责单一，放在 PatGroup 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PatGroup。
结构后果：字段保持：char * conds; int condlen; int condcap; char * sig; int siglen; int sigcap; int root_form; int root_variant; struct PatBind * binds; int nbinds; int bcap。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PatGroup -> PatGroup。

## ct_MatchArmNs

类型：ct_MatchArmNs
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：object
责任：MatchArmNs 是 StmtMatch 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper) 下有效 id；写者唯一。
状态归属：Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper)。
生命周期：随 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper)；会话/行按入口或池管理。
依赖及注入：由 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper) 方法；无新 get/singleton。
变化点：保持 object；写者收回 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper)；view 只读。
模式：object（单元数据）。
为什么是它：MatchArmNs 的职责单一，放在 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper)。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MatchArmNs -> ct_MatchArmNs。
