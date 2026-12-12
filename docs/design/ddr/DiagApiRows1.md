# DDR — DiagApi 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/DiagApi.h.ct，17 项。

## DiagApi

类型：DiagApi
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：row
责任：DiagApi 是 DiagApi 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagApiNs 下有效 id；写者唯一。
状态归属：DiagApiNs。
生命周期：随 DiagApiNs；会话/行按入口或池管理。
依赖及注入：由 DiagApiNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagApiNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 DiagApiNs；view 只读。
模式：row（单元数据）。
为什么是它：DiagApi 的职责单一，放在 DiagApiNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagApiNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagApi -> DiagApi。

## ct_DiagApiNs

类型：ct_DiagApiNs
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：object
责任：DiagApiNs 是 DiagApi 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagApiNs 下有效 id；写者唯一。
状态归属：DiagApiNs。
生命周期：随 DiagApiNs；会话/行按入口或池管理。
依赖及注入：由 DiagApiNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagApiNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 DiagApiNs；view 只读。
模式：object（单元数据）。
为什么是它：DiagApiNs 的职责单一，放在 DiagApiNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagApiNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagApiNs -> ct_DiagApiNs。

## ct_DiagWarnNs

类型：ct_DiagWarnNs
文件：selfhost/ct-ast/semantics/DiagApi.h.ct
分类：object
责任：DiagWarnNs 是 DiagApi 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 DiagWarnNs 下有效 id；写者唯一。
状态归属：DiagWarnNs。
生命周期：随 DiagWarnNs；会话/行按入口或池管理。
依赖及注入：由 DiagWarnNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 DiagWarnNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 DiagWarnNs；view 只读。
模式：object（单元数据）。
为什么是它：DiagWarnNs 的职责单一，放在 DiagWarnNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 DiagWarnNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：DiagWarnNs -> ct_DiagWarnNs。
