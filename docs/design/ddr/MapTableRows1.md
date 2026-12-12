# DDR — MapTable 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/MapTable.h.ct，17 项。

## Call

类型：Call
文件：selfhost/ct-ast/program/MapTable.h.ct
分类：row
责任：Call 位于 selfhost/ct-ast/program/MapTable.h.ct；字段：const char * caller, const char * callee, int line；实例方法 0、static 0。
不变量：3 个字段在 MapTable 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：MapTable。
生命周期：随 MapTable；会话/行按入口或池管理。
依赖及注入：由 MapTable 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 MapTable；view 只读。
模式：row（单元数据）。
为什么是它：Call 的职责单一，放在 MapTable 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapTable。
结构后果：字段保持：const char * caller; const char * callee; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：Call -> Call。

## MapBind

类型：MapBind
文件：selfhost/ct-ast/program/MapTable.h.ct
分类：row
责任：MapBind 位于 selfhost/ct-ast/program/MapTable.h.ct；字段：const char *method, const char **params, int pcap 等 15 字段；实例方法 0、static 0。
不变量：15 个字段在 MapTable 生命周期内一致；计数/容量成对；写者唯一。
状态归属：MapTable。
生命周期：随 MapTable；会话/行按入口或池管理。
依赖及注入：由 MapTable 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 MapTable；view 只读。
模式：row（单元数据）。
为什么是它：MapBind 的职责单一，放在 MapTable 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapTable。
结构后果：字段保持：const char *method; const char **params; int pcap; int nparams; int ti; int mi; const char *call; const char *wrapper; int direct; int recv; int *uses; int *sizeofs; int variadic; int shadowed; int line。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MapBind -> MapBind。

## MapTable

类型：MapTable
文件：selfhost/ct-ast/program/MapTable.h.ct
分类：row
责任：MapTable 位于 selfhost/ct-ast/program/MapTable.h.ct；字段：const char *trait, const char *inst, const char *cname 等 20 字段；实例方法 0、static 0。
不变量：20 个字段在 MapTable 生命周期内一致；计数/容量成对；写者唯一。
状态归属：MapTable。
生命周期：随 MapTable；会话/行按入口或池管理。
依赖及注入：由 MapTable 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 MapTable；view 只读。
模式：row（单元数据）。
为什么是它：MapTable 的职责单一，放在 MapTable 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 MapTable。
结构后果：字段保持：const char *trait; const char *inst; const char *cname; const char *prefix; const char *vtable; int ns_host; int is_static; int type_host; const char *host_type; int is_binding; const char *bind_dst; struct MapBind *b; int bcap; int nb; int line; int unit; int is_builtin; int shadowed; int used; const char *path。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：MapTable -> MapTable。
