# DDR — LirExpect 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LirExpect.type.ct，17 项。
> DG-09 阶段 II 第五片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct LverNs1 g_lver1_state;` 已删除；唯一实例由既有
> `LverNs1::get()` 内 function-local `static struct LverNs1` 持有
> （函数作用域，不计入 (a)/(b)；D-117 形态优先）。`get()` 的名/签名与
> 跨单元调用面不变；未新增类型/字段/方法，2 个字段与 12 个实例方法不变；
> 同单元的 `g_lver2_view` 为范围外的 (b) owner view，保持文件作用域；
> `(b)` 126 → 125。

## LirExpect

类型：LirExpect
文件：selfhost/ct-ast/lir/LirExpect.type.ct
分类：row
责任：LirExpect 位于 selfhost/ct-ast/lir/LirExpect.type.ct；字段：int kind, int origin。
不变量：2 个字段由 LverNs1 方法写；外部只读。
状态归属：LverNs1。
生命周期：随 LverNs1；会话/行按入口或池管理。
依赖及注入：由 LverNs1 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LverNs1；view 只读。
模式：row（单元数据）。
为什么是它：LirExpect 的职责单一，放在 LverNs1 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LverNs1。
结构后果：字段保持：int kind; int origin。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirExpect -> LirExpect。

## LverNs1

类型：LverNs1
文件：selfhost/ct-ast/lir/LirExpect.type.ct
分类：object
责任：LIR 校验器的错误/静默计数器 owner（`errors`、`quiet`），12 个静态入口转为实例方法；`struct LModule *l` 参数保留。
不变量：`errors`/`quiet` 只由 LverNs1 方法写；LverNs2 是只读 view，不得复制这两个字段。
状态归属：LverNs1（单例）；唯一实例由 `LverNs1::get()` 内 function-local static 持有。
生命周期：进程期单例（`LverNs1::get()` 内 function-local static）；verify 入口重置 `errors`。
依赖及注入：LModule 经方法参数注入；不反向拥有。
对外接口：ct_lir_verify_set_quiet、lfail、lver_active、lver_argtemp、lver_cmp、lver_declared、lver_drop_object、lver_expect、lver_fault、lver_loop_kind、lver_scope_kind、lver_scope_parent（12 实例）+ get。
变化点：S4-01b：0 字段 namespace -> 单例实例；44 调用点（LirExpect 42 + Lower 2）改 `loc->method`（局部接收者，SH-182）。
模式：singleton-instance。
为什么是它：错误计数与静默开关是跨入口共享的单一状态，必须唯一 owner。
为什么不是更简单写法：散落的 `g_lir_errors` 会让 LverNs2 复制第二份计数。
为什么不是别的模式：不做多实例；校验会话每进程一次。
结构后果：`int errors; int quiet;` + `get()`；12 实例方法；唯一实例从文件作用域移入 `LverNs1::get()` 的 function-local static；不新增文件作用域持有槽。
测试策略：check-ast 0 failed；verify 负例；type-cap 目标行按实测（D-094）。
C 名映射：LverNs1 -> LverNs1。

## LverNs2

类型：LverNs2
文件：selfhost/ct-ast/lir/LirExpect.type.ct
分类：object
责任：LverNs1 的只读 view；10 个静态入口转 view 方法，只经 `owner` 读取，不写 `errors`/`quiet`。
不变量：`struct LverNs1 *owner` 非空且唯一；不复制 owner 字段。
状态归属：LverNs1。
生命周期：随 LverNs1；无独立状态。
依赖及注入：owner 显式注入。
对外接口：lver_* 只读查询（10 实例）。
变化点：S4-01b：0 字段 namespace -> owner view；18 调用点（LirExpect 16 + Lower 2）。
模式：view（只读）。
为什么是它：查询与计数分开，view 不能制造第二份错误计数。
为什么不是更简单写法：把查询并入 owner 会让 view 写穿风险回到单类。
为什么不是别的模式：不做第二个 singleton。
结构后果：`struct LverNs1 *owner;` + 10 实例方法。
测试策略：check-ast 0 failed；check-oo-view 读写 0；type-cap 目标行（D-094）。
C 名映射：LverNs2 -> LverNs2。
