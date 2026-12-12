# DDR — ExprCore 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct，17 项。

## ct_ExprAtom

类型：ct_ExprAtom
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprAtom 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr * e, struct ct_ExprTemplate * tmpl, struct ct_ExprConvert * conv 等 6 字段；实例方法 20、static 0。
不变量：6 个字段在 ExprAtom 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprAtom。
生命周期：随 ExprAtom；会话/行按入口或池管理。
依赖及注入：由 ExprAtom 注入；不反向拥有上游宿主。
对外接口：pp_generic, pp_number, pp_string, pp_offsetof, pp_va_arg, pp_dollar, pp_tmpl_static, pp_struct_static, pp_alias_static_call, pp_qual_trait_ns, pp_qual_elided, pp_qual_recv …。
变化点：保持 object；写者收回 ExprAtom；view 只读。
模式：object（单元数据）。
为什么是它：ExprAtom 的职责单一，放在 ExprAtom 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprAtom。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprConvert * conv; struct ct_ExprScan * scan; struct ct_ExprPostfix * postfix; struct ct_ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprAtom -> ct_ExprAtom。

## ct_ExprChain

类型：ct_ExprChain
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：session
责任：ExprChain 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr * e, struct ct_ExprTemplate * tmpl, struct ct_ExprConvert * conv 等 6 字段；实例方法 7、static 0。
不变量：6 个字段在 ExprChain 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprChain。
生命周期：随 ExprChain；会话/行按入口或池管理。
依赖及注入：由 ExprChain 注入；不反向拥有上游宿主。
对外接口：expr_parse_bxor, expr_parse_bitand, expr_parse_shift, expr_parse_cmp, expr_parse_add, expr_parse_mul, expr_parse_bitor。
变化点：保持 session；写者收回 ExprChain；view 只读。
模式：session（单元数据）。
为什么是它：ExprChain 的职责单一，放在 ExprChain 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprChain。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprConvert * conv; struct ct_ExprScan * scan; struct ct_ExprAtom * atom; struct ct_ExprPostfix * postfix。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprChain -> ct_ExprChain。

## ct_ExprConvert

类型：ct_ExprConvert
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprConvert 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr * e, struct ct_ExprTemplate * tmpl, struct ct_ExprScan * scan 等 6 字段；实例方法 14、static 0。
不变量：6 个字段在 ExprConvert 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprConvert。
生命周期：随 ExprConvert；会话/行按入口或池管理。
依赖及注入：由 ExprConvert 注入；不反向拥有上游宿主。
对外接口：bind_conv_explicit, bind_conv_explicit_to, argtemp_adt_owns, argtemp_formal_owns, argtemp_formal_owns_inst, argtemp_fresh, argtemp_c_type, argtemp_record, bind_outconv_rewrite, str_formal_present, strview_place, strview_rewrite …。
变化点：保持 object；写者收回 ExprConvert；view 只读。
模式：object（单元数据）。
为什么是它：ExprConvert 的职责单一，放在 ExprConvert 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprConvert。
结构后果：字段保持：struct Expr * e; struct ct_ExprTemplate * tmpl; struct ct_ExprScan * scan; struct ct_ExprAtom * atom; struct ct_ExprPostfix * postfix; struct ct_ExprChain * chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprConvert -> ct_ExprConvert。

## ct_ExprPostfix

类型：ct_ExprPostfix
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprPostfix 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr *e, struct ct_ExprTemplate *tmpl, struct ct_ExprConvert *conv 等 6 字段；实例方法 15、static 0。
不变量：6 个字段在 ExprPostfix 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprPostfix。
生命周期：随 ExprPostfix；会话/行按入口或池管理。
依赖及注入：由 ExprPostfix 注入；不反向拥有上游宿主。
对外接口：pf_dollar, pf_subscript, pf_subscript_sugar, pf_subscript_nested, pf_subscript_iface, pf_subscript_struct, pf_member, pf_member_call, pf_call_generic, pf_call_inherent, pf_call_trait, pf_call_fnptr …。
变化点：保持 object；写者收回 ExprPostfix；view 只读。
模式：object（单元数据）。
为什么是它：ExprPostfix 的职责单一，放在 ExprPostfix 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprPostfix。
结构后果：字段保持：struct Expr *e; struct ct_ExprTemplate *tmpl; struct ct_ExprConvert *conv; struct ct_ExprScan *scan; struct ct_ExprAtom *atom; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprPostfix -> ct_ExprPostfix。

## ct_ExprScan

类型：ct_ExprScan
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprScan 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr *e, const char *vararg_warned[64], int nvararg_warned 等 8 字段；实例方法 17、static 0。
不变量：8 个字段在 ExprScan 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprScan。
生命周期：随 ExprScan；会话/行按入口或池管理。
依赖及注入：由 ExprScan 注入；不反向拥有上游宿主。
对外接口：closure_ahead, container_sugar_kind, ref_member_flags, ref_arg_place, type_is_owning, check_refout_arg, view_source, view_mark, view_use, iter_hit, record_io_call, r2_plain_literal …。
变化点：保持 object；写者收回 ExprScan；view 只读。
模式：object（单元数据）。
为什么是它：ExprScan 的职责单一，放在 ExprScan 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprScan。
结构后果：字段保持：struct Expr *e; const char *vararg_warned[64]; int nvararg_warned; struct ct_ExprTemplate *tmpl; struct ct_ExprConvert *conv; struct ct_ExprAtom *atom; struct ct_ExprPostfix *postfix; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprScan -> ct_ExprScan。

## ct_ExprTemplate

类型：ct_ExprTemplate
文件：selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct
分类：object
责任：ExprTemplate 位于 selfhost/ct-ast/grammar/Expr.h.ct,selfhost/ct-ast/grammar/ExprCore.h.ct；字段：struct Expr *e, struct ct_ExprConvert *conv, struct ct_ExprScan *scan 等 6 字段；实例方法 16、static 0。
不变量：6 个字段在 ExprTemplate 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprTemplate。
生命周期：随 ExprTemplate；会话/行按入口或池管理。
依赖及注入：由 ExprTemplate 注入；不反向拥有上游宿主。
对外接口：tmpl_is_carrier, tmpl_bad, tmpl_flat_text, tmpl_str_node, tmpl_seg_len, tmpl_member, tmpl_raw_call, tmpl_placeholder_raw, tmpl_printf, tmpl_append, tmpl_flush_seg, tmpl_flush_newline …。
变化点：保持 object；写者收回 ExprTemplate；view 只读。
模式：object（单元数据）。
为什么是它：ExprTemplate 的职责单一，放在 ExprTemplate 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprTemplate。
结构后果：字段保持：struct Expr *e; struct ct_ExprConvert *conv; struct ct_ExprScan *scan; struct ct_ExprAtom *atom; struct ct_ExprPostfix *postfix; struct ct_ExprChain *chain。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprTemplate -> ct_ExprTemplate。
