# DDR — SymbolsTypeText 行批 1

> S0.5-02 W1；selfhost/ct-ast/symbols/SymbolsTypeText.h.ct，17 项。

## SymbolsTypeText

类型：SymbolsTypeText
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：row
责任：SymbolsTypeText 是 SymbolsTypeText 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeTextNs 下有效 id；写者唯一。
状态归属：TypeTextNs。
生命周期：随 TypeTextNs；会话/行按入口或池管理。
依赖及注入：由 TypeTextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeTextNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 TypeTextNs；view 只读。
模式：row（单元数据）。
为什么是它：SymbolsTypeText 的职责单一，放在 TypeTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeTextNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：SymbolsTypeText -> SymbolsTypeText。

## ct_TypeInstNs

类型：ct_TypeInstNs
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：object
责任：TypeInstNs 是 SymbolsTypeText 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeInstNs 下有效 id；写者唯一。
状态归属：TypeInstNs。
生命周期：随 TypeInstNs；会话/行按入口或池管理。
依赖及注入：由 TypeInstNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeInstNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeInstNs；view 只读。
模式：object（单元数据）。
为什么是它：TypeInstNs 的职责单一，放在 TypeInstNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeInstNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeInstNs -> ct_TypeInstNs。

## ct_TypeTextNs

类型：ct_TypeTextNs
文件：selfhost/ct-ast/symbols/SymbolsTypeText.h.ct
分类：object
责任：TypeTextNs 是 SymbolsTypeText 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeTextNs 下有效 id；写者唯一。
状态归属：TypeTextNs。
生命周期：随 TypeTextNs；会话/行按入口或池管理。
依赖及注入：由 TypeTextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 TypeTextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 TypeTextNs；view 只读。
模式：object（单元数据）。
为什么是它：TypeTextNs 的职责单一，放在 TypeTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeTextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeTextNs -> ct_TypeTextNs。
