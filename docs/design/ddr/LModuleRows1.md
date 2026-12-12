# DDR — LModule 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LModule.h.ct，17 项。

## ct_LmodBase

类型：ct_LmodBase
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：object
责任：LmodBase 是 selfhost/ct-ast/lir/LModule.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LmodBase 提供。
不变量：不持有状态；不复制 LmodBase 的字段；只做纯转发或名称锚点。
状态归属：LmodBase。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LmodBase 注入；不反向拥有上游宿主。
对外接口：lir_reserve;lir_type_kind;lir_add_int;lir_tmp_prefix;lmod_report。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LmodBase 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LmodBase。
结构后果：保持 none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LmodBase -> ct_LmodBase。

## ct_lshellrow

类型：ct_lshellrow
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LShellRow 位于 selfhost/ct-ast/lir/LModule.h.ct；字段：int kind, int unit, int node 等 6 字段；实例方法 0、static 0。
不变量：6 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LShellRow 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int kind; int unit; int node; int aux; int hdr; const char *text。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_lshellrow -> ct_lshellrow。
