# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct，17 项。

## ExprAtom

类型：ExprAtom
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprAtom 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, struct ExprTemplate * tmpl, struct ExprConvert * conv 等 6 字段。
不变量：6 个字段由 ExprAtom 方法写；外部只读。
状态归属：ExprAtom。
生命周期：随 ExprAtom；会话/行按入口或池管理。
依赖及注入：由 ExprAtom 注入；不反向拥有上游宿主。
对外接口：pp_generic, pp_number, pp_string, pp_offsetof, pp_va_arg, pp_dollar, pp_tmpl_static, pp_struct_static, pp_alias_static_call, pp_qual_trait_ns, pp_qual_elided, pp_qual_recv …。
变化点：保持 object；写者收回 ExprAtom；view 只读。
模式：object（单元数据）。
为什么是它：ExprAtom 的职责单一，放在 ExprAtom 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprAtom。
结构后果：字段保持：struct Expr * e; struct ExprTemplate * tmpl; struct ExprConvert * conv; struct ExprScan * scan; struct ExprPostfix * postfix; struct ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprAtom -> ExprAtom。

## ExprChain

类型：ExprChain
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：session
责任：ExprChain 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, struct ExprTemplate * tmpl, struct ExprConvert * conv 等 6 字段。
不变量：6 个字段由 ExprChain 方法写；外部只读。
状态归属：ExprChain。
生命周期：随 ExprChain；会话/行按入口或池管理。
依赖及注入：由 ExprChain 注入；不反向拥有上游宿主。
对外接口：expr_parse_bxor, expr_parse_bitand, expr_parse_shift, expr_parse_cmp, expr_parse_add, expr_parse_mul, expr_parse_bitor。
变化点：保持 session；写者收回 ExprChain；view 只读。
模式：session（单元数据）。
为什么是它：ExprChain 的职责单一，放在 ExprChain 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprChain。
结构后果：字段保持：struct Expr * e; struct ExprTemplate * tmpl; struct ExprConvert * conv; struct ExprScan * scan; struct ExprAtom * atom; struct ExprPostfix * postfix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprChain -> ExprChain。

## ExprConvert

类型：ExprConvert
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprConvert 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr * e, struct ExprTemplate * tmpl, struct ExprScan * scan 等 6 字段。
不变量：6 个字段由 ExprConvert 方法写；外部只读。
状态归属：ExprConvert。
生命周期：随 ExprConvert；会话/行按入口或池管理。
依赖及注入：由 ExprConvert 注入；不反向拥有上游宿主。
对外接口：bind_conv_explicit, bind_conv_explicit_to, argtemp_adt_owns, argtemp_formal_owns, argtemp_formal_owns_inst, argtemp_fresh, argtemp_c_type, argtemp_record, bind_outconv_rewrite, str_formal_present, strview_place, strview_rewrite …。
变化点：保持 object；写者收回 ExprConvert；view 只读。
模式：object（单元数据）。
为什么是它：ExprConvert 的职责单一，放在 ExprConvert 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprConvert。
结构后果：字段保持：struct Expr * e; struct ExprTemplate * tmpl; struct ExprScan * scan; struct ExprAtom * atom; struct ExprPostfix * postfix; struct ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprConvert -> ExprConvert。

## ExprPostfix

类型：ExprPostfix
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprPostfix 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr *e, struct ExprTemplate *tmpl, struct ExprConvert *conv 等 6 字段。
不变量：6 个字段由 ExprPostfix 方法写；外部只读。
状态归属：ExprPostfix。
生命周期：随 ExprPostfix；会话/行按入口或池管理。
依赖及注入：由 ExprPostfix 注入；不反向拥有上游宿主。
对外接口：pf_dollar, pf_subscript, pf_subscript_sugar, pf_subscript_nested, pf_subscript_iface, pf_subscript_struct, pf_member, pf_member_call, pf_call_generic, pf_call_inherent, pf_call_trait, pf_call_fnptr …。
变化点：保持 object；写者收回 ExprPostfix；view 只读。
模式：object（单元数据）。
为什么是它：ExprPostfix 的职责单一，放在 ExprPostfix 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprPostfix。
结构后果：字段保持：struct Expr *e; struct ExprTemplate *tmpl; struct ExprConvert *conv; struct ExprScan *scan; struct ExprAtom *atom; struct ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprPostfix -> ExprPostfix。

## ExprScan

类型：ExprScan
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprScan 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr *e, const char *vararg_warned[64], int nvararg_warned 等 8 字段。
不变量：8 个字段由 ExprScan 方法写；外部只读。
状态归属：ExprScan。
生命周期：随 ExprScan；会话/行按入口或池管理。
依赖及注入：由 ExprScan 注入；不反向拥有上游宿主。
对外接口：closure_ahead, container_sugar_kind, ref_member_flags, ref_arg_place, type_is_owning, check_refout_arg, view_source, view_mark, view_use, iter_hit, record_io_call, r2_plain_literal …。
变化点：保持 object；写者收回 ExprScan；view 只读。
模式：object（单元数据）。
为什么是它：ExprScan 的职责单一，放在 ExprScan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprScan。
结构后果：字段保持：struct Expr *e; const char *vararg_warned[64]; int nvararg_warned; struct ExprTemplate *tmpl; struct ExprConvert *conv; struct ExprAtom *atom; struct ExprPostfix *postfix; struct ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprScan -> ExprScan。

## ExprTemplate

类型：ExprTemplate
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct
分类：object
责任：ExprTemplate 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.type.ct；字段：struct Expr *e, struct ExprConvert *conv, struct ExprScan *scan 等 6 字段。
不变量：6 个字段由 ExprTemplate 方法写；外部只读。
状态归属：ExprTemplate。
生命周期：随 ExprTemplate；会话/行按入口或池管理。
依赖及注入：由 ExprTemplate 注入；不反向拥有上游宿主。
对外接口：tmpl_is_carrier, tmpl_bad, tmpl_flat_text, tmpl_str_node, tmpl_seg_len, tmpl_member, tmpl_raw_call, tmpl_placeholder_raw, tmpl_printf, tmpl_append, tmpl_flush_seg, tmpl_flush_newline …。
变化点：保持 object；写者收回 ExprTemplate；view 只读。
模式：object（单元数据）。
为什么是它：ExprTemplate 的职责单一，放在 ExprTemplate 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTemplate。
结构后果：字段保持：struct Expr *e; struct ExprConvert *conv; struct ExprScan *scan; struct ExprAtom *atom; struct ExprPostfix *postfix; struct ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ExprTemplate -> ExprTemplate。

## DG-09 阶段 II 捆绑迁移（D-119，2026-12-30）

同文件同宿主 `Expr` 的五条 (b) 文件作用域值定义一并迁移（单片 ≤5）：`g_tmpl`、`g_conv`、
`g_scan`、`g_atom`、`g_postfix`。五个宿主的持有槽改为既有 `ct_expr_bind()` 内 function-local
`static` 对象 `tmpl_session` / `conv_session` / `scan_session` / `atom_session` /
`postfix_session`，文件内这些名字及 `g_chain` 上的全部 `&g_*` 引用改为局部变量地址；
`g_chain`（文件作用域）与 `g_expr`（文件作用域）接线未动、留给后续片。五个宿主的字段布局
（6/6/8/6/6 字段）与 trait impl 实例方法（16；13+1；17；8+7+4+1；6+3+4+2）全部保持，
未新增 get()/类型/字段/方法/`char *`/goto；vptr 初始化器走既有 `emit_vptr_stmts` 路径进入
function-local static。`--class b` 99 → 94，`--register` diff=0，`ns_stateful_types` 仍 15，
`--class a` 仍 0；`source-audit-baseline.tsv` 的 `Expr.h.ct` H3 7 → 2（only-down）。
