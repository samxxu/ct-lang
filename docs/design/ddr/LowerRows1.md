# DDR — Lower 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/Lower.h.ct，17 项。

## LowerConfig

类型：LowerConfig
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：row
责任：LowerConfig 位于 selfhost/ct-ast/lir/Lower.h.ct；字段：int mode, int forced, int defaulted 等 4 字段。
不变量：4 个字段由 ct_LwHostNs1 方法写；外部只读。
状态归属：ct_LwHostNs1。
生命周期：随 ct_LwHostNs1；会话/行按入口或池管理。
依赖及注入：由 ct_LwHostNs1 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_LwHostNs1；view 只读。
模式：row（单元数据）。
为什么是它：LowerConfig 的职责单一，放在 ct_LwHostNs1 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwHostNs1。
结构后果：字段保持：int mode; int forced; int defaulted; int global_no_bodies。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LowerConfig -> LowerConfig。

## ct_LwHostNs1

类型：ct_LwHostNs1
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：namespace
责任：ct_LwHostNs1 是 selfhost/ct-ast/lir/Lower.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_LwHostNs1 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持 object；写者收回 ct_LwHostNs1；view 只读。
模式：object（单元数据）。
为什么是它：LwHostNs1 的职责单一，放在 ct_LwHostNs1 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwHostNs1。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwHostNs1 -> ct_LwHostNs1。

## ct_LwHostNs2

类型：ct_LwHostNs2
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：namespace
责任：ct_LwHostNs2 是 selfhost/ct-ast/lir/Lower.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_LwHostNs1 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持 object；写者收回 ct_LwHostNs1；view 只读。
模式：object（单元数据）。
为什么是它：LwHostNs1 的职责单一，放在 ct_LwHostNs1 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwHostNs1。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwHostNs2 -> ct_LwHostNs2。

## ct_LwSessionFactory

类型：ct_LwSessionFactory
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：namespace
责任：ct_LwSessionFactory 是 selfhost/ct-ast/lir/Lower.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_LwSessionFactory 注入；不反向拥有上游宿主。
对外接口：-。
变化点：保持 object；写者收回 ct_LwSessionFactory；view 只读。
模式：object（单元数据）。
为什么是它：LwSessionFactory 的职责单一，放在 ct_LwSessionFactory 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwSessionFactory。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LwSessionFactory -> ct_LwSessionFactory。
