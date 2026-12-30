# DDR — Parser/ParseSupport 行批 2

> S0.5-02 W1；grammar，17 项。

## ParseTrait

类型：ParseTrait
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseTrait 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p, struct ParseGeneric *gen, struct ParseEnum *en 等 5 字段。
不变量：5 个字段由 ParseTrait 方法写；外部只读。
状态归属：ParseTrait。
生命周期：进程期单例，由 ct_parse_bind() 内 function-local static 持有（SH-209 DG-09 阶段 II 捆绑片，D-119）；不再有文件作用域持有槽。
依赖及注入：由 ParseTrait 注入；不反向拥有 Arena/Lexer。
对外接口：trait_sig_text, trait_method_params_match, trait_method_dup, trait_index_marker, parse_trait_body, ptr_method。
变化点：保持 object；写者收回 ParseTrait；view 只读。
模式：object（解析期数据）。
为什么是它：ParseTrait 的职责单一，放在 ParseTrait 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseTrait。
结构后果：字段保持：struct Parser *p; struct ParseGeneric *gen; struct ParseEnum *en; struct ParseImpl *imp; struct ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseTrait -> ParseTrait。

## ParserScratch

类型：ParserScratch
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParserScratch 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：int relcap, int cur_unit, const char *cur_func 等 10 字段。
不变量：10 个字段由 Parser 方法写；外部只读，计数与容量成对。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParserScratch 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：int relcap; int cur_unit; const char *cur_func; int unit_is_map; int nparams; int nout; int variadic; int pending_attr; struct Field *pend_fields; int npend。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParserScratch -> ParserScratch。

## ParserWire

类型：ParserWire
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParserWire 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Arena *arena, struct Lexer *lex, struct TokenStream stream 等 7 字段。
不变量：7 个字段由 Parser 方法写；外部只读。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParserWire 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：struct Arena *arena; struct Lexer *lex; struct TokenStream stream; struct Symbols *sym; struct ParseSupport *sup; struct Expr *ex; struct Stmt *st。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParserWire -> ParserWire。

## PsDiag

类型：PsDiag
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsDiag 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：const char *errmsg, char errfile[1024], int errline 等 8 字段。
不变量：8 个字段由 PsSem 方法写；外部只读。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsDiag 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：const char *errmsg; char errfile[1024]; int errline; int errcol; int diag_json; int diag_json_stderr; char errcode[32]; int diag_codes。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsDiag -> PsDiag。

## PsFlags

类型：PsFlags
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsFlags 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：int *slice_used, int map_sig, Vec<char *> map_headers 等 8 字段。
不变量：8 个字段由 PsSem 方法写；外部只读，计数与容量成对。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsFlags 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：int *slice_used; int map_sig; Vec<char *> map_headers; char *raw; int rawcap; int builtin_map_used; int has_stmt_expr; int has_agginit。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsFlags -> PsFlags。

## PsLeakHooks

类型：PsLeakHooks
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsLeakHooks 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*leak_active)(void *env), void (*set_leak_active)(void *env, int v) 等 11 字段。
不变量：11 个字段由 PsSem 方法写；外部只读。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsLeakHooks 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：void *env; int (*leak_active)(void *env); void (*set_leak_active)(void *env, int v); int (*leak_frame)(void *env); void (*set_leak_frame)(void *env, int v); void (*set_leak_impl)(void *env, int v); int (*ret_owned)(void *env); void (*set_ret_owned)(void *env, int v); int (*leak_decl)(void *env, int n); int (*leak_scope)(void *env, int from, int to); int (*leak_assign)(void *env, int n)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsLeakHooks -> PsLeakHooks。

## PsLeakNs

类型：PsLeakNs
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：namespace
责任：PsLeakNs 是 selfhost/ct-ast/grammar/ParseSupport.h.ct 的 0 字段静态命名空间/占位行，无自有字段。
不变量：不持有状态；不复制上游宿主字段；只做纯转发或名称锚点。
状态归属：无自有状态。
生命周期：无运行时状态。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：leak_active; set_leak_active; leak_frame; set_leak_frame; set_leak_impl; ret_owned; set_ret_owned; leak_return; leak_delete。
变化点：保持无状态；不新增字段/get/singleton。
模式：0 字段静态命名空间/占位行。
为什么是它：PsLeakNs 只承担命名/转发，不需要状态对象。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：0 字段（空结构体/占位）。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsLeakNs -> PsLeakNs。

## PsMemProbe

类型：PsMemProbe
文件：selfhost/ct-ast/grammar/ParseSupport.h.ct
分类：row
责任：PsMemProbe 位于 selfhost/ct-ast/grammar/ParseSupport.h.ct；字段：void *env, int (*in_builtin_layer)(void *env), int (*in_layer_file)(void *env, const char *base) 等 10 字段。
不变量：10 个字段由 PsSem 方法写；外部只读。
状态归属：PsSem。
生命周期：随 PsSem；会话型由 parse 入口重置，行型随池。
依赖及注入：由 PsSem 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PsSem；view 只读。
模式：row（解析期数据）。
为什么是它：PsMemProbe 的职责单一，放在 PsSem 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 PsSem。
结构后果：字段保持：void *env; int (*in_builtin_layer)(void *env); int (*in_layer_file)(void *env, const char *base); int (*fail)(void *env, const char *msg); const char *(*last_error)(void *env); int (*expr_mentions)(void *env, int e, const char *name); int (*expr_returns)(void *env, int e, const char *name); int (*leak_return)(void *env, int ret, int conditional, int line); int (*leak_delete)(void *env, int e); void (*set_nowner)(void *env, int v)。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：PsMemProbe -> PsMemProbe。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`Parser` 的 `ParseTrait` slice 单例收进 `ct_parse_bind()` 的 function-local `static`

同一文件同一宿主（`grammar/Parser.h.ct` 的 `Parser`）的 5 条 (b) slice 单例按 D-119 捆绑为一片。本段覆盖
`ParseTrait`：文件作用域值定义 `static struct ParseTrait g_tr;`（原 L249）删除，改为既有
`ct_parse_bind(...)` 内 function-local `static struct ParseTrait tr_session;`，该函数内
`g_parse.slices.tr = &tr_session;` 与 `tr_session.p = &g_parse;` 及对 `gen`/`en`/`imp`/`body` 四个
会话的 `&...` 引用全部改为对应局部变量地址；`g_parse`/`g_parse_decl` 仍按原样接线（本片不动）。
`ParseGeneric`/`ParseEnum`/`ParseImpl`/`ParseBody` 的 `g_gen`/`g_en`/`g_imp`/`g_body` 见
`ParseRows1.md` 同片段。

- **形态合规**：D-117 形态优先，持有槽为函数作用域，无新文件作用域持有槽、无新类型/字段/方法/get()、
  无 `char *`/goto、无 D-116 形态；未改 `--emit-c` 产物集/ABI。`ParseTrait` 的 5 字段布局与 6 个
  `ParseTraitOps` trait 实例方法保持。
- **vptr**：`ParseTrait` 带 `impl ParseTraitOps for ParseTrait`，生成 C 的 trait vptr 初始化器随实例进入
  `ct_parse_bind()` 内 function-local static（既有 `emit_vptr_stmts` 路径）；`bootstrap/ct-ast/Parser.c`
  文件级全局删除、`ct_parse_bind()` 内新增带 vptr 初始化器的 local static，行数不变。
- **验收**：`--class a` 0；`--class b` **99 → 94**（5 条捆绑，baseline 130 不动，ratchet ok）；
  `ns_stateful_types` 15（不变）；`--register` rows=94 scan=94 diff=0；seed 两段自举重签
  （144,500 行不变），`check-seed` 两轮逐字节；`check-ast` 全绿；g1/g6/g7、libc/charstr ratchet、
  `oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline（`Parser.h.ct` H3 8 → 2）、
  `p88_metrics` 9/9（发射 C 131272 不变）。
- **红→绿**：`tools/parserslices_state_check.py`（34 例自测）对 5 个迁移点逐条给出负例，
  `test/ast/p209_parserslices_state.sh` 接 `check-ast`；改前源码 + 新 checker 41 条违规，改后 rc=0。
- **台账**：`oo-global-owners.tsv` 删 `g_tr` 行；`oo-type-spec.tsv` 的 `ParseTrait` 行与 `ParseSlices`
  行改记 function-local 持有槽；source-audit baseline H3 8 → 2；p88/阶段 II 卡/backlog/D-117 捆绑片段
  同步；前 31 片探针与 D-119 片探针的绝对 `b/rows` pin 同步为 94，`ns_stateful_types` pin 保持 15。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`PsLeakHooks` 的 `g_leak` / `PsMemProbe` 的 `g_probe` → `PeEntry::bind()` 内 function-local `static`

`semantics/ParseEntry.h.ct` 的 `static struct PsLeakHooks g_leak;`（原 L343）与 `static struct PsMemProbe
g_probe;`（原 L344）已删除，改为 `PeEntry::bind()` 内 `static struct PsLeakHooks leak_session;` 与
`static struct PsMemProbe probe_session;`；`g_sem.leak = &leak_session;`（:410）与 `g_sem.probe =
&probe_session;`（:411）保持。两宿主字段/方法集不变（仍为 0 方法的纯回调表），无 get()/类型/字段/
方法新增。`--class b` 79 → 74（本片 5 条捆绑），`--register` diff=0，`ns_stateful_types` 15；seed 两段
自举重签（144,500 行不变）；`tools/peentry_state_check.py` + `test/ast/p209_peentry_state.sh` 覆两迁移点。
