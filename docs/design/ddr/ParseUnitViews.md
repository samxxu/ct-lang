# DDR — ParseUnit / PuCfg 视图批

## ParseUnit

类型：ParseUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：row
责任：ParseUnit 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PuFail 提供。
不变量：不持有状态；不复制 PuFail 的字段；只做纯转发或名称锚点。
状态归属：PuFail。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：无；不持有任何指针。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ParseUnit 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：删除名字会失去 unit 边界。
为什么不是别的模式：不做 host/singleton。
结构后果：保持 int unused。
测试策略：check-ast；grep 无 impl；S1 后仍 0 方法。
C 名映射：ParseUnit -> ParseUnit。

## ct_PuCfg

类型：ct_PuCfg
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuCfg 位于 selfhost/ct-ast/grammar/ParseUnit.h.ct；字段：struct Arena *g_pe_arena, struct Lexer *g_pe_lex, struct TokenStream g_pe_stream 等 7 字段；实例方法 9、static 1。
不变量：7 个字段在 ct_PuCfg 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PuCfg。
生命周期：get() 初始化一次；reset_run 重置每次解析。
依赖及注入：Arena/Lexer/TokenStream/Parser/ParseSupport/Symbols 由调用方注入。
对外接口：set_sym, init, set_path, set_source, source, source_len, reset_run, set_types_mode, set_unit_mode。
变化点：S1 把 g_pe_* 字段收进 PuCfg，视图只持 owner 指针。
模式：singleton namespace。
为什么是它：解析会话需要跨文件共享 lexer/symbol/parser，单例最直接。
为什么不是更简单写法：每次 parse 传 6 个指针会污染所有入口。
为什么不是别的模式：不做多实例，因为 g_pe_* 语义是进程级。
结构后果：字段保持：struct Arena *g_pe_arena; struct Lexer *g_pe_lex; struct TokenStream g_pe_stream; struct Parser *g_pe_parse; struct ParseSupport *g_pe_sup; struct Symbols *g_pe_sym; int g_pe_inited。
测试策略：check-ast；parse 全夹具；S1 后 g_pe_* 直接读为 0。
C 名映射：ct_PuCfg -> ct_PuCfg。

## ct_PuFail

类型：ct_PuFail
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：object
责任：PuFail 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间/占位行，无自有字段；行为由 static 或 PuFail 提供。
不变量：不持有状态；不复制 PuFail 的字段；只做纯转发或名称锚点。
状态归属：PuFail。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：通过 ct_PuCfg 注入。
对外接口：report;fail_driver;fail_at_col;set_json;clear_error。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PuFail 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：散落的 fail_* 会重复 JSON/clear 逻辑。
为什么不是别的模式：不做 host，因为没有字段。
结构后果：保持 none。
测试策略：错误夹具逐字；set_json/clear_error 成对；check-ast。
C 名映射：ct_PuFail -> ct_PuFail。

## ct_PuImports

类型：ct_PuImports
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuImports 位于 selfhost/ct-ast/grammar/ParseUnit.h.ct；字段：struct PuCfg *owner；实例方法 7、static 1。
不变量：1 个字段在 ct_PuCfg 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg。
依赖及注入：PuCfg 注入。
对外接口：scan_imports, imports_base, import_count, import_rel, import_line, imports_restore, imports_drop。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：import 扫描是解析会话的一部分，视图比复制状态安全。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为无状态。
结构后果：字段保持：struct PuCfg *owner。
测试策略：import 夹具；view 写穿 0；check-ast。
C 名映射：ct_PuImports -> ct_PuImports。

## ct_PuTables

类型：ct_PuTables
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuTables 位于 selfhost/ct-ast/grammar/ParseUnit.h.ct；字段：struct PuCfg *owner；实例方法 9、static 1。
不变量：1 个字段在 ct_PuCfg 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg。
依赖及注入：PuCfg 注入。
对外接口：map_count, map_at, call_count, call_at, io_call_count, io_call_name, io_call_unit, io_call_known, io_call_line。
变化点：S1 视图化；io_call 委托保持。
模式：owner view。
为什么是它：表查询是解析会话的一部分，视图避免第二份表。
为什么不是更简单写法：直接读全局会破坏 owner。
为什么不是别的模式：不做 host。
结构后果：字段保持：struct PuCfg *owner。
测试策略：map/call/io-call 夹具；check-ast。
C 名映射：ct_PuTables -> ct_PuTables。

## ct_PuUnit

类型：ct_PuUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuUnit 位于 selfhost/ct-ast/grammar/ParseUnit.h.ct；字段：struct PuCfg *owner；实例方法 11、static 1。
不变量：1 个字段在 ct_PuCfg 生命周期内一致；只读视图/宿主写；写者唯一。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg；begin_unit/finish_unit 成对。
依赖及注入：PuCfg 注入；PsOwn/PsLeak 为非 owner facade。
对外接口：begin_unit, dep_exports, scan_forward_aliases, parse_unit, finish_unit, mem2_finish, elem_foreign, atomic_used, set_builtin_tmpl_hi, builtin_tmpl_hi, mark_func_base。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：unit 解析需要跨阶段状态，但不应复制全局。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为没有自有状态。
结构后果：字段保持：struct PuCfg *owner。
测试策略：unit 夹具；atomic_used/builtin_tmpl_hi 用例；check-ast。
C 名映射：ct_PuUnit -> ct_PuUnit。
