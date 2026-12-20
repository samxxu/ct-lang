# DDR — StmtUninit 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct，17 项。

## StmtUninitHost

类型：StmtUninitHost
文件：selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct
分类：object
责任：StmtUninit 位于 selfhost/ct-ast/grammar/StmtCore.type.ct,selfhost/ct-ast/grammar/StmtUninit.type.ct；字段：struct Stmt *e, const char *u_decl[48], int u_dline[48] 等 12 字段。
不变量：12 个字段由 StmtUninit 方法写；外部只读。
状态归属：StmtUninit。
生命周期：随 StmtUninit；会话/行按入口或池管理。
依赖及注入：由 StmtUninit 注入；不反向拥有上游宿主。
对外接口：del_base, del_take, u_reset, u_add, u_mark_lvalue, u_scan, uninit_check。
变化点：保持 object；写者收回 StmtUninit；view 只读。
模式：object（单元数据）。
为什么是它：StmtUninit 的职责单一，放在 StmtUninit 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 StmtUninit。
结构后果：字段保持：struct Stmt *e; const char *u_decl[48]; int u_dline[48]; int nu; const char *u_asg[48]; int na; const char *u_rd[48]; int nr; const char *u_addr[48]; int nx; const char *del_names[64]; int ndel。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：StmtUninitHost -> StmtUninitHost。
