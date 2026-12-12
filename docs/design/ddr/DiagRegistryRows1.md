# DDR — DiagRegistry 行批 1

> S0.5-02 W1；selfhost/ct-ast/diag/DiagRegistry.h.ct，17 项。

## DiagCodeRow

类型：DiagCodeRow
文件：selfhost/ct-ast/diag/DiagRegistry.h.ct
分类：row
责任：DiagCodeRow 是 DiagRegistry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagCodeNs 下有效 id；写者唯一。
状态归属：DiagCodeNs。
生命周期：随 DiagCodeNs；会话/行按入口或池管理。
依赖及注入：由 DiagCodeNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagCodeNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 DiagCodeNs；view 只读。
模式：row（单元数据）。
为什么是它：DiagCodeRow 的职责单一，放在 DiagCodeNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagCodeNs。
结构后果：字段保持：const char * needle; const char * code。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagCodeRow -> DiagCodeRow。

## DiagRegistry

类型：DiagRegistry
文件：selfhost/ct-ast/diag/DiagRegistry.h.ct
分类：row
责任：DiagRegistry 是 DiagRegistry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagCodeNs 下有效 id；写者唯一。
状态归属：DiagCodeNs。
生命周期：随 DiagCodeNs；会话/行按入口或池管理。
依赖及注入：由 DiagCodeNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagCodeNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 DiagCodeNs；view 只读。
模式：row（单元数据）。
为什么是它：DiagRegistry 的职责单一，放在 DiagCodeNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagCodeNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagRegistry -> DiagRegistry。

## DiagWarnCodeRow

类型：DiagWarnCodeRow
文件：selfhost/ct-ast/diag/DiagRegistry.h.ct
分类：row
责任：DiagWarnCodeRow 是 DiagRegistry 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagCodeNs 下有效 id；写者唯一。
状态归属：DiagCodeNs。
生命周期：随 DiagCodeNs；会话/行按入口或池管理。
依赖及注入：由 DiagCodeNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagCodeNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 DiagCodeNs；view 只读。
模式：row（单元数据）。
为什么是它：DiagWarnCodeRow 的职责单一，放在 DiagCodeNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagCodeNs。
结构后果：字段保持：int kind; const char * code。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagWarnCodeRow -> DiagWarnCodeRow。

## ct_DiagCodeNs

类型：ct_DiagCodeNs
文件：selfhost/ct-ast/diag/DiagRegistry.h.ct
分类：object
责任：DiagCodeNs 是 DiagRegistry 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagCodeNs 下有效 id；写者唯一。
状态归属：DiagCodeNs。
生命周期：随 DiagCodeNs；会话/行按入口或池管理。
依赖及注入：由 DiagCodeNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagCodeNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 DiagCodeNs；view 只读。
模式：object（单元数据）。
为什么是它：DiagCodeNs 的职责单一，放在 DiagCodeNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagCodeNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagCodeNs -> ct_DiagCodeNs。
