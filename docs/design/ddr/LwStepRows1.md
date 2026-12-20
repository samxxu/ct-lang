# DDR — lir LwStep 批 2

> SH-179 / S7-02 拆分执行批 2（battle `lwstep-resolve` 裁定
> `lwstep-trait-host`）；selfhost/ct-ast/lir/LowerExpr.type.ct，1 项。

## LwStep

类型：LwStep
文件：selfhost/ct-ast/lir/LowerExpr.type.ct
分类：host
责任：承载原 `impl LwExprRec for LowerSession` 的 24 个派发方法（含
`lw_expr` / `lw_expr_body` / `lw_expr_actual` / `lw_expr_kid` 与全部 `lw_eb_*`），
外加 `lw_step` 入口和 `LwStepOps` trait 的 26 条 proto。方法体只读
session 的 cursor / flags / walk / hooks 与 LIR 体，并调用 `LowerSession`
的其它方法。
不变量：1 个字段 `struct LowerSession *s`；不复制上游字段；不持自有状态。
状态归属：全部状态仍在 `LowerSession`。
生命周期：进程级 `g_lw_step`，由 `LwStep::lw_step(w)` 写入 session 指针；
**无 `get()`**。
依赖及注入：`LowerStmt.h.ct` / `Lower.h.ct` 以
`struct LwStep *lwstep = LwStep::lw_step(self);` 绑定后调用
`lwstep->m(...)`；回调边（`hooks.cb_expr` 等）接收者仍是 session。
对外接口：`pub trait LwStepOps` 的 26 个方法。
变化点：不再增删；后续 LowerSession 收缩走 companion 路线（批 3+）。
模式：host + trait 前向声明（`use LwStepOps`）。
为什么是它：这 26 个方法**互相递归成环**（`lw_expr` → `lw_expr_body` →
`lw_eb_*` → `lw_expr_actual` / `lw_expr_kid` → `lw_expr`），而 Ct 的**固有
impl 块没有方法前向声明**——调用点必须能在调用时于 arena 中检索到已登记的
N_METHOD 节点（`grammar/ExprInstantiate.type.ct:697` `inst_inherent_method` 扫描
活 arena；`grammar/Parser.h.ct:6764` 只在方法体解析完才把节点挂到父 N_IMPL
上）。所以任何线性顺序都无法同时满足环上所有「先声明后调用」。
**trait 的 proto 就是语言缺失的那份前向声明**（`docs/design/ref3c-o70-rulings.md:350`
同一裁定），这也是批 1 的递归查询能存活的原因。
为什么不是更简单写法：把 26 个方法拆成多个 `impl LowerSession` 块只改块数、
不减 `LowerSession` 的 26 个方法面；改成「显式 session 首参的 static」要重写
156 处调用点，比本方案更大。
为什么不是别的模式：不做 row（方法面非 0）；不做 singleton；不以 `ct_` 前缀
命名宿主——实测 `ct_*` 类型会让 vtable 符号发射错位
（`ct_ct_Step_StepOps_vtable` vs 声明的 `ct_Step_StepOps_vtable`）。
结构后果：`LowerSession` 方法面 **139 → 113**（`delta=-47`，含批 1 的 -21 与
本批 -26）；`LwStep` 27 方法（`lw_step` 入口 + 26 个 trait 方法），在
`tools/gates/type-cap-baseline.tsv` 新增 `lir LwStep host 1 27` 钉住——它是
**迁移结果**而非新增行为面，钉住后仍受 only-down 约束。
测试策略：`bash test/gates/s702_lower_session_batch2.sh`（6 断言）＋ 全量
`check-ast` ＋ `check-seed` 两轮逐字节。
C 名映射：`ct_lir_LowerSession_lw_expr` 等 26 个符号消失，改由
`ct_lir_LwStep_lw_*` 承载（vtable 派发）；bootstrap 内部 ABI，非发布 ABI。
