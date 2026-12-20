# DDR — lir LwTypesStep 批 3

> SH-179 / S7-02 拆分执行批 3（沿用批 2 裁定的 `lwstep-trait-host` 形态）；
> selfhost/ct-ast/lir/LowerTypes.type.ct，1 项。

## LwTypesStep

类型：LwTypesStep
文件：selfhost/ct-ast/lir/LowerTypes.type.ct
分类：host
责任：承载原 `impl LwTypesRec for LowerSession` 的 8 个类型侧查询
（`lw_adt_owns` / `lw_ret_is_fresh` / `lw_ret_unsafe_place` / `lw_spelling_glue` /
`lw_struct_needs_init` / `lw_tir_rhs_place` / `lw_vptr_items` / `lw_vptr_stmts`）。
方法体只读类型表与表达式表，并调用 `LowerSession` 的其它方法。
不变量：1 个字段 `struct LowerSession *s`；不复制上游字段；不持自有状态。
状态归属：全部状态仍在 `LowerSession`。
生命周期：进程级 `g_lw_types_step`，由 `LwTypesStep::lwtypes_step(w)` 写入
session 指针；**无 `get()`**。
依赖及注入：外部调用点（`LowerTypes` / `LowerExpr` / `LowerStmt` / `LirPrint`）
以 `struct LwTypesStep *lwtypes = LwTypesStep::lwtypes_step(self);` 绑定后调用
`lwtypes->m(...)`；宿主内部经 `self->s` 访问 session。
对外接口：`pub trait LwTypesRec` 的 8 个方法。
变化点：不再增删；后续 LowerSession 收缩走 companion 路线（批 4+）。
模式：host + trait 前向声明（`use LwTypesRec`）。
为什么是它：与批 2 同因——这 8 个方法互相调用，且 Ct 的固有 impl **没有方法
前向声明**（`inst_inherent_method` 只扫活 arena）。`use` 到宿主上的 trait
proto 就是那份缺失的前向声明。
为什么不是更简单写法：拆成多个 `impl LowerSession` 块不减 `LowerSession`
的方法面；改成显式 session 首参的 static 要重写全部调用点。
为什么不是别的模式：不做 row（方法面非 0）；不做 singleton；不以 `ct_` 前缀
命名（vtable 符号发射错位）。
**与批 2 的差异**：本批把 `LwTypesRec` 的声明从 `LowerSession.h.ct` **搬到
`LowerTypes.h.ct`**（宿主所在单元），这样宿主可以 `use` 自己的 trait 而无需
跨单元引入；批 2 的 `LwExprRec` 因为要引用 `LwExprNs` 而整体落在
`LowerExpr.h.ct`。
结构后果：`LowerSession` 方法面 **113 → 105**（`delta=-55` 累计）；
`LwTypesStep` 9 方法（入口 + 8 个 trait 方法），type-cap 在基线内不需新增行。
测试策略：`bash test/gates/s702_lower_session_batch3.sh`（6 断言）＋ 全量
`check-ast` ＋ `check-seed` 两轮逐字节。
C 名映射：`ct_lir_LowerSession_lw_vptr_stmts` 等 8 个符号消失，改由
`ct_lir_LwTypesStep_lw_*` 承载。
