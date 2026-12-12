# DDR — StmtSwitch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtDefer.h.ct,selfhost/ct-ast/grammar/StmtLoop.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct，17 项。

## Stmt

类型：Stmt
文件：selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtDefer.h.ct,selfhost/ct-ast/grammar/StmtLoop.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct
分类：object
责任：Stmt 位于 selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/Stmt.h.ct,selfhost/ct-ast/grammar/StmtDefer.h.ct,selfhost/ct-ast/grammar/StmtLoop.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct,selfhost/ct-ast/grammar/StmtSwitch.h.ct；字段：struct ct_StmtWire wire, struct ct_StmtJump jump, struct ct_StmtDecl decl 等 4 字段；实例方法 1、static 1。
不变量：4 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt (g_pat owner per shared-state.tsv; ct_MatchArmNs, ct_MatchGroupNs and ct_StmtMatchNs are non-owners; g_stmt is Stmt's own singleton)；会话/行按入口或池管理。
依赖及注入：由 Stmt (g_pat owner per shared-state.tsv; ct_MatchArmNs, ct_MatchGroupNs and ct_StmtMatchNs are non-owners; g_stmt is Stmt's own singleton) 注入；不反向拥有上游宿主。
对外接口：is_decl_start,parse_block,parse_stmt,ps_if,ps_while,ps_for,ps_switch,parse_branch,parse_decl_node,parse_type_class_decl,stmt_static_trait_value_ahead,stmt_type_class_probe,stmt_type_class_host,string_raw_write_check,parse_expr_stmt_node,closure_global_init,autodrop_append,jump_push,jump_pop,range_bound,range_element_bad_text,range_element_bad,kw_paren_ahead,pf_foreach_container_elem,pat_bind_finish,pm_subject,pm_alloc_cover,pm_arm_cover,pme_subject,pme_arm_value,pme_arm_asg,ensure_label_capacity,ensure_goto_capacity。
变化点：保持 object；写者收回 Stmt (g_pat owner per shared-state.tsv; ct_MatchArmNs, ct_MatchGroupNs and ct_StmtMatchNs are non-owners; g_stmt is Stmt's own singleton)；view 只读。
模式：object（单元数据）。
为什么是它：Stmt 的职责单一，放在 Stmt (g_pat owner per shared-state.tsv; ct_MatchArmNs, ct_MatchGroupNs and ct_StmtMatchNs are non-owners; g_stmt is Stmt's own singleton) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt (g_pat owner per shared-state.tsv; ct_MatchArmNs, ct_MatchGroupNs and ct_StmtMatchNs are non-owners; g_stmt is Stmt's own singleton)。
结构后果：字段保持：struct ct_StmtWire wire; struct ct_StmtJump jump; struct ct_StmtDecl decl; struct ct_StmtSlices slices。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Stmt -> Stmt。
