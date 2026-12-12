# DDR — Ownership/Lower 行批 5

> S0.5-02 W1；OwnershipPlanner + LowerSession，17 项。

## sb_field_row

类型：sb_field_row
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：SbFieldRow 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：const char *path, int owner, int depth 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：SbFieldRow 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：const char *path; int owner; int depth; int maybe。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：sb_field_row -> sb_field_row。

## sb_live_row

类型：sb_live_row
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：SbLiveRow 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：const char *name, const char *type, int own 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：SbLiveRow 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：const char *name; const char *type; int own; int adrop。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：sb_live_row -> sb_live_row。

## sb_local_row

类型：sb_local_row
文件：selfhost/ct-ast/semantics/OwnershipPlanner.h.ct
分类：row
责任：SbLocalRow 位于 selfhost/ct-ast/semantics/OwnershipPlanner.h.ct；字段：const char *name, const char *type, int param 等 4 字段；实例方法 0、static 0。
不变量：4 个字段在 ct_OwnPlanner 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_OwnPlanner。
生命周期：随 ct_OwnPlanner；会话型由 lower/own 入口创建，行型随池。
依赖及注入：由 ct_OwnPlanner 注入；不反向拥有 Symbols/TModule。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_OwnPlanner；view 只读。
模式：row（所有权/降级数据）。
为什么是它：SbLocalRow 的职责单一，放在 ct_OwnPlanner 下可共享 lower 上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_OwnPlanner。
结构后果：字段保持：const char *name; const char *type; int param; int is_static。
测试策略：check-ast；leaks/ASan；own/lower 夹具；goldens 33/33。
C 名映射：sb_local_row -> sb_local_row。
