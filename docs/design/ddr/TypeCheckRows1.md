# DDR — TypeCheck 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeCheck.type.ct，17 项。

## TypeCheck

类型：TypeCheck
文件：selfhost/ct-ast/semantics/TypeCheck.type.ct
分类：object
责任：TypeCheck 位于 selfhost/ct-ast/semantics/TypeCheck.type.ct；字段：struct Arena *arena, struct Symbols *sym, struct Lexer *lex 等 7 字段。
不变量：7 个字段由 TypeCheck 方法写；外部只读。
状态归属：TypeCheck。
生命周期：随 TypeCheck；会话/行按入口或池管理。
依赖及注入：由 TypeCheck 注入；不反向拥有上游宿主。
对外接口：ctype_member, tc_expr_addr, tc_expr_ctype, tc_expr_deref, tc_expr_index, tc_expr_member_or_arrow, tc_expr_type, tc_expr_type_text。
变化点：保持 object；写者收回 TypeCheck；view 只读。
模式：object（单元数据）。
为什么是它：TypeCheck 的职责单一，放在 TypeCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeCheck。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct Lexer *lex; struct TokenStream stream; struct MapTable **maps; int *nmaps; const char *errmsg。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：TypeCheck -> TypeCheck。

## ct_TypeCheckNs

类型：ct_TypeCheckNs
文件：selfhost/ct-ast/semantics/TypeCheck.type.ct
分类：namespace
责任：ct_TypeCheckNs 是 selfhost/ct-ast/semantics/TypeCheck.type.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 TypeCheck 注入；不反向拥有上游宿主。
对外接口：get;type_key_text。
变化点：保持 object；写者收回 TypeCheck；view 只读。
模式：object（单元数据）。
为什么是它：TypeCheck 的职责单一，放在 TypeCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TypeCheck。
结构后果：0 字段（空结构体/占位）。
测试策略：check-ast 0 failed；该单元夹具；goldens 33/33。
C 名映射：ct_TypeCheckNs -> ct_TypeCheckNs。
