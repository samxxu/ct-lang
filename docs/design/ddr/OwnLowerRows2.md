# DDR — Ownership/Lower 行批 2

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## ct_OwnBlock

类型：ct_OwnBlock
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnBlock 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnBlock 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnBlock -> ct_OwnBlock。

## ct_OwnClass

类型：ct_OwnClass
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnClass 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 OwnClass 下有效 id；写者唯一。
状态归属：OwnClass。
生命周期：随 OwnClass；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 OwnClass 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 OwnClass 方法；无新 get/singleton。
变化点：保持 object；写者收回 OwnClass；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnClass 的职责单一，放在 OwnClass 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 OwnClass。
结构后果：字段保持：none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnClass -> ct_OwnClass。

## ct_OwnFind

类型：ct_OwnFind
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnFind 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnFind 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnFind -> ct_OwnFind。

## ct_OwnHost

类型：ct_OwnHost
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnHost 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 Emitter 下有效 id；写者唯一。
状态归属：Emitter。
生命周期：随 Emitter；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 Emitter 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 Emitter 方法；无新 get/singleton。
变化点：保持 object；写者收回 Emitter；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnHost 的职责单一，放在 Emitter 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Emitter。
结构后果：字段保持：void * ctx; struct Arena * arena; struct Symbols * sym; struct TypeCheck * ty; FILE ** out; int * ntmp; const char ** cur_ret; const char ** ginst; int * cbody; const char *** gtparam; const char *** 。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnHost -> ct_OwnHost。

## ct_OwnPlanner

类型：ct_OwnPlanner
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnPlanner 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnPlanner 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：void * rows; struct ct_OwnHost * host; int decision; int ret_move。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnPlanner -> ct_OwnPlanner。

## ct_OwnRet

类型：ct_OwnRet
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRet 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRet 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：none。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRet -> ct_OwnRet。

## ct_OwnRows

类型：ct_OwnRows
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRows 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRows 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：struct ct_OwnPlanner *owner。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRows -> ct_OwnRows。

## ct_OwnRowsPush

类型：ct_OwnRowsPush
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：object
责任：OwnRowsPush 是所有权/降级子系统的object，持有该阶段的一小块状态或数据。
不变量：计数/容量一致；跨行引用必须是同一 ct_OwnPlanner 下有效 id；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问或 ct_OwnPlanner 方法；无新 get/singleton。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnRowsPush 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：struct ct_OwnPlanner *owner。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：OwnRowsPush -> ct_OwnRowsPush。
