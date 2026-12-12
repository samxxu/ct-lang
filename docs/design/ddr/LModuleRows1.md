# DDR — LModule 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LModule.h.ct，17 项。

## ct_LmodBase

类型：ct_LmodBase
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：object
责任：LmodBase 是 LModule 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LmodBase 下有效 id；写者唯一。
状态归属：LmodBase。
生命周期：随 LmodBase；会话/行按入口或池管理。
依赖及注入：由 LmodBase 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LmodBase 方法；无新 get/singleton。
变化点：保持 object；写者收回 LmodBase；view 只读。
模式：object（单元数据）。
为什么是它：LmodBase 的职责单一，放在 LmodBase 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LmodBase。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LmodBase -> ct_LmodBase。

## ct_lshellrow

类型：ct_lshellrow
文件：selfhost/ct-ast/lir/LModule.h.ct
分类：row
责任：LShellRow 是 LModule 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 LModule 下有效 id；写者唯一。
状态归属：LModule。
生命周期：随 LModule；会话/行按入口或池管理。
依赖及注入：由 LModule 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 LModule 方法；无新 get/singleton。
变化点：保持 row；写者收回 LModule；view 只读。
模式：row（单元数据）。
为什么是它：LShellRow 的职责单一，放在 LModule 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LModule。
结构后果：字段保持：int kind; int unit; int node; int aux; int hdr; const char *text。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LShellRow -> ct_lshellrow。
