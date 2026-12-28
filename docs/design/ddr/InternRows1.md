# DDR — Intern 行批 1

> S0.5-02 W1；selfhost/ct-ast/source/Intern.h.ct，17 项。
> DG-09i（D-117 (a)，battle `sh209-dg09-ab` 判 B）后：状态落回 `Intern`，实例由
> `Intern::get()` 内 function-local `static` 持有；`(a)` 5 → 0，`(b)` 130 → 130。

## Intern

类型：Intern
文件：selfhost/ct-ast/source/Intern.h.ct
分类：object
责任：Intern 是 `source/Intern.h.ct` 的池状态宿主：保留 `int unused` 占位，并持有 `#c-name` 表游标 `ct_dir_ncname` 与开放寻址池的 `iset`/`ilen`/`icap`/`icount`。
不变量：五个 D-117 (a) 文件级定义已删除；唯一实例由 `Intern::get()` 内 function-local `static` 持有（函数作用域，不计入 (a)/(b)）；文件级仅保留 D-117 (b) 的 `g_ct_dir_cnames` 表。
状态归属：池状态归 Intern 自有；`g_ct_dir_cnames` 是 (b) 登记行，本轮未动。
生命周期：进程期单例（`get()` 局部 static）；`InternNs::reset()` 清空槽表并归零计数。
依赖及注入：无外部注入；由 `InternNs` 静态方法及三个 free `ct_dir_cname_*` 入口经 `Intern::get()` 访问。
对外接口：get。
变化点：保持单一 `get()` 静态；不新增文件级持有槽/类型/方法名。
模式：singleton-instance（`get()` 内 function-local static）。
为什么是它：Intern 是既有记录，`get()` 形态满足 D-117“形态优先”，(b) 不涨。
为什么不是更简单写法：文件作用域值/句柄会新增 (b) 行，违反形态优先规则。
为什么不是别的模式：不新增类型；不因省事走 per-record +1 分支。
结构后果：字段 `int unused; int ct_dir_ncname; char **iset; int *ilen; int icap; int icount;`。
测试策略：`tools/intern_state_check.py`（24 例自测）；`test/ast/p209_intern_state.sh`；`check-ast` 19 门全绿。
C 名映射：Intern -> Intern。

## InternNs

类型：InternNs
文件：selfhost/ct-ast/source/Intern.h.ct
分类：namespace
责任：InternNs 是 0 字段静态命名空间；`hash`/`grow`/`put`/`intern`/`intern_len`/`join`/`reset` 仍是静态方法，内部经 `Intern::get()` 访问记录状态。
不变量：无自有字段；方法名/签名与 773 处 `InternNs::` 调用面不变；不引用文件级可变全局。
状态归属：无自有状态（池状态在 Intern 单例）。
生命周期：静态方法无实例。
依赖及注入：由 Intern 单例提供状态；不反向拥有上游宿主。
对外接口：hash;intern;intern_len;join;reset。
变化点：不新增字段；不把 static 方法改为实例方法（D-116）；不删 InternNs（避免改 773 处调用面）。
模式：0 字段静态命名空间。
为什么是它：保留既有调用面，满足 D-117 只要求 (a) 定义清零的最小改造。
为什么不是更简单写法：删 InternNs 会改调用面，超出本片范围。
为什么不是别的模式：不复制状态到 InternNs；不新增第二个单例。
结构后果：0 字段（空结构体/占位）。
测试策略：`tools/intern_state_check.py`；`test/ast/p209_intern_state.sh`；`check-ast` 19 门全绿。
C 名映射：InternNs -> InternNs。
