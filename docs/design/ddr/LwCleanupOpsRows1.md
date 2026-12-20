# DDR — lir LwCleanupOps + LwCleanupWalk 批 1

> SH-179 / S7-02 拆分执行批 1（battle `s702-lowersession` 裁定 B）；
> selfhost/ct-ast/lir/CleanupPlanner.type.ct + lir/LwCleanupWalk.type.ct，2 项。

## LwCleanupOps

类型：LwCleanupOps
文件：selfhost/ct-ast/lir/CleanupPlanner.type.ct
分类：host
责任：承载 `CleanupPlanner.h.ct` 原属 `impl LowerSession` 的 11 个**有状态**
清理规划方法（`lw_materialise` / `lw_jump_cleanups` / `lw_return_cleanups` /
`lw_tail_cleanups` / `lw_sb_tail` / `lw_sb_release_stmt` / `lw_active_for_return` /
`lw_block_within` / `lw_func_has_cleanup` / `lw_add_cleanups_to_block` /
`lw_add_cleanups_to_stmt`），每具方法体只读 session 的 cursor / loops / flags
与 LIR 体。
不变量：只持 1 个字段 `struct LowerSession *s`；不复制任何上游字段；不持自有状态。
状态归属：全部状态仍在 `LowerSession`，host 只是同一个 session 的另一视角。
生命周期：进程级 rebind 槽 `g_lw_cleanup_ops`，每次调用前由
`CleanupPlanner::lw_cleanup_ops(w)` 写入 session 指针；**无 `get()`、无单例访问器**。
依赖及注入：`cl->m(...)` 由 `LowerStmt.h.ct` / `LowerExpr.h.ct` 调用；入口
`CleanupPlanner::lw_cleanup_ops` 返回 host 地址。
对外接口：11 个实例方法。
变化点：不再扩张；后续 LowerSession 收缩走 companion 路线（批 2+）。
模式：companion host（D-099 裁定二 / D-14③）。
为什么是它：21 个方法里只有 11 个真正携带状态；把它们放在 host 上既让
`LowerSession` 方法面下降，又不让新类型超过 type-cap 的新类型上限 12。
为什么不是更简单写法：单宿主收 21 个方法会撞 type-cap「新类型 ≤12 方法」硬红线
（D-067 B1-6），且 `--write-baseline` 拒绝为新债定基。
为什么不是别的模式：不做 row（方法面非 0，违反「row 是数据不是行为」）；
不做 singleton（会破坏 S7-04 的单例基线）。

## LwCleanupWalk

类型：LwCleanupWalk
文件：selfhost/ct-ast/lir/LwCleanupWalk.type.ct
分类：namespace
责任：承载两个 LIR 表达式遍历查询 `lw_cleanup_names` / `lw_cleanup_hands`
（原 `LwCleanupRec` trait 方法 `lw_lir_mentions` / `lw_lir_returns`），以**显式栈**
取代递归。
不变量：0 字段；只读 `LModule` 的表达式表；不持状态。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 `CleanupPlanner.h.ct` 以 `LwCleanupWalk::m(...)` 调用。
对外接口：`lw_cleanup_names`; `lw_cleanup_hands`。
变化点：若将来需要不同遍历规则，改这里不动 host。
模式：0 字段静态命名空间（ParseUtilOps / LwTypesNs1 先例）。
为什么是它：两个查询只读表达式表，不需要 session；而**自递归方法体**是自举
编译器唯一无法解析的形态（SH-213），所以改写成显式栈 + 文件级可达的 namespace
静态方法，彻底绕开该限制。
为什么不是更简单写法：保留 `impl LwCleanupRec for LwCleanupOps` 的自递归方法，
在自举编译器下无法解析（SH-213 同型）；只做前向声明也不行，发射器不加
`ct_lir_` 前缀。
为什么不是别的模式：不引入第三方栈容器（`Vec<int>` 在 LIR 层不可用），用定长
数组 + 上限即可——每个节点只入栈一次。
结构后果：`LowerSession` 方法面 **160 → 139**（`delta=-21`），`LwCleanupOps`
12 方法（≤12），`CleanupPlanner` 由 `row` 改 `host` 承载 8 个 stateless helper；
type-cap `--check` 绿；新增 1 个源单元（seed 125→126 .c）。
测试策略：`bash test/gates/s702_lower_session_batch1.sh`（6 断言）＋ 全量
`check-ast` ＋ `check-seed` 两轮逐字节。
C 名映射：`ct_lir_LowerSession_lw_materialise` 等 21 个符号消失，改由
`ct_lir_LwCleanupOps_*` / `ct_lir_CleanupPlanner_*` / `ct_lir_LwCleanupWalk_*`
承载（bootstrap 内部 ABI，非发布 ABI，S6-03② 先例）。
