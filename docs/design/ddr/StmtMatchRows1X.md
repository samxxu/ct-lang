# DDR — StmtMatch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct，17 项。

## ct_StmtMatch

类型：ct_StmtMatch
文件：selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct
分类：object
责任：StmtMatch 位于 selfhost/ct-ast/grammar/StmtCore.h.ct,selfhost/ct-ast/grammar/StmtMatch.h.ct；字段：struct Stmt * e, int match_arm_pending, int in_match_arm 等 14 字段；实例方法 17、static 2。
不变量：14 个字段在 Stmt 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：Stmt。
生命周期：随 Stmt (g_pat; g_stmt_match is the host's own singleton)；会话/行按入口或池管理。
依赖及注入：由 Stmt (g_pat; g_stmt_match is the host's own singleton) 注入；不反向拥有上游宿主。
对外接口：expr_match_ahead, match_ahead, parse_match, parse_match_expr, pat_classify, pat_commit, pat_desc, pat_parse_atom, pat_parse_one, pat_parse_top, ppa_struct_pattern, ppa_variant …。
变化点：保持 object；写者收回 Stmt (g_pat; g_stmt_match is the host's own singleton)；view 只读。
模式：object（单元数据）。
为什么是它：StmtMatch 的职责单一，放在 Stmt (g_pat; g_stmt_match is the host's own singleton) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Stmt (g_pat; g_stmt_match is the host's own singleton)。
结构后果：字段保持：struct Stmt * e; int match_arm_pending; int in_match_arm; int yield_depth; int yield_expr[16]; int yield_line[16]; int yield_col[16]; int yield_count[16]; const char * yield_type[16]; const char * last_yield_type; int last_yield_expr; int last_yield_line; int last_yield_col; int last_yield_count。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_StmtMatch -> ct_StmtMatch。
