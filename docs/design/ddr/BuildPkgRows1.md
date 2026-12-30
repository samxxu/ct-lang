# DDR — Build/Pkg/Diag/Lex 行批 1

> S0.5-02 W1，17 项。

## AmalgamWriter

类型：AmalgamWriter
文件：selfhost/ct-ast/build/AmalgamWriter.h.ct
分类：value
责任：AmalgamWriter 位于 selfhost/ct-ast/build/AmalgamWriter.h.ct；字段：struct Amal_buf *head, struct Amal_buf *user, struct Amal_buf *prelude 等 10 字段。
不变量：10 个字段由 AmalgamWriter 方法写；外部只读。
状态归属：AmalgamWriter。
生命周期：随 AmalgamWriter；会话/行按入口或池管理。
依赖及注入：由 AmalgamWriter 注入；不反向拥有 Symbols/Arena。
对外接口：init, dispose, adopt, contains, drop_name, include_name, pp_marker, pp_guard, merge_pp, put_types, uses_by_value, merge_header_to …。
变化点：保持 value；写者收回 AmalgamWriter；view 只读。
模式：value（子系统数据）。
为什么是它：AmalgamWriter 的职责单一，放在 AmalgamWriter 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 AmalgamWriter。
结构后果：字段保持：struct Amal_buf *head; struct Amal_buf *user; struct Amal_buf *prelude; struct Amal_buf *rt; struct Amal_list *defs; struct Amal_list *decls; struct Amal_list *pp; char **userrefs; int *nuserrefs; int inited。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：AmalgamWriter -> AmalgamWriter。

## BuildContext

类型：BuildContext
文件：selfhost/ct-ast/tir/TBuilder.type.ct
分类：row
责任：BuildContext 位于 selfhost/ct-ast/tir/TBuilder.type.ct；字段：struct Arena *arena, struct Symbols *sym, struct TypeCheck *ty。
不变量：3 个字段由 TBuilder 方法写；外部只读。
状态归属：TBuilder。
生命周期：随 TBuilder；会话/行按入口或池管理。
依赖及注入：由 TBuilder 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 TBuilder；view 只读。
模式：row（子系统数据）。
为什么是它：BuildContext 的职责单一，放在 TBuilder 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 TBuilder。
结构后果：字段保持：struct Arena *arena; struct Symbols *sym; struct TypeCheck *ty。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：BuildContext -> BuildContext。

## BuildRun

类型：BuildRun
文件：selfhost/ct-ast/build/Module.h.ct
分类：row
责任：BuildRun 位于 selfhost/ct-ast/build/Module.h.ct；字段：const char **inputs, int ninput, int i 等 19 字段。
不变量：19 个字段由 Module 方法写；外部只读，计数与容量成对。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Module；view 只读。
模式：row（子系统数据）。
为什么是它：BuildRun 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：const char **inputs; int ninput; int i; int u; int o; int cn; int *dirty; int *cstate; int *corder; const char *outdir; const char *oarg; const char *ccpath; char *cmd; int cmdcap; int code; int st; char *root; int root_u; int rc。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：BuildRun -> BuildRun。

## Diag

类型：Diag
文件：selfhost/ct-ast/diag/Diag.h.ct
分类：object
责任：Diag 位于 selfhost/ct-ast/diag/Diag.h.ct；字段：struct Warn * warns, int nwarns, int wcap 等 12 字段（第 11 个 `int codes` 之后是 SH-209 DG-09 收进来的 `int deny_deprecated`，即 LANG-63 的 `--deny-deprecated` 运行策略）。
不变量：12 个字段由 Diag 方法写（`deny_deprecated` 由 `DiagCfg::deny_deprecated` 写默认会话 `g_diag`）；外部只读，计数与容量成对。
状态归属：Diag。
生命周期：随 Diag；会话/行按入口或池管理。
依赖及注入：由 Diag 注入；不反向拥有 Symbols/Arena。
对外接口：grow_warns, sem_error, type_fail, record_sig_warn, record_arity_warn, record_type_warn, record_amb_warn, record_recv_warn, record_loop_warn, record_slice_warn, record_deprecated, record_str_warn …。
变化点：保持 object；写者收回 Diag；view 只读。
模式：object（子系统数据）。
为什么是它：Diag 的职责单一，放在 Diag 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Diag。
结构后果：字段保持：struct Warn * warns; int nwarns; int wcap; int nsem; int strict; int sig_errs; int leaks_error; int types_level; int types_class_mask; int types_class_level; int codes; int deny_deprecated。原文件级 `static int g_deny_deprecated` 已删除（DG-09 (a) 片，D-117）：`emit_json` / `emit` 两处读取改为 `self->deny_deprecated`，`DiagCfg::deny_deprecated(int)` 改写 `g_diag.deny_deprecated`；方法数不变（30 实例 + 1 static `new`），无新增 `get()`/类型/`char *`/`goto`。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：Diag -> Diag。

## Lexer

类型：Lexer
文件：selfhost/ct-ast/lex/Lexer.type.ct
分类：namespace
责任：Lexer 位于 selfhost/ct-ast/lex/Lexer.type.ct；字段：struct LexCursor cursor, struct LexToken token, struct LexView view, Vec<char> cbuf 共 4 字段。
不变量：4 个字段由 Lexer 方法写；外部只读，`cbuf` 由 `Vec<char>` 管理。
状态归属：Lexer；进程期唯一实例由既有 `Lexer::get()` 内 function-local `static struct Lexer lexer_session` 持有（SH-209 DG-09 阶段 II 第二十四片），文件作用域无 `g_lexer`。
生命周期：进程期单例（`get()` 内 function-local static）；会话/行按入口或池管理。
依赖及注入：由 Lexer 注入；不反向拥有 Symbols/Arena。
对外接口：view_ok, suffix, tok_view, sync, scan_digit, next_impl, next, init, peek, patch, static get；LexOps 的 tok_is, tok_prefix, tok_copy, tok_cstr, tok_first；LexerNs 的 num_accumulate。
变化点：保持 namespace；写者收回 Lexer；view 只读。
模式：namespace（子系统数据）。
为什么是它：Lexer 的职责单一，放在 Lexer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Lexer。
结构后果：字段保持：struct LexCursor cursor; struct LexToken token; struct LexView view; Vec<char> cbuf。原文件级 `static struct Lexer g_lexer;` 已删除（DG-09 阶段 II 第二十四片，D-117）：实例改由既有 `Lexer::get()` 内 function-local `static struct Lexer lexer_session;` 持有并返回地址，`get()` 名/签名/可见性与 main.ct/ParseUnit.h.ct 调用面不变；未新增 get()/类型/字段/方法/`char *`/goto，无 D-116 形态。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：Lexer -> Lexer。

## Module

类型：Module
文件：selfhost/ct-ast/build/Module.h.ct
分类：object
责任：Module 位于 selfhost/ct-ast/build/Module.h.ct；字段：const char * path, struct Program program, struct RunOptions opts 等 6 字段。
不变量：6 个字段由 Module 方法写；外部只读。
状态归属：Module。
生命周期：随 Module；会话/行按入口或池管理。
依赖及注入：由 Module 注入；不反向拥有 Symbols/Arena。
对外接口：fail,fail_emit,read_file,load_unit,setup_builtin_live,build_main,emit_program,write_header,write_map,write_model,slices_init,c_boundary_for,cycle_check,find_builtin,io_call_count,io_first_line,io_first_name,io_header_mask_tail,leaks_for,path_dir,scan_forward_type_aliases。
变化点：保持 object；写者收回 Module；view 只读。
模式：object（子系统数据）。
为什么是它：Module 的职责单一，放在 Module 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 Module。
结构后果：字段保持：const char * path; struct Program program; struct RunOptions opts; struct Cache * cache; struct BuildCtx ctx; struct BuiltinLayer builtins。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：Module -> Module。

## Pkg

类型：Pkg
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：Pkg 位于 selfhost/ct-ast/pkg/PkgText.h.ct；字段：Vec<char *> owned, const char *prog, const char *version。
不变量：3 个字段由 PkgStore 方法写；外部只读。
状态归属：PkgStore。
生命周期：随 PkgStore；会话/行按入口或池管理。
依赖及注入：由 PkgStore 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 PkgStore；view 只读。
模式：row（子系统数据）。
为什么是它：Pkg 的职责单一，放在 PkgStore 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 PkgStore。
结构后果：字段保持：Vec<char *> owned; const char *prog; const char *version。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：Pkg -> Pkg。

## PkgRec

类型：PkgRec
文件：selfhost/ct-ast/pkg/PkgText.h.ct
分类：row
责任：PkgRec 位于 selfhost/ct-ast/pkg/PkgText.h.ct；字段：const char *name, const char *version, const char *publisher 等 10 字段。
不变量：10 个字段由 RecBuffer 方法写；外部只读。
状态归属：RecBuffer。
生命周期：随 RecBuffer；会话/行按入口或池管理。
依赖及注入：由 RecBuffer 注入；不反向拥有 Symbols/Arena。
对外接口：直接字段访问。
变化点：保持 row；写者收回 RecBuffer；view 只读。
模式：row（子系统数据）。
为什么是它：PkgRec 的职责单一，放在 RecBuffer 下可共享上下文。
为什么不是更简单写法：为每行建独立对象会复制 owner/表状态。
为什么不是别的模式：不做额外 singleton，生命周期随 RecBuffer。
结构后果：字段保持：const char *name; const char *version; const char *publisher; const char *kind; char *url; const char *tag; const char *commit; char *store; const char *digest; const char *action。
测试策略：check-ast 0 failed；`tools/lexer_state_check.py` + `test/ast/p209_lexer_state.sh`；p86_tokens / p86_capi / p86_docs / lang8_float_dot 夹具；goldens 33/33。
C 名映射：PkgRec -> PkgRec。

## SH-209 DG-09 阶段 II 第二十四片（`Lexer` 的持有槽）

- 迁移前：`static struct Lexer g_lexer;`（`Lexer.type.ct` L249，D-117 (b) 文件作用域
  值定义，连同「实例必须在 impl 之后」的 vptr 顺序注释）是唯一实例，
  `Lexer::get()` 返回其地址；文件内仅两处引用（该定义 + `return &g_lexer;`）。
- 迁移后：该文件作用域定义与注释删除；同一进程期实例由既有 `Lexer::get()` 内
  function-local `static struct Lexer lexer_session;` 持有并返回。函数作用域按 D-117
  口径不计入 (a)/(b)，不新增文件作用域持有槽；该单元迁移后没有任何文件作用域数据定义。
- 不变：`Lexer::get()` 名/签名/可见性（`pub static struct Lexer *`）与
  `main.ct` / `ParseUnit.h.ct` 的 `lex::Lexer::get()` 调用面；`impl Lexer` 的 10 个
  固有实例方法与唯一 static `get()`、`impl LexOps for Lexer` 的 5 个 trait 实例方法、
  `impl LexerNs` 的 `num_accumulate`、6 个类型布局（`Lexer` 4 字段、`LexView` 17、
  `LexCursor` 7、`LexToken` 8、`TokView` 2、`LexerNs` 0）。未新增 `get()`/类型/字段/方法/
  `char *`/goto，无 D-116 形态，未改 `--emit-c` 产物集/ABI；`g_pkg`/`g_pat` 未动。
- `Lexer` 带一个 trait impl（`impl LexOps for Lexer`）：`LexOps` 的 vptr 初始化器进入
  `get()` 内 function-local static，走既有 `emit_vptr_stmts` 路径（与 `EmitBoundary.c`
  的 `entry`、`StmtMatch.c` 的 `match_host`、第十二至二十三片一致）。
- 验证：`tools/lexer_state_check.py`（24 例自测）+ `test/ast/p209_lexer_state.sh`；
  `--class a` 0、`--class b` **107 → 106**、`--register` rows=106 scan=106 diff=0、
  `ns_stateful_types` 15 不变；seed 两段自举重签并 `check-seed` 两轮逐字节；行为夹具
  `p86_tokens` / `p86_capi` / `p86_docs` / `lang8_float_dot`。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`Module::slices_init()` 的 5 条 slice 单例 → function-local `static`

`build/Module.h.ct` 的 5 条 (b) slice 单例（`g_paths`/`g_scan`/`g_layout`/`g_modunits`/`g_cc`）已删除并按
D-119 捆绑迁移为 `Module::slices_init()` 内 function-local `static`（`paths_session`/`scan_session`/
`layout_session`/`modunits_session`/`cc_session`），`g_mslices.<slot>` 指向局部会话；`g_mslices`（178 处引用）、
`g_options`/`g_build`/`g_load`/`g_finish`、`g_module` 保持文件作用域留给后续片。`--class b` 74 → 69，
`--register` rows=69 diff=0，`ns_stateful_types` 15；`Module` 行 [9]/[12] 同步。

## SH-209 DG-09 阶段 II 捆绑片（D-119 尾片）：`Module::slices_init()` 余下 4 条 slice 单例 → function-local `static`

`build/Module.h.ct` 的剩余 4 条 (b) slice 单例（`g_options`/`g_build`/`g_load`/`g_finish`）已删除并迁移为
`Module::slices_init()` 内 function-local `static`（`options_session`/`build_session`/`load_session`/
`finish_session`）。至此 9 条 slice 单例全部为 function-local static；`g_mslices`（不变）与 `g_module`
（`Module::get()` 单例）是仅剩的两条文件作用域数据。`--class b` 69 → 65，`--register` rows=65 diff=0，
`ns_stateful_types` 15；`Module` 行 [9]/[12] 同步。
