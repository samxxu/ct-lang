# DDR — Ownership/Lower 行批 3

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## ct_OwnSession

类型：ct_OwnSession
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：namespace
责任：ct_OwnSession 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：get。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnSession 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnSession -> ct_OwnSession。

## ct_OwnText

类型：ct_OwnText
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：namespace
责任：ct_OwnText 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：get。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnText 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnText -> ct_OwnText。

## ct_OwnType

类型：ct_OwnType
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：namespace
责任：ct_OwnType 是 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：get。
变化点：保持 object；写者收回 ct_OwnPlanner；view 只读。
模式：object（所有权/降级数据）。
为什么是它：OwnType 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_OwnType -> ct_OwnType。

## ct_closure_binding

类型：ct_closure_binding
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：ClosureBinding 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int ci, const char *name。
不变量：2 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：ClosureBinding 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int ci; const char *name。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_closure_binding -> ct_closure_binding。

## ct_closure_table

类型：ct_closure_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：ClosureTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_closure_binding> rows。
不变量：1 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：ClosureTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_closure_binding> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_closure_table -> ct_closure_table。

## ct_hoist_ref

类型：ct_hoist_ref
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：HoistRef 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int te, int tmp。
不变量：2 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：HoistRef 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int te; int tmp。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_hoist_ref -> ct_hoist_ref。

## ct_hoist_ref_table

类型：ct_hoist_ref_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：HoistRefTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_hoist_ref> rows。
不变量：1 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：HoistRefTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_hoist_ref> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_hoist_ref_table -> ct_hoist_ref_table。

## ct_hoist_slot

类型：ct_hoist_slot
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：HoistSlot 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int temp, int init, int kind 等 6 字段。
不变量：6 个字段由 LowerSession 方法写；外部只读。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：HoistSlot 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int temp; int init; int kind; int type; int cat; int blk。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_hoist_slot -> ct_hoist_slot。
