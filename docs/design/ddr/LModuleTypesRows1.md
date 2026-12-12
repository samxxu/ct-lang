# DDR — LModuleTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LModuleTypes.h.ct，17 项。

## LMapRow

类型：LMapRow
文件：selfhost/ct-ast/lir/LModuleTypes.h.ct
分类：row
责任：LMapRow 是 LModuleTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LModule 下有效 id；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LModule 方法；无新 get/singleton。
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
责任：LModuleTypes 是 LModuleTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LModule 下有效 id；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LModule 方法；无新 get/singleton。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LModuleTypes 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LModuleTypes -> LModuleTypes。

## LSpellRow

类型：LSpellRow
文件：selfhost/ct-ast/lir/LModuleTypes.h.ct
分类：row
责任：LSpellRow 是 LModuleTypes 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LModule 下有效 id；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LModule 方法；无新 get/singleton。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LSpellRow 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int kind; int unit; int node; int parent; int a; int b; const char *t1; const char *t2; const char *t3。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LSpellRow -> LSpellRow。
