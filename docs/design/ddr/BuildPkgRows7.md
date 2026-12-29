# DDR — Build/Pkg/Diag/Lex 行批 7

> S0.5-02 W1，17 项。

## TirEntry

类型：TirEntry
文件：selfhost/ct-ast/tir/TBuilder.type.ct
分类：object
责任：持有唯一 `struct TBuilder *tb`（指向顶层 `g_tb`，仍是唯一 TBuilder）；提供 `get()`、`ct_tir_shadow_on`（static pure）与 4 个 build/shadow 实例方法。
不变量：`tirentry_session` 是 `TirEntry::get()` 内 function-local static 的唯一实例（原文件级 `g_tirentry` 已删，D-117 阶段 II）；`tb` 由 get() 指向 `g_tb`（唯一 TBuilder）；4 个入口只通过 `self->tb->build` 委托。
状态归属：TirEntry。
生命周期：进程级单例；无 reset；随进程存活。
依赖及注入：TBuilder/Arena/Symbols 通过 build 参数传入；不反向拥有上游。
对外接口：`get()`、`ct_tir_shadow_on()`、`ct_tir_build_program()`、`ct_tir_shadow_program()`、`ct_tir_build_unit()`、`ct_tir_shadow_unit()`。
变化点：S3-01b 由 `ct_TirEntry` 静态伴生并入 `TirEntry`；`g_tb` 收进 `tb` 字段。
模式：object（singleton host）。
为什么是它：TirEntry 是 TIR 构建入口的唯一所有者；TBuilder 方法面已满（14 pinned）。
为什么不是更简单写法：把 4 个入口加到 TBuilder 会突破 pinned 14 的 only-down。
为什么不是别的模式：不引入第二个 `g_*`；不做每 unit 实例（构建入口是进程级）。
结构后果：1 指针字段 `struct TBuilder *tb`；4 实例 + 2 static；无 facade。`g_tb` 是顶层 host static，保留完整 vtable 初始化。
测试策略：check-ast 0 failed；`CT_TIR=1` 与未设两路；p88/goldens；seed 两轮。
C 名映射：TirEntry -> TirEntry。

## TypeBuilder

类型：TypeBuilder
文件：selfhost/ct-ast/tir/TBuilder.type.ct
分类：value
责任：TypeBuilder 位于 selfhost/ct-ast/tir/TBuilder.type.ct；字段：struct TbState *st。
不变量：1 个字段由 TypeBuilder 方法写；外部只读。
状态归属：TypeBuilder。
生命周期：随 TypeBuilder；会话/行按入口或池管理。
依赖及注入：由 TypeBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：type_of, vclass, expr_kind, own_of, member_type, call_ret, trait_canon, trait_ret, place_kind, owns, peel_star, tag_of …。
变化点：保持 value；写者收回 TypeBuilder；view 只读。
模式：value（子系统数据）。
为什么是它：TypeBuilder 的职责单一，放在 TypeBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeBuilder。
结构后果：字段保持：struct TbState *st。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：TypeBuilder -> TypeBuilder。

## Tr_item

类型：Tr_item
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：row
责任：TrItem 位于 selfhost/ct-ast/build/AmalgamWriter.h.ct；字段：int start, int len, int kind 等 10 字段。
不变量：10 个字段由 AmalgamWriter 方法写；外部只读。
状态归属：AmalgamWriter。
生命周期：随 AmalgamWriter；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriter 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 AmalgamWriter；view 只读。
模式：row（子系统数据）。
为什么是它：TrItem 的职责单一，放在 AmalgamWriter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriter。
结构后果：字段保持：int start; int len; int kind; int is_type; int is_def; int is_forward; int is_vtable; int is_marker; int marker_kind; char * name。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Tr_item -> Tr_item。

## Tr_names

类型：Tr_names
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：value
责任：TrNames 位于 selfhost/ct-ast/build/AmalgamWriter.h.ct；字段：char ** v, int n, int cap。
不变量：3 个字段由 TrNames 方法写；外部只读，计数与容量成对。
状态归属：TrNames。
生命周期：随 TrNames；会话/行按入口或池管理。
依赖及注入：由 TrNames 注入；不反向拥有 Symbols/Arena。
对外接口：init, dispose, add, has, has_len, add_idents, add_vtable_idents, add_calls, word_in。
变化点：保持 value；写者收回 TrNames；view 只读。
模式：value（子系统数据）。
为什么是它：TrNames 的职责单一，放在 TrNames 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TrNames。
结构后果：字段保持：char ** v; int n; int cap。
测试策略：check-ast 0 failed；pkg/diag/lex 夹具；goldens 33/33。
C 名映射：Tr_names -> Tr_names。
