# DDR — BuildApi 行批 1

> S0.5-02 W1；selfhost/ct-ast/program/BuildApi.h.ct，17 项。

## BuildApi

类型：BuildApi
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：row
责任：BuildApi 是 BuildApi 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildApiNs 下有效 id；写者唯一。
状态归属：BuildApiNs。
生命周期：随 BuildApiNs；会话/行按入口或池管理。
依赖及注入：由 BuildApiNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildApiNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 BuildApiNs；view 只读。
模式：row（单元数据）。
为什么是它：BuildApi 的职责单一，放在 BuildApiNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildApiNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildApi -> BuildApi。

## ct_BuildApiNs

类型：ct_BuildApiNs
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：object
责任：BuildApiNs 是 BuildApi 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildApiNs 下有效 id；写者唯一。
状态归属：BuildApiNs。
生命周期：随 BuildApiNs；会话/行按入口或池管理。
依赖及注入：由 BuildApiNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildApiNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 BuildApiNs；view 只读。
模式：object（单元数据）。
为什么是它：BuildApiNs 的职责单一，放在 BuildApiNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildApiNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildApiNs -> ct_BuildApiNs。

## ct_BuildTextNs

类型：ct_BuildTextNs
文件：selfhost/ct-ast/program/BuildApi.h.ct
分类：object
责任：BuildTextNs 是 BuildApi 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 BuildTextNs 下有效 id；写者唯一。
状态归属：BuildTextNs。
生命周期：随 BuildTextNs；会话/行按入口或池管理。
依赖及注入：由 BuildTextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 BuildTextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 BuildTextNs；view 只读。
模式：object（单元数据）。
为什么是它：BuildTextNs 的职责单一，放在 BuildTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuildTextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuildTextNs -> ct_BuildTextNs。
