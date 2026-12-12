# DDR — BuildChecks 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/BuildChecks.h.ct，17 项。

## BuildChecks

类型：BuildChecks
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：row
责任：BuildChecks 是 BuildChecks 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildChecksNs 下有效 id；写者唯一。
状态归属：BuildChecksNs。
生命周期：随 BuildChecksNs；会话/行按入口或池管理。
依赖及注入：由 BuildChecksNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildChecksNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 BuildChecksNs；view 只读。
模式：row（单元数据）。
为什么是它：BuildChecks 的职责单一，放在 BuildChecksNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildChecks -> BuildChecks。

## ct_BuildChecksAbiNs

类型：ct_BuildChecksAbiNs
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：object
责任：BuildChecksAbiNs 是 BuildChecks 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildChecksAbiNs 下有效 id；写者唯一。
状态归属：BuildChecksAbiNs。
生命周期：随 BuildChecksAbiNs；会话/行按入口或池管理。
依赖及注入：由 BuildChecksAbiNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildChecksAbiNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 BuildChecksAbiNs；view 只读。
模式：object（单元数据）。
为什么是它：BuildChecksAbiNs 的职责单一，放在 BuildChecksAbiNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksAbiNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildChecksAbiNs -> ct_BuildChecksAbiNs。

## ct_BuildChecksNs

类型：ct_BuildChecksNs
文件：selfhost/ct-ast/semantics/BuildChecks.h.ct
分类：object
责任：BuildChecksNs 是 BuildChecks 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildChecksNs 下有效 id；写者唯一。
状态归属：BuildChecksNs。
生命周期：随 BuildChecksNs；会话/行按入口或池管理。
依赖及注入：由 BuildChecksNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildChecksNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 BuildChecksNs；view 只读。
模式：object（单元数据）。
为什么是它：BuildChecksNs 的职责单一，放在 BuildChecksNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildChecksNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildChecksNs -> ct_BuildChecksNs。
