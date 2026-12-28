# DDR — StmtUninit 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct，17 项。

> DG-09 阶段 II 第七片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct StmtUninitHost g_stmt_uninit;` 已删除；唯一实例由既有
> `StmtUninitNs::host()` 内 function-local `static struct StmtUninitHost`
> 持有（函数作用域，不计入 (a)/(b)；D-117 形态优先）。`host()` 的
> 名称、签名和可见性保持不变，`Stmt.h.ct` 的跨单元调用面不变；未新增
> 类型/字段/方法，12 个字段与 7 个实例方法不变；(b) 124 → 123，
> 且 `StmtUninitNs` 不再触及文件级可变名，`ns_stateful_types` 23 → 22。

## StmtUninitHost

类型：StmtUninitHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct
分类：object
责任：StmtUninit 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct；字段：struct Stmt *e, const char *u_decl[48], int u_dline[48] 等 12 字段。
不变量：12 个字段由 StmtUninit 方法写；外部只读。
状态归属：StmtUninit。
生命周期：进程期单例（`StmtUninitNs::host()` 内 function-local static）；随宿主调用经 `host()` 取得。
依赖及注入：由 StmtUninit 注入；不反向拥有上游宿主。
对外接口：del_base, del_take, u_reset, u_add, u_mark_lvalue, u_scan, uninit_check。
变化点：保持 object；写者收回 StmtUninit；view 只读。
模式：object（单元数据）。
为什么是它：StmtUninit 的职责单一，放在 StmtUninit 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtUninit。
结构后果：字段保持：struct Stmt *e; const char *u_decl[48]; int u_dline[48]; int nu; const char *u_asg[48]; int na; const char *u_rd[48]; int nr; const char *u_addr[48]; int nx; const char *del_names[64]; int ndel；唯一实例从文件作用域移入 `StmtUninitNs::host()` 的 function-local static，不新增文件作用域持有槽。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtUninitHost -> StmtUninitHost。
