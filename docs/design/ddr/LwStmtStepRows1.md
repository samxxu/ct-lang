# DDR — lir LwStmtStep 批 4

> SH-179 / S7-02 拆分执行批 4（沿用批 2/3 的 `lwstep-trait-host` 形态）；
> selfhost/ct-ast/lir/LowerStmt.type.ct，1 项。

## LwStmtStep

类型：LwStmtStep
文件：selfhost/ct-ast/lir/LowerStmt.type.ct
分类：host
责任：承载原 `impl LwStmtRec for LowerSession`（410-1538，**19 个方法**）的全部
语句派发：`lw_block_finish` / `lw_block_stmt` / `lw_emit_hoists` / `lw_fill_block` /
`lw_hoist_for` / `lw_one_stmt` / `lw_stmt_case` / `lw_stmt_decl` / `lw_stmt_decls` /
`lw_stmt_do` / `lw_stmt_expr` / `lw_stmt_for` / `lw_stmt_foreach` / `lw_stmt_if` /
`lw_stmt_label` / `lw_stmt_loop` / `lw_stmt_ret` / `lw_stmt_switch` / `lw_stmt_while`。
不变量：1 个字段 `struct LowerSession *s`；不复制上游字段；不持自有状态。
状态归属：全部状态仍在 `LowerSession`。
生命周期：进程级 `g_lw_stmt_step`，由 `LwStmtStep::lwstmt_step(w)` 写入 session
指针；**无 `get()`**。
依赖及注入：宿主外调用点以 `struct LwStmtStep *lwstmt = LwStmtStep::lwstmt_step(self);`
绑定后调用 `lwstmt->m(...)`；宿主内部经 `self->s` 访问 session，并调 `self->m(...)`
派发同宿主方法。
对外接口：`pub trait LwStmtRec` 的 19 个方法（**声明随宿主迁到本单元**）。
变化点：不再增删。
模式：host + trait 前向声明（`use LwStmtRec`）。
为什么是它：与批 2/3 同因——19 个方法互相调用，且 Ct 的固有 impl **没有方法
前向声明**，`use` 到宿主的 trait proto 就是那份缺失的声明。
为什么不是更简单写法：只迁部分方法不行——`use Trait` 要求实现该 trait 的**全部**
方法，这正是批 4 比批 2/3 更早卡住的原因（早期按 8 个方法迁，报
`trait method 'lw_block_finish' is not implemented for struct 'LwStmtStep'`）。
为什么不是别的模式：不做 row；不做 singleton；不用 `ct_` 前缀（vtable 符号错位）。
**规模更正**：本批初判为「8 方法 / 465 行」，实为 **19 方法 / 约 1129 行 / 377 处
`self->`**。误判来自把 `lw_stmt_decl` 内部的嵌套块当作 impl 收尾；正确判定方式是用
`tools/p85_inventory.py` 列 owner=LowerSession 的方法行号，或用「最后一个 trait 方法
的闭合 + 1」确定 impl 终点。
结构后果：`LowerSession` 方法面 **105 → 86**（`delta=-74` 累计）；
`LwStmtStep` 20 方法（入口 + 19 trait 方法），在
`tools/gates/type-cap-baseline.tsv` 钉 `lir LwStmtStep host 1 20`。
测试策略：`bash test/gates/s702_lower_session_batch4.sh`（6 断言）＋ 全量
`check-ast` ＋ `check-seed` 两轮逐字节。
C 名映射：`ct_lir_LowerSession_lw_one_stmt` 等 19 个符号消失，改由
`ct_lir_LwStmtStep_lw_*` 承载。
