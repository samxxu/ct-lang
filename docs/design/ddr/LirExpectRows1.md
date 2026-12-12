# DDR — LirExpect 行批 1

> S0.5-02 W1；selfhost/ct-ast/lir/LirExpect.h.ct，17 项。

## LirExpect

类型：LirExpect
文件：selfhost/ct-ast/lir/LirExpect.h.ct
分类：row
责任：LirExpect 位于 selfhost/ct-ast/lir/LirExpect.h.ct；字段：int kind, int origin；实例方法 0、static 0。
不变量：2 个字段在 ct_LverNs1 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_LverNs1。
生命周期：随 ct_LverNs1；会话/行按入口或池管理。
依赖及注入：由 ct_LverNs1 注入；不反向拥有上游宿主。
对外接口：直接字段访问。
变化点：保持 row；写者收回 ct_LverNs1；view 只读。
模式：row（单元数据）。
为什么是它：LirExpect 的职责单一，放在 ct_LverNs1 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LverNs1。
结构后果：字段保持：int kind; int origin。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：LirExpect -> LirExpect。

## ct_LverNs1

类型：ct_LverNs1
文件：selfhost/ct-ast/lir/LirExpect.h.ct
分类：object
责任：LverNs1 位于 selfhost/ct-ast/lir/LirExpect.h.ct；字段：int g_lir_errors, int g_lir_quiet；实例方法 12、static 0。
不变量：2 个字段在 ct_LverNs1 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_LverNs1。
生命周期：随 ct_LverNs1 (shared-state.tsv owner of g_lir_errors/g_lir_quiet)；会话/行按入口或池管理。
依赖及注入：由 ct_LverNs1 (shared-state.tsv owner of g_lir_errors/g_lir_quiet) 注入；不反向拥有上游宿主。
对外接口：ct_lir_verify_set_quiet, lfail, lver_active, lver_argtemp, lver_cmp, lver_declared, lver_drop_object, lver_expect, lver_fault, lver_loop_kind, lver_scope_kind, lver_scope_parent。
变化点：保持 object；写者收回 ct_LverNs1 (shared-state.tsv owner of g_lir_errors/g_lir_quiet)；view 只读。
模式：object（单元数据）。
为什么是它：LverNs1 的职责单一，放在 ct_LverNs1 (shared-state.tsv owner of g_lir_errors/g_lir_quiet) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LverNs1 (shared-state.tsv owner of g_lir_errors/g_lir_quiet)。
结构后果：字段保持：int g_lir_errors; int g_lir_quiet。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LverNs1 -> ct_LverNs1。

## ct_LverNs2

类型：ct_LverNs2
文件：selfhost/ct-ast/lir/LirExpect.h.ct
分类：object
责任：LverNs1 位于 selfhost/ct-ast/lir/LirExpect.h.ct；字段：ct_LverNs1 *owner；实例方法 10、static 0。
不变量：1 个字段在 ct_LverNs1 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_LverNs1。
生命周期：随 ct_LverNs1 (shared-state.tsv owner; ct_LverNs2 is a non-owner view)；会话/行按入口或池管理。
依赖及注入：由 ct_LverNs1 (shared-state.tsv owner; ct_LverNs2 is a non-owner view) 注入；不反向拥有上游宿主。
对外接口：lver_chain, lver_temp_func, lver_tmp_prefix_ok, lver_v10, lver_v5, lver_v7_set, lver_v8_set, lver_block, lver_v9, ct_lir_verify。
变化点：保持 object；写者收回 ct_LverNs1 (shared-state.tsv owner; ct_LverNs2 is a non-owner view)；view 只读。
模式：object（单元数据）。
为什么是它：LverNs1 的职责单一，放在 ct_LverNs1 (shared-state.tsv owner; ct_LverNs2 is a non-owner view) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ct_LverNs1 (shared-state.tsv owner; ct_LverNs2 is a non-owner view)。
结构后果：字段保持：ct_LverNs1 *owner。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_LverNs2 -> ct_LverNs2。
