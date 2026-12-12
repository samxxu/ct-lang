# DDR — ExprStaticType 行批 1

> S0.5-02 W1；selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprStaticType.h.ct，17 项。

## ct_ExprStaticType

类型：ct_ExprStaticType
文件：selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprStaticType.h.ct
分类：object
责任：ExprStaticType 位于 selfhost/ct-ast/grammar/ExprCore.h.ct,selfhost/ct-ast/grammar/ExprStaticType.h.ct；字段：struct Expr *e, struct ct_ChkPos pos；实例方法 22、static 3。
不变量：2 个字段在 ExprStaticType 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ExprStaticType。
生命周期：随 ExprStaticType；会话/行按入口或池管理。
依赖及注入：由 ExprStaticType 注入；不反向拥有上游宿主。
对外接口：parse_array_dims, tok_is_type_name, next_is_type_name, offsetof_ahead, fnptr_field, const_ok, ctype_expand_text, ctype_expand, fnptr_ret_text, fnptr_ret, peel_ptr_text, peel_ptr …。
变化点：保持 object；写者收回 ExprStaticType；view 只读。
模式：object（单元数据）。
为什么是它：ExprStaticType 的职责单一，放在 ExprStaticType 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 ExprStaticType。
结构后果：字段保持：struct Expr *e; struct ct_ChkPos pos。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_ExprStaticType -> ct_ExprStaticType。
