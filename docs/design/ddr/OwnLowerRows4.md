# DDR — Ownership/Lower 行批 4

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## ct_hoist_slot_table

类型：ct_hoist_slot_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：HoistSlotTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_hoist_slot> rows；实例方法 0、static 0。
不变量：1 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：HoistSlotTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_hoist_slot> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_hoist_slot_table -> ct_hoist_slot_table。

## ct_into_slot

类型：ct_into_slot
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：IntoSlot 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：int ast, int tmp, int cat；实例方法 0、static 0。
不变量：3 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：IntoSlot 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：int ast; int tmp; int cat。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_into_slot -> ct_into_slot。

## ct_into_table

类型：ct_into_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：IntoTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_into_slot> rows；实例方法 0、static 0。
不变量：1 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：IntoTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_into_slot> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_into_table -> ct_into_table。

## ct_own_local

类型：ct_own_local
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：OwnLocal 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：const char *name, int block, int kind 等 7 字段；实例方法 0、static 0。
不变量：7 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：OwnLocal 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char *name; int block; int kind; const char *prefix; int own; int notail; int param。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_own_local -> ct_own_local。

## ct_own_table

类型：ct_own_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：OwnTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_own_local> rows；实例方法 0、static 0。
不变量：1 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：OwnTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_own_local> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_own_table -> ct_own_table。

## ct_param_own

类型：ct_param_own
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：ParamOwn 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：const char * name, const char * prefix, int kind；实例方法 0、static 0。
不变量：3 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：ParamOwn 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：const char * name; const char * prefix; int kind。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_param_own -> ct_param_own。

## ct_param_table

类型：ct_param_table
文件：selfhost/ct-ast/lir/LowerSession.h.ct
分类：row
责任：ParamTable 位于 selfhost/ct-ast/lir/LowerSession.h.ct；字段：Vec<struct ct_param_own> rows；实例方法 0、static 0。
不变量：1 个字段在 LowerSession 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：LowerSession。
生命周期：随 LowerSession；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 LowerSession 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 LowerSession；view 只读。
模式：row（所有权/降级数据）。
为什么是它：ParamTable 的职责单一，放在 LowerSession 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 LowerSession。
结构后果：字段保持：Vec<struct ct_param_own> rows。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：ct_param_table -> ct_param_table。

## sb_block_row

类型：sb_block_row
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：SbBlockRow 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：int blk, int lblk, int kind；实例方法 0、static 0。
不变量：3 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：SbBlockRow 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：int blk; int lblk; int kind。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：sb_block_row -> sb_block_row。
