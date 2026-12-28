# DDR — TypeCheck 行批 1

> S0.5-02 W1；selfhost/ct-ast/semantics/TypeCheck.type.ct，17 项。
> DG-09 阶段 II 第三片（D-117 (b)，2026-12-29）后：文件作用域
> `static struct TypeCheck g_type;` 已删除；唯一实例由既有
> `TypeCheck::type_get()` 内 function-local `static struct TypeCheck` 持有
> （函数作用域，不计入 (a)/(b)；D-117 形态优先）。`type_get()` 的名/签名与
> 跨单元调用面不变；未新增 `TypeCheck::get()`、未新增类型/字段，7 个字段
> 与 8 个 facade 方法不变；`(b)` 128 → 127。

## TypeCheck

类型：TypeCheck
文件：selfhost/ct-ast/semantics/TypeCheck.type.ct
分类：object
责任：TypeCheck 位于 selfhost/ct-ast/semantics/TypeCheck.type.ct；字段：struct Arena *arena, struct Symbols *sym, struct Lexer *lex 等 7 字段。
不变量：7 个字段由 TypeCheck 方法写；外部只读。
状态归属：TypeCheck；唯一实例由 TypeCheck::type_get() 内 function-local static 持有。
生命周期：进程期单例（`TypeCheck::type_get()` 内 function-local static）。
依赖及注入：main.ct / TBuilder.type.ct 经既有 `TypeCheck::type_get()` 取得同一实例；不反向拥有上游宿主。
对外接口：ctype_member, tc_expr_addr, tc_expr_ctype, tc_expr_deref, tc_expr_index, tc_expr_member_or_arrow, tc_expr_type, tc_expr_type_text。
变化点：保持 object；不新增文件作用域持有槽；不新增 `TypeCheck::get()`；不把 static 方法改为经实例句柄调用（D-116）。
模式：object（singleton-instance，type_get() 内 function-local static）。
为什么是它：TypeCheck 的职责单一，放在 TypeCheck 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不新增 `TypeCheck::get()`（会新增记录方法面）；本单元无其他文件级数据需要迁移。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct Lexer *lex; struct TokenStream stream; struct MapTable **maps; int *nmaps; const char *errmsg；唯一实例从文件作用域移入 `type_get()` 的 function-local static。
测试策略：`tools/typecheck_state_check.py`；`test/ast/p209_typecheck_state.sh`；check-ast 0 failed；该单元夹具；goldens 33/33。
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
