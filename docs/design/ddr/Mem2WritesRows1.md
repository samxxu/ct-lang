# DDR — Mem2Writes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Mem2Writes.type.ct，17 项。

## Mem2Writes

类型：Mem2Writes
文件：selfhost/ct-ast/grammar/Mem2Writes.type.ct
分类：object
责任：`Mem2Writes` 是 mem2 写汇总（REQ-MEM-2 S7）的运行期记录：两个 `Vec` 表 `args_tbl`/`calls_tbl` 由 `get()` 内 function-local `static` 持有，记录字段 `args`/`calls` 指向它们；`Mem2WritesNs` 的 11 个 helper 是读写的入口。
不变量：`args`/`calls` 在每次 `get()` 时指向同一对进程期表；`mem2_add_arg`/`mem2_add_call` 用 `CAP_LIMIT` 守卫后 `push`，失败返回 -1；`mem2_finish_unit` 只按 `fn_start`/`fn_end` 过滤后读表。
状态归属：记录自身（`args`/`calls` 指针）+ `get()` 的函数作用域表；**无**文件作用域持有槽。
生命周期：进程期唯一（一次编译一个程序）；表从不释放（与 arena 同规则）。
依赖及注入：`impl Mem2Writes { pub static struct Mem2Writes *get(void) }` 是唯一访问器；它是 `pub static`，调用点一律静态路径，不经实例句柄（D-116）。
对外接口：get（`Mem2WritesNs` 的 11 个 static helper 保持不变）。
变化点：DG-09 第八片把 `mem2_args`/`mem2_calls` 两条 (a) 文件级定义收进本记录（battle `sh209-dg09-ab` 判 B，D-117 形态优先）。
模式：singleton instance（`Mem2Writes::get()` 内 function-local static；D-117 L48 不计 (a)/(b)）。
为什么是它：这两个表原本就是进程期唯一的 mem2 运行状态，归到既有的 `Mem2Writes` 记录不必新增类型，也不新增 `(b)` 持有槽。
为什么不是更简单写法：把表留在文件级正是 DG-09 (a) 债务本身；按值字段 `Vec<struct ct_mem2_arg>` 会因 `pub struct` 的导出面引用非 `pub` 行类型被 ShellWriter 拒绝（E-TYPE-003），故字段改持指针、表本体留在 `get()` 的函数作用域。
为什么不是别的模式：不做多实例（mem2 汇总按进程/单程序）；不新增文件作用域 `struct Mem2Writes g_mem2writes;` 或句柄（那会让 `(b)` +1）。
结构后果：`int unused` + 两个指针字段；`args`/`calls` 是 `Vec<struct ct_mem2_arg> *` / `Vec<struct ct_mem2_call> *`；生成的 `ct_grammar_Mem2Writes_get()` 内是三个函数作用域 `static`。
测试策略：`tools/mem2writes_state_check.py`（18 例自测）+ `test/ast/p209_mem2writes_state.sh`（形状 / 审计事实 / dg09 a·b·register / mem2 错误夹具 5 项 / `s7_mem2_probe.sh` / readonly 夹具 C 与 seed 逐字节）；check-ast。
C 名映射：Mem2Writes -> Mem2Writes。

## ct_mem2_arg

类型：ct_mem2_arg
文件：selfhost/ct-ast/grammar/Mem2Writes.type.ct
分类：row
责任：Mem2Arg 位于 selfhost/ct-ast/grammar/Mem2Writes.type.ct；字段：int caller, int cparam, int callee 等 5 字段。
不变量：5 个字段由 Mem2WritesNs 方法经 Mem2Writes::get() 写入；外部只读。
状态归属：Mem2Writes（`Mem2Writes::get()` 单例的 `args` 表）。
生命周期：随 Mem2Writes 单例（进程期）；行按入口追加。
依赖及注入：由 Mem2WritesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Mem2WritesNs；view 只读。
模式：row（单元数据）。
为什么是它：Mem2Arg 的职责单一，放在 Mem2WritesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Mem2WritesNs。
结构后果：字段保持：int caller; int cparam; int callee; int argpos; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_mem2_arg -> ct_mem2_arg。

## ct_mem2_call

类型：ct_mem2_call
文件：selfhost/ct-ast/grammar/Mem2Writes.type.ct
分类：row
责任：Mem2Call 位于 selfhost/ct-ast/grammar/Mem2Writes.type.ct；字段：int caller, int callee, int line。
不变量：3 个字段由 Mem2WritesNs 方法经 Mem2Writes::get() 写入；外部只读。
状态归属：Mem2Writes（`Mem2Writes::get()` 单例的 `calls` 表）。
生命周期：随 Mem2Writes 单例（进程期）；行按入口追加。
依赖及注入：由 Mem2WritesNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Mem2WritesNs；view 只读。
模式：row（单元数据）。
为什么是它：Mem2Call 的职责单一，放在 Mem2WritesNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Mem2WritesNs。
结构后果：字段保持：int caller; int callee; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_mem2_call -> ct_mem2_call。
