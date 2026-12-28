# DDR — ParseUnit / PuCfg 视图批

## ParseUnit

类型：ParseUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：row
责任：ParseUnit 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 unit marker，仅 `int unused` 占位字段，无行为。
不变量：1 个字段由 PuFail 方法写；外部只读。
状态归属：无自有状态（占位）；上下文由 PuFail 提供。
生命周期：无运行时状态，随进程/编译期。
依赖及注入：无；不持有任何指针。
对外接口：-。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：ParseUnit 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：删除名字会失去 unit 边界。
为什么不是别的模式：不做 host/singleton。
结构后果：保持 `int unused` 占位。
测试策略：check-ast；grep 无 impl；S1 后仍 0 方法。
C 名映射：ParseUnit -> ParseUnit。

## PuCfg

类型：PuCfg
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：`PuCfg` 是解析会话的主体记录：既有 6 个协作者指针（Arena/Lexer/TokenStream/Parser/ParseSupport/Symbols 的注入与 `init` 幂等），也承载文档 R6-2c 的会话自有状态——单例集合是否已接线（`pe_inited`）与 `#c-name` 预扫描暂存（`cname_rows` 行游标、`cname_src` 去指令副本、`cname_len` 长度）。
不变量：`pe_inited` 只在 `init` 成功后置 1、在 `set_sym` 重绑 Symbols 时清 0；`cname_rows` 每次 `ct_cname_scan` 从 0 起算，且 `<= CT_CNAME_MAX`；`cname_src` 指向的副本只由 `ct_cname_reset` 释放；行只在 `type`/`cname` 两格都写完后才发布。
状态归属：4 个自有字段 + 6 个协作者指针；实例是 `PuCfg::get()` 内的 `static struct PuCfg c;`（函数作用域，D-117 不计入 (a)/(b)），**没有**文件作用域持有槽。
生命周期：进程期唯一；`pe_inited` 决定协作者集合只接线一次；`cname_src` 每次 `set_source` 换新、旧副本由 `ct_cname_reset` 释放。
依赖及注入：`struct PuCfg;` 前向声明 + 前置 `impl PuCfg { get() }`（须早于 `ct_cname_reset`/`ct_cname_scan`——冻结 seed 按源序读单元）；记录体在 `UnitCNameRow` 之后完成。
对外接口：get, set_sym, init, set_path, set_source, cname_for, cname_count, source, source_len, reset_run, set_types_mode, set_unit_mode。
变化点：DG-09 第七片把 4 条 (a) 文件级值收进本记录；`get()` 形态使 (b) 行集不变（battle `sh209-dg09-ab` 判 B）。
模式：singleton instance（`PuCfg::get()` 内 function-local static；D-117 形态优先，battle `sh209-dg09-ab` 判 B）。
为什么是它：解析会话需要跨文件共享 lexer/symbol/parser，单例最直接；4 条会话状态原本就是"进程期唯一"，落回同一记录不必新增类型或文件级持有槽。
为什么不是更简单写法：每次 parse 传 6 个指针会污染所有入口；把这 4 条留在文件级则正是 DG-09 (a) 债务本身。
为什么不是别的模式：不做多实例，因为 g_pe_* 语义是进程级；也不用文件作用域 `struct PuCfg g_pucfg;`——那会新增一条 (b) 持有槽并抬高 ratchet，`get()` 形态免费拿到同一语义（D-117 形态优先）。
结构后果：4 个自有字段（int/int/char */int）；`char *cname_src` 是原 `g_ct_cname_buf` 的同一指针值搬进字段，未新增指针声明；发射面为 `struct grammar_PuCfg` + `ct_grammar_PuCfg_get()`，6 个协作者指针仍是文件级 `grammar_g_pe_*`（(b)，本片不动）。
测试策略：`tools/pucfg_state_check.py`（20 例自测）+ `test/ast/p209_pucfg_state.sh`（形状 / 审计事实 / dg09 a·b·register / `#c-name` 行为 6 项 / 洁净程序 C 与 seed 逐字节 / `test/ast/s55_cname.sh`）；check-ast。
C 名映射：PuCfg -> PuCfg。

## PuFail

类型：PuFail
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuFail 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：通过 PuCfg 注入。
对外接口：report;fail_driver;fail_at_col;set_json;clear_error。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PuFail 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：散落的 fail_* 会重复 JSON/clear 逻辑。
为什么不是别的模式：不做 host，因为没有字段。
结构后果：0 字段（空结构体/占位）。
测试策略：错误夹具逐字；set_json/clear_error 成对；check-ast。
C 名映射：PuFail -> PuFail。

## PuImports

类型：PuImports
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuImports 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PuImports g_puimports;。
对外接口：scan_imports, imports_base, import_count, import_rel, import_line, imports_restore, imports_drop。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：import 扫描是解析会话的一部分，视图比复制状态安全。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为无状态。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：import 夹具；view 写穿 0；check-ast。
C 名映射：PuImports -> PuImports。

## PuTables

类型：PuTables
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuTables 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PuTables g_putables;。
对外接口：map_count, map_at, call_count, call_at, io_call_count, io_call_name, io_call_unit, io_call_known, io_call_line。
变化点：S1 视图化；io_call 委托保持。
模式：owner view。
为什么是它：表查询是解析会话的一部分，视图避免第二份表。
为什么不是更简单写法：直接读全局会破坏 owner。
为什么不是别的模式：不做 host。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：map/call/io-call 夹具；check-ast。
C 名映射：PuTables -> PuTables。

## PuUnit

类型：PuUnit
文件：selfhost/ct-ast/grammar/ParseUnit.h.ct
分类：namespace
责任：PuUnit 是 selfhost/ct-ast/grammar/ParseUnit.h.ct 的 0 字段静态命名空间；全局/owner 指针见依赖。
不变量：不持有状态；不复制上游字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：static struct PuUnit g_puunit;。
对外接口：begin_unit, dep_exports, scan_forward_aliases, parse_unit, finish_unit, mem2_finish, elem_foreign, atomic_used, set_builtin_tmpl_hi, builtin_tmpl_hi, mark_func_base。
变化点：S1 视图化，写者收回 PuCfg。
模式：owner view。
为什么是它：unit 解析需要跨阶段状态，但不应复制全局。
为什么不是更简单写法：直接读 g_pe_* 会绕过 owner。
为什么不是别的模式：不做 host，因为没有自有状态。
结构后果：0 字段（空结构体）；全局在依赖行。
测试策略：unit 夹具；atomic_used/builtin_tmpl_hi 用例；check-ast。
C 名映射：PuUnit -> PuUnit。
