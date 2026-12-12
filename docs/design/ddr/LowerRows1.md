# DDR — Lower 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/Lower.h.ct，17 项。

## LowerConfig

类型：LowerConfig
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：row
责任：LowerConfig 是 Lower 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_LwHostNs1 下有效 id；写者唯一。
状态归属：ct_LwHostNs1。
生命周期：随 ct_LwHostNs1；会话/行按入口或池管理。
依赖及注入：由 ct_LwHostNs1 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_LwHostNs1 方法；无新 get/singleton。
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
分类：object
责任：LwHostNs1 是 Lower 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config) 下有效 id；写者唯一。
状态归属：ct_LwHostNs1 (shared-state.tsv owner of g_lir_config)。
生命周期：随 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config)；会话/行按入口或池管理。
依赖及注入：由 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config)；view 只读。
模式：object（单元数据）。
为什么是它：LwHostNs1 的职责单一，放在 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwHostNs1 (shared-state.tsv owner of g_lir_config)。
结构后果：字段保持：struct LowerConfig g_lir_config。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwHostNs1 -> ct_LwHostNs1。

## ct_LwHostNs2

类型：ct_LwHostNs2
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：object
责任：LwHostNs1 是 Lower 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view) 下有效 id；写者唯一。
状态归属：ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view)。
生命周期：随 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view)；会话/行按入口或池管理。
依赖及注入：由 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view)；view 只读。
模式：object（单元数据）。
为什么是它：LwHostNs1 的职责单一，放在 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwHostNs1 (shared-state.tsv owner; ct_LwHostNs2 is a non-owner view)。
结构后果：字段保持：ct_LwHostNs1 *owner。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwHostNs1 -> ct_LwHostNs2。

## ct_LwSessionFactory

类型：ct_LwSessionFactory
文件：selfhost/ct-ast/lir/Lower.h.ct
分类：object
责任：LwSessionFactory 是 Lower 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_LwSessionFactory (sole owner of g_lw_proto) 下有效 id；写者唯一。
状态归属：ct_LwSessionFactory (sole owner of g_lw_proto)。
生命周期：随 ct_LwSessionFactory (sole owner of g_lw_proto)；会话/行按入口或池管理。
依赖及注入：由 ct_LwSessionFactory (sole owner of g_lw_proto) 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ct_LwSessionFactory (sole owner of g_lw_proto) 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_LwSessionFactory (sole owner of g_lw_proto)；view 只读。
模式：object（单元数据）。
为什么是它：LwSessionFactory 的职责单一，放在 ct_LwSessionFactory (sole owner of g_lw_proto) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LwSessionFactory (sole owner of g_lw_proto)。
结构后果：字段保持：struct LowerSession g_lw_proto。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LwSessionFactory -> ct_LwSessionFactory。
