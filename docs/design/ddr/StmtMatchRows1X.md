# DDR — StmtMatch 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtMatch.type.ct，17 项。
> DG-09 阶段 II 第二片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct StmtMatchHost g_stmt_match;` 已删除；唯一实例由既有
> `StmtMatchNs::host()` 内 function-local `static struct StmtMatchHost` 持有
> （函数作用域，不计入 (a)/(b)；D-117 形态优先）。`StmtMatchNs::host()` 的
> 名/签名与跨单元调用面不变；未新增 `StmtMatchHost::get()`、未新增类型/字段、
> 未改 14 字段与 11 个实例方法；`(b)` 129 → 128。同文件 `g_pat` 属本片范围外，
> 保持文件作用域。

## StmtMatchHost

类型：StmtMatchHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtMatch.type.ct
分类：object
责任：StmtMatch 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtMatch.type.ct；字段：struct Stmt * e, int match_arm_pending, int in_match_arm 等 14 字段。
不变量：14 个字段由 Stmt 方法写；外部只读。
状态归属：Stmt；唯一实例由 StmtMatchNs::host() 内 function-local static 持有。
生命周期：进程期单例（`StmtMatchNs::host()` 内 function-local static）。
依赖及注入：Stmt.h.ct 经既有 `StmtMatchNs::host()` 取得同一实例；不反向拥有上游宿主。
对外接口：expr_match_ahead, match_ahead, parse_match, parse_match_expr, pat_classify, pat_commit, pat_desc, pat_parse_atom, pat_parse_one, pat_parse_top, ppa_struct_pattern, ppa_variant …。
变化点：保持 object；不新增文件作用域持有槽；不新增 `StmtMatchHost::get()`；不把 static 方法改为经实例句柄调用（D-116）。
模式：object（singleton-instance，host() 内 function-local static）。
为什么是它：StmtMatch 的职责单一，放在 Stmt 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不新增 `StmtMatchHost::get()`（会新增记录方法面）；不迁移范围外的 `g_pat`。
结构后果：字段保持：struct Stmt * e; int match_arm_pending; int in_match_arm; int yield_depth; int yield_expr[16]; int yield_line[16]; int yield_col[16]; int yield_count[16]; const char * yield_type[16]; const char * last_yield_type; int last_yield_expr; int last_yield_line; int last_yield_col; int last_yield_count。
测试策略：`tools/stmtmatch_state_check.py`；`test/ast/p209_stmtmatch_state.sh`；check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtMatchHost -> StmtMatchHost。
