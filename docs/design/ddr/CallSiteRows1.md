# DDR — CallSite 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/CallSite.h.ct，17 项。

## CallSite

类型：CallSite
文件：selfhost/ct-ast/grammar/CallSite.h.ct
分类：row
责任：CallSite 位于 selfhost/ct-ast/grammar/CallSite.h.ct；字段：char io_names[4096][64], int io_owner[4096], int io_known[4096] 等 13 字段；实例方法 0、static 0。
不变量：13 个字段在 Parser 生命周期内一致；计数/容量成对；写者唯一。
状态归属：Parser。
生命周期：随 Parser；会话/行按入口或池管理。
依赖及注入：由 Parser 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（单元数据）。
为什么是它：CallSite 的职责单一，放在 Parser 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：char io_names[4096][64]; int io_owner[4096]; int io_known[4096]; int io_line[4096]; int nio; int call_line; int call_col; int * arg_line; int * arg_col; int argcap; int narg_pos; int arg_base; int fnval_ok。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：CallSite -> CallSite。
