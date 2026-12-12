# DDR — BuiltinLayer 行批 1

> S0.5-02 W1；selfhost/ct-ast/build/BuiltinLayer.h.ct，17 项。

## BuiltinLayer

类型：BuiltinLayer
文件：selfhost/ct-ast/build/BuiltinLayer.h.ct
分类：object
责任：BuiltinLayer 位于 selfhost/ct-ast/build/BuiltinLayer.h.ct；字段：int unit[9], int live[9], int n；实例方法 9、static 3。
不变量：3 个字段在 BuiltinLayer 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：BuiltinLayer。
生命周期：随 BuiltinLayer；会话/行按入口或池管理。
依赖及注入：由 BuiltinLayer 注入；不反向拥有上游宿主。
对外接口：builtin_layer_init, builtin_layer_add, builtin_layer_count, builtin_layer_unit, builtin_layer_slot, builtin_layer_live, builtin_layer_set_live, builtin_layer_units, builtin_layer_lives。
变化点：保持 object；写者收回 BuiltinLayer；view 只读。
模式：object（单元数据）。
为什么是它：BuiltinLayer 的职责单一，放在 BuiltinLayer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuiltinLayer。
结构后果：字段保持：int unit[9]; int live[9]; int n。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuiltinLayer -> BuiltinLayer。

## ct_BuiltinLayerNs

类型：ct_BuiltinLayerNs
文件：selfhost/ct-ast/build/BuiltinLayer.h.ct
分类：object
责任：BuiltinLayer 位于 selfhost/ct-ast/build/BuiltinLayer.h.ct；字段：int unit[9], int live[9], int n；实例方法 9、static 3。
不变量：3 个字段在 BuiltinLayer 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：BuiltinLayer。
生命周期：随 BuiltinLayer；会话/行按入口或池管理。
依赖及注入：由 BuiltinLayer 注入；不反向拥有上游宿主。
对外接口：builtin_layer_init, builtin_layer_add, builtin_layer_count, builtin_layer_unit, builtin_layer_slot, builtin_layer_live, builtin_layer_set_live, builtin_layer_units, builtin_layer_lives。
变化点：保持 object；写者收回 BuiltinLayer；view 只读。
模式：object（单元数据）。
为什么是它：BuiltinLayer 的职责单一，放在 BuiltinLayer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 BuiltinLayer。
结构后果：字段保持：int unit[9]; int live[9]; int n。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：BuiltinLayer -> ct_BuiltinLayerNs。
