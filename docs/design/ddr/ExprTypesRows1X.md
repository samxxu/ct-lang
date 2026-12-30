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

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`ExprTypesHost` 的 `g_expr_types` / `ChkHost` 的 `g_chk_host` → `ExprTypesHost::get()` 内 function-local `static`

`grammar/ExprTypes.h.ct` 的两条 (b) 文件作用域值定义 `static struct ExprTypesHost g_expr_types;`（原 L254）与
`static struct ChkHost g_chk_host;`（L257）已删除，改为既有 `ExprTypesHost::get()` 内 function-local
`static`（`expr_types_host_session` / `chk_host_session`）；`chk_host_session.ctx = &expr_types_host_session;`、
7 条 ChkHost 回调字段接线、`TypeChkNs::chk_bind(&chk_host_session);` 与 `return &expr_types_host_session;`
保持。`ExprTypesHost` 带 trait impl（`ExprTypes`/`ExprTry`），trait vptr 随实例进入 function-local static
（既有 `emit_vptr_stmts` 路径）；`ChkHost` 是纯回调表。该单元无自有类型、迁移后文件作用域无任何数据定义。
`--class b` 61 → 59，`--register` rows=59 scan=59 diff=0，`ns_stateful_types` 15；source-audit baseline
`ExprTypes.h.ct` H3 2 → 0；seed 两段自举重签；`tools/exprtypes_state_check.py` +
`test/ast/p209_exprtypes_state.sh` 覆 2 迁移点。
