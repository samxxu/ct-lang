# DDR — StmtMatch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtMatch.h.ct，17 项。

## PatBind

类型：PatBind
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：row
责任：PatBind 位于 selfhost/ct-ast/grammar/StmtMatch.h.ct；字段：const char * name, const char * type, const char * path；实例方法 0、static 0。
不变量：3 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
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
责任：PatCtx 位于 selfhost/ct-ast/grammar/StmtMatch.h.ct；字段：int adt, const char * subject_type, int is_ptr 等 16 字段；实例方法 0、static 0。
不变量：16 个字段在 Stmt 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt；会话/行按入口或池管理。
依赖及注入：由 Stmt 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Stmt；view 只读。
模式：row（单元数据）。
为什么是它：PatCtx 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt。
结构后果：字段保持：int adt; const char * subject_type; int is_ptr; int non_adt; int bind_head; struct PatGroup * grp; int ngrp; int grpcap; const char ** bname; const char ** btype; const char ** bpath; int nbind; int bcap; const char * arm_conds; const char * arm_sig; const char * cbase。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：PatCtx -> PatCtx。

## PatGroup

类型：PatGroup
文件：selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：object
责任：PatGroup 位于 selfhost/ct-ast/grammar/StmtMatch.h.ct；字段：char * conds, int condlen, int condcap 等 11 字段；实例方法 12、static 0。
不变量：11 个字段在 PatGroup 生命周期内一致；计数/容量成对；写者唯一。
状态归属：PatGroup。
生命周期：随 PatGroup；会话/行按入口或池管理。
依赖及注入：由 PatGroup 注入；不反向拥有上游宿主。
对外接口：pat_buf_put, pat_cond_add, pat_group_bind_add, pat_group_clear, pat_group_copy, pat_group_init, pat_groups_alloc, pat_groups_append, pat_groups_clear, pat_groups_copy, pat_root_set, pat_sig_add。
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
责任：MatchArmNs 是 selfhost/ct-ast/grammar/StmtMatch.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 Stmt 提供。
不变量：不持有状态；不复制 Stmt 的字段；只做纯转发或名称锚点。
状态归属：Stmt。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper) 注入；不反向拥有上游宿主。
对外接口：pat_int_base; pat_char_value; pat_group_variant; pat_group_mention; pat_group_catch; pat_arm_finish; pat_cond_bind_ok。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：MatchArmNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt (shared-state.tsv owner of g_pat; ct_MatchArmNs is a non-owner helper)。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_MatchArmNs -> ct_MatchArmNs。
