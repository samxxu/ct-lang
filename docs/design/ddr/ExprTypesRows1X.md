# DDR — ExprTypes 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct，17 项。

## ExprTypesHost

类型：ExprTypesHost
文件：selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct
分类：object
责任：ExprTypes 位于 selfhost/ct-ast/grammar/ExprCore.type.ct,selfhost/ct-ast/grammar/ExprTypes.h.ct；字段：struct Expr *e, int assign_ok, int dollar_ok 等 9 字段。
不变量：9 个字段由 ExprTypes 方法写；外部只读。
状态归属：ExprTypes。
生命周期：随 ExprTypes；会话/行按入口或池管理。
依赖及注入：由 ExprTypes 注入；不反向拥有上游宿主。
对外接口：slice_view_from_array, lit_coerce, q_suffix_ahead, result_tag_text, result_tag, result_cols_text, result_cols（7 实例）+ ck_callptr_args/ck_brace_init/ck_type_text/ck_type/ck_assignable/ck_mcall_args（6 static，S3-03b 并入）+ get。
变化点：S3-03b 删除 ct_ExprTypesNs；6 个 ck_* 作为 static 并入 ExprTypesHost（递归 core 抽 ck_type_text_impl），get() 带 chk_host 回调绑定；实例化迁移待 SH-182。
模式：object（单元数据）。
为什么是它：ExprTypes 的职责单一，放在 ExprTypes 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTypes。
结构后果：字段保持：struct Expr *e; int assign_ok; int dollar_ok; int range_ctx; int static_init; int try_ban; int ntry_cleanup; int try_cleanup_node[512]; int try_cleanup_head[512]；7 实例 + 6 static + get。
测试策略：check-ast 0 failed；type_cap ExprTypesHost 14；该单元夹具。
C 名映射：ExprTypesHost -> ExprTypesHost。
