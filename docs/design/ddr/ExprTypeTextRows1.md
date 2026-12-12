# DDR — ExprTypeText 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprTypeText.h.ct，17 项。

## ExprTypeText

类型：ExprTypeText
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：row
责任：ExprTypeText 是 ExprTypeText 的row，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprTypeTextNs 下有效 id；写者唯一。
状态归属：ExprTypeTextNs。
生命周期：随 ExprTypeTextNs；会话/行按入口或池管理。
依赖及注入：由 ExprTypeTextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprTypeTextNs 方法；无新 get/singleton。
变化点：保持 row；写者收回 ExprTypeTextNs；view 只读。
模式：row（单元数据）。
为什么是它：ExprTypeText 的职责单一，放在 ExprTypeTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextNs。
结构后果：字段保持：int unused。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypeText -> ExprTypeText。

## ct_ExprTypeTextNs

类型：ct_ExprTypeTextNs
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：object
责任：ExprTypeTextNs 是 ExprTypeText 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprTypeTextNs 下有效 id；写者唯一。
状态归属：ExprTypeTextNs。
生命周期：随 ExprTypeTextNs；会话/行按入口或池管理。
依赖及注入：由 ExprTypeTextNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprTypeTextNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprTypeTextNs；view 只读。
模式：object（单元数据）。
为什么是它：ExprTypeTextNs 的职责单一，放在 ExprTypeTextNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypeTextNs -> ct_ExprTypeTextNs。

## ct_ExprTypeTextSubstNs

类型：ct_ExprTypeTextSubstNs
文件：selfhost/ct-ast/grammar/ExprTypeText.h.ct
分类：object
责任：ExprTypeTextSubstNs 是 ExprTypeText 的object，持有该单元的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 ExprTypeTextSubstNs 下有效 id；写者唯一。
状态归属：ExprTypeTextSubstNs。
生命周期：随 ExprTypeTextSubstNs；会话/行按入口或池管理。
依赖及注入：由 ExprTypeTextSubstNs 注入；不反向拥有上游宿主。
对外接口：直接字段访问或 ExprTypeTextSubstNs 方法；无新 get/singleton。
变化点：保持 object；写者收回 ExprTypeTextSubstNs；view 只读。
模式：object（单元数据）。
为什么是它：ExprTypeTextSubstNs 的职责单一，放在 ExprTypeTextSubstNs 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypeTextSubstNs。
结构后果：字段保持：none。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTypeTextSubstNs -> ct_ExprTypeTextSubstNs。
