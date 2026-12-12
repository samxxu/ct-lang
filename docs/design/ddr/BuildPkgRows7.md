# DDR — Build/Pkg/Diag/Lex 行批 7

> S0.5-02 W1，17 项。

## ct_TirEntry

类型：ct_TirEntry
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：object
责任：TirEntry 是 TBuilder.h.ct 的object，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TirEntry 下有效 id；写者唯一。
状态归属：TirEntry。
生命周期：随 TirEntry；会话/行按入口或池管理。
依赖及注入：由 TirEntry 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TirEntry 方法；无新 get/singleton。
变化点：保持 object；写者收回 TirEntry；view 只读。
模式：object（子系统数据）。
为什么是它：TirEntry 的职责单一，放在 TirEntry 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TirEntry。
结构后果：字段保持：struct TBuilder tb。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TirEntry -> ct_TirEntry。

## ct_TypeBuilder

类型：ct_TypeBuilder
文件：selfhost/ct-ast/tir/TBuilder.h.ct
分类：value
责任：TypeBuilder 是 TBuilder.h.ct 的value，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TypeBuilder 下有效 id；写者唯一。
状态归属：TypeBuilder。
生命周期：随 TypeBuilder；会话/行按入口或池管理。
依赖及注入：由 TypeBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TypeBuilder 方法；无新 get/singleton。
变化点：保持 value；写者收回 TypeBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：TypeBuilder 的职责单一，放在 TypeBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeBuilder。
结构后果：字段保持：struct ct_TbState *st。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TypeBuilder -> ct_TypeBuilder。

## ct_tr_item

类型：ct_tr_item
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：row
责任：TrItem 是 AmalgamWriter.h.ct 的row，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 AmalgamWriter 下有效 id；写者唯一。
状态归属：AmalgamWriter。
生命周期：随 AmalgamWriter；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriter 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 AmalgamWriter 方法；无新 get/singleton。
变化点：保持 row；写者收回 AmalgamWriter；view 只读。
模式：row（子系统数据）。
为什么是它：TrItem 的职责单一，放在 AmalgamWriter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriter。
结构后果：字段保持：int start; int len; int kind; int is_type; int is_def; int is_forward; int is_vtable; int is_marker; int marker_kind; char * name。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TrItem -> ct_tr_item。

## ct_tr_names

类型：ct_tr_names
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：value
责任：TrNames 是 AmalgamWriter.h.ct 的value，持有该子系统的一小块状态/数据。
不变量：计数/容量一致；跨行引用必须是同一 TrNames 下有效 id；写者唯一。
状态归属：TrNames。
生命周期：随 TrNames；会话/行按入口或池管理。
依赖及注入：由 TrNames 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问或 TrNames 方法；无新 get/singleton。
变化点：保持 value；写者收回 TrNames；view 只读。
模式：value（子系统数据）。
为什么是它：TrNames 的职责单一，放在 TrNames 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TrNames。
结构后果：字段保持：char ** v; int n; int cap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TrNames -> ct_tr_names。
