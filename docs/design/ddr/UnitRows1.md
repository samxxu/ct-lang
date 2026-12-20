# DDR — Unit 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/Unit.type.ct，17 项。

## Unit

类型：Unit
文件：selfhost/ct-ast/program/Unit.type.ct
分类：row
责任：Unit 位于 selfhost/ct-ast/program/Unit.type.ct；字段：char *path, const char *base, const char *ns 等 31 字段。
不变量：31 个字段由 UnitTable 方法写；外部只读，计数与容量成对。
状态归属：UnitTable。
生命周期：随 UnitTable；会话/行按入口或池管理。
依赖及注入：由 UnitTable 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 UnitTable；view 只读。
模式：row（单元数据）。
为什么是它：Unit 的职责单一，放在 UnitTable 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 UnitTable。
结构后果：字段保持：char *path; const char *base; const char *ns; const char *nsprefix; char *dep; int *depu; int ndep; int depcap; int prog; int is_hdr; int is_map; int has_shim; char *shim_dir; char *shim_h; char *shim_c; int fn_start; int fn_end; int tr_start; int tr_end; int call_start; int call_end; int node_start; int node_end; int has_outconv; int has_argtemp; int has_stmt_expr; int has_agginit; int has_anon_typedef; unsigned long digest; int builtin_map_used; int atomic_used。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Unit -> Unit。
