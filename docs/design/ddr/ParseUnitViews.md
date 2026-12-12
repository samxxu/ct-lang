# DDR — ParseUnit / PuCfg 视图批

## ParseUnit

类型：ParseUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：row
责任：ParseUnit 的 unit 名标记；无字段、无方法，真实会话状态归 ct_PuCfg。
不变量：不新增字段/方法；不复制 g_pe_*；只作为 unit 名锚点。
状态归属：ct_PuCfg（g_pe_arena/g_pe_lex/g_pe_stream/g_pe_parse/g_pe_sup/g_pe_sym）。
生命周期：编译期标记，无运行时生命周期。
依赖及注入：无；不持有任何指针。
对外接口：无；仅名称。
变化点：不对象化；若未来需要 host，另立 host 类型。
模式：unit marker。
为什么是它：保留名称以便迁移与文档引用。
为什么不是更简单写法：删除名字会失去 unit 边界。
为什么不是别的模式：不做 host/singleton。
结构后果：保持 `int unused`。
测试策略：check-ast；grep 无 impl；S1 后仍 0 方法。
C 名映射：ParseUnit -> ParseUnit。

## ct_PuCfg

类型：ct_PuCfg
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：解析会话配置宿主；持有 7 个 g_pe_* 实例字段（arena/lex/stream/parse/sup/sym/inited），提供 get 与 9 个实例方法。
不变量：g_pucfg 是唯一 singleton；g_pe_* 归本类型；视图只读。
状态归属：PuCfg；ct_PuImports/PuTables/PuUnit 是 owner 视图。
生命周期：get() 初始化一次；reset_run 重置每次解析。
依赖及注入：Arena/Lexer/TokenStream/Parser/ParseSupport/Symbols 由调用方注入。
对外接口：get、set_sym、init、set_path、set_source、source、source_len、reset_run、set_types_mode、set_unit_mode。
变化点：S1 把 g_pe_* 字段收进 PuCfg，视图只持 owner 指针。
模式：singleton namespace。
为什么是它：解析会话需要跨文件共享 lexer/symbol/parser，单例最直接。
为什么不是更简单写法：每次 parse 传 6 个指针会污染所有入口。
为什么不是别的模式：不做多实例，因为 g_pe_* 语义是进程级。
结构后果：7 字段集中；3 个视图各持 `struct PuCfg *owner`。
测试策略：check-ast；parse 全夹具；S1 后 g_pe_* 直接读为 0。
C 名映射：PuCfg -> ct_PuCfg。

## ct_PuFail

类型：ct_PuFail
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：object
责任：解析失败/JSON 输出的纯转发命名空间；0 字段、5 个 static。
不变量：不持有状态；不复制 g_pe_*；失败路径只转发。
状态归属：无；调用 ct_PuCfg/Parser 的 owner。
生命周期：无状态，静态调用。
依赖及注入：通过 ct_PuCfg 注入。
对外接口：report、fail_driver、fail_at_col、set_json、clear_error。
变化点：S1 后转发目标改为 PuCfg::get()->init 与 host 方法。
模式：pure namespace。
为什么是它：失败上报需要统一入口但不该拥有状态。
为什么不是更简单写法：散落的 fail_* 会重复 JSON/clear 逻辑。
为什么不是别的模式：不做 host，因为没有字段。
结构后果：保持 0 字段/5 static。
测试策略：错误夹具逐字；set_json/clear_error 成对；check-ast。
C 名映射：PuFail -> ct_PuFail。

## ct_PuImports

类型：ct_PuImports
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：import 扫描的 owner 视图；持有 `struct PuCfg *owner`，提供 7 个实例方法。
不变量：不复制 g_pe_*；只经 owner 读写；import 表生命周期随 owner。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg。
依赖及注入：PuCfg 注入。
对外接口：get、scan_imports、imports_base、import_count、import_rel、import_line、imports_restore、imports_drop。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：import 扫描是解析会话的一部分，视图比复制状态安全。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为无状态。
结构后果：1 字段 owner + 7 方法。
测试策略：import 夹具；view 写穿 0；check-ast。
C 名映射：PuImports -> ct_PuImports。

## ct_PuTables

类型：ct_PuTables
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：map/call/io-call 表的 owner 视图；持有 `struct PuCfg *owner`，提供 9 个实例方法。
不变量：不复制 g_pe_parse；io_call_* 委托 ParserCall 视图；表只读。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg。
依赖及注入：PuCfg 注入。
对外接口：get、map_count、map_at、call_count、call_at、io_call_count、io_call_name、io_call_unit、io_call_known、io_call_line。
变化点：S1 视图化；io_call 委托保持。
模式：owner view。
为什么是它：表查询是解析会话的一部分，视图避免第二份表。
为什么不是更简单写法：直接读全局会破坏 owner。
为什么不是别的模式：不做 host。
结构后果：1 字段 owner + 9 方法。
测试策略：map/call/io-call 夹具；check-ast。
C 名映射：PuTables -> ct_PuTables。

## ct_PuUnit

类型：ct_PuUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：unit 级解析的 owner 视图；持有 `struct PuCfg *owner`，提供 11 个实例方法。
不变量：不复制 5 个 g_pe_*；owner 唯一；unit 状态随解析入口重置。
状态归属：ct_PuCfg。
生命周期：随 ct_PuCfg；begin_unit/finish_unit 成对。
依赖及注入：PuCfg 注入；PsOwn/PsLeak 为非 owner facade。
对外接口：get、begin_unit、dep_exports、scan_forward_aliases、parse_unit、finish_unit、mem2_finish、elem_foreign、atomic_used、set_builtin_tmpl_hi、builtin_tmpl_hi、mark_func_base。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：unit 解析需要跨阶段状态，但不应复制全局。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为没有自有状态。
结构后果：1 字段 owner + 11 方法。
测试策略：unit 夹具；atomic_used/builtin_tmpl_hi 用例；check-ast。
C 名映射：PuUnit -> ct_PuUnit。
