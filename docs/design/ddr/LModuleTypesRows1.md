# DDR — LModuleTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LModuleTypes.h.ct，17 项。

## LMapRow

类型：LMapRow
文件：selfhost/ct-ast/lir/LModuleTypes.h.ct
分类：row
责任：LMapRow 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int kind, int unit, int parent 等 11 字段；实例方法 0、static 0。
不变量：11 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LMapRow 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int kind; int unit; int parent; int line; int a; int b; const char *t1; const char *t2; const char *t3; const char *t4; const char *t5。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LMapRow -> LMapRow。

## LModuleTypes

类型：LModuleTypes
文件：selfhost/ct-ast/lir/LModuleTypes.h.ct
分类：row
责任：LModuleTypes 是 selfhost/ct-ast/lir/LModuleTypes.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 LModule 提供。
不变量：不持有状态；不复制 LModule 的字段；只做纯转发或名称锚点。
状态归属：LModule。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：LModuleTypes 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：保持 int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LModuleTypes -> LModuleTypes。

## LSpellRow

类型：LSpellRow
文件：selfhost/ct-ast/lir/LModuleTypes.h.ct
分类：row
责任：LSpellRow 位于 selfhost/ct-ast/lir/LModuleTypes.h.ct；字段：int kind, int unit, int node 等 9 字段；实例方法 0、static 0。
不变量：9 个字段在 LModule 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LSpellRow 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int kind; int unit; int node; int parent; int a; int b; const char *t1; const char *t2; const char *t3。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LSpellRow -> LSpellRow。
