# DDR — TypeCheck 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeCheck.h.ct，17 项。

## TypeCheck

类型：TypeCheck
文件：selfhost/ct-ast/semantics/TypeCheck.h.ct
分类：object
责任：TypeCheck 位于 selfhost/ct-ast/semantics/TypeCheck.h.ct；字段：struct Arena *arena, struct Symbols *sym, struct Lexer *lex 等 7 字段；实例方法 8、static 0。
不变量：7 个字段在 TypeCheck 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TypeCheck。
生命周期：随 TypeCheck (owns `static struct TypeCheck g_type;`; row 480 merges ct_TypeCheckNs)；会话/行按入口或池管理。
依赖及注入：由 TypeCheck (owns `static struct TypeCheck g_type;`; row 480 merges ct_TypeCheckNs) 注入；不反向拥有上游宿主。
对外接口：ctype_member, tc_expr_addr, tc_expr_ctype, tc_expr_deref, tc_expr_index, tc_expr_member_or_arrow, tc_expr_type, tc_expr_type_text。
变化点：保持 object；写者收回 TypeCheck (owns `static struct TypeCheck g_type;`; row 480 merges ct_TypeCheckNs)；view 只读。
模式：object（单元数据）。
为什么是它：TypeCheck 的职责单一，放在 TypeCheck (owns `static struct TypeCheck g_type;`; row 480 merges ct_TypeCheckNs) 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeCheck (owns `static struct TypeCheck g_type;`; row 480 merges ct_TypeCheckNs)。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct Lexer *lex; struct TokenStream stream; struct MapTable **maps; int *nmaps; const char *errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeCheck -> TypeCheck。

## ct_TypeCheckNs

类型：ct_TypeCheckNs
文件：selfhost/ct-ast/semantics/TypeCheck.h.ct
分类：object
责任：TypeCheck 位于 selfhost/ct-ast/semantics/TypeCheck.h.ct；字段：struct Arena *arena, struct Symbols *sym, struct Lexer *lex 等 7 字段；实例方法 3、static 2。
不变量：7 个字段在 TypeCheck 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：TypeCheck。
生命周期：随 TypeCheck；会话/行按入口或池管理。
依赖及注入：由 TypeCheck 注入；不反向拥有上游宿主。
对外接口：tc_fail, tc_new_node, tc_last_error。
变化点：保持 object；写者收回 TypeCheck；view 只读。
模式：object（单元数据）。
为什么是它：TypeCheck 的职责单一，放在 TypeCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeCheck。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct Lexer *lex; struct TokenStream stream; struct MapTable **maps; int *nmaps; const char *errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeCheckNs -> ct_TypeCheckNs。
