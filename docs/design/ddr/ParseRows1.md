# DDR — Parser/ParseSupport 行批 1

> S0.5-02 W1；grammar，17 项。

## ParseBody

类型：ParseBody
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseBody 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p, struct ParseTrait *tr, struct ParseGeneric *gen 等 5 字段。
不变量：5 个字段由 ParseBody 方法写；外部只读。
状态归属：ParseBody。
生命周期：进程期单例，由 ct_parse_bind() 内 function-local static 持有（SH-209 DG-09 阶段 II 捆绑片，D-119）；不再有文件作用域持有槽。
依赖及注入：由 ParseBody 注入；不反向拥有 Arena/Lexer。
对外接口：borrow_struct_of, check_borrow_param, raw_text_node, parser_record_use_clause, parser_out_index, parser_out_report, parser_out_scan, parser_out_scan_chain, parser_out_check_body, parser_record_body_ahead, parser_register_field, parser_ensure_pend_fields …。
变化点：保持 object；写者收回 ParseBody；view 只读。
模式：object（解析期数据）。
为什么是它：ParseBody 的职责单一，放在 ParseBody 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseBody。
结构后果：字段保持：struct Parser *p; struct ParseTrait *tr; struct ParseGeneric *gen; struct ParseEnum *en; struct ParseImpl *imp。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseBody -> ParseBody。

## ParseDecl

类型：ParseDecl
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseDecl 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p。
不变量：1 个字段由 Parser 方法写；外部只读。
状态归属：Parser。
生命周期：随 ParseDecl；会话型由 parse 入口重置，行型随池。
依赖及注入：由 ParseDecl 注入；不反向拥有 Arena/Lexer。
对外接口：top_decl_map_guard, top_decl_own_guard, struct_def_ahead, type_alias_ahead, parse_type_alias, append_node, ensure_rels, skip_import, top_decl, parse_namespace, drop_release_walk, drop_release_scan。
变化点：保持 object；写者收回 ParseDecl；view 只读。
模式：object（解析期数据）。
为什么是它：ParseDecl 的职责单一，放在 ParseDecl 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseDecl。
结构后果：字段保持：struct Parser *p。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseDecl -> ParseDecl。

## ParseEnum

类型：ParseEnum
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseEnum 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p, struct ParseTrait *tr, struct ParseGeneric *gen 等 5 字段。
不变量：5 个字段由 ParseEnum 方法写；外部只读。
状态归属：ParseEnum。
生命周期：进程期单例，由 ct_parse_bind() 内 function-local static 持有（SH-209 DG-09 阶段 II 捆绑片，D-119）；不再有文件作用域持有槽。
依赖及注入：由 ParseEnum 注入；不反向拥有 Arena/Lexer。
对外接口：ped_early_tmpl, ped_tparams, ped_payload, ped_adt_variants, ped_adt_template, ped_enum_consts。
变化点：保持 object；写者收回 ParseEnum；view 只读。
模式：object（解析期数据）。
为什么是它：ParseEnum 的职责单一，放在 ParseEnum 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseEnum。
结构后果：字段保持：struct Parser *p; struct ParseTrait *tr; struct ParseGeneric *gen; struct ParseImpl *imp; struct ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseEnum -> ParseEnum。

## ParseGeneric

类型：ParseGeneric
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseGeneric 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p, struct ParseTrait *tr, struct ParseEnum *en 等 5 字段。
不变量：5 个字段由 ParseGeneric 方法写；外部只读。
状态归属：ParseGeneric。
生命周期：进程期单例，由 ct_parse_bind() 内 function-local static 持有（SH-209 DG-09 阶段 II 捆绑片，D-119）；不再有文件作用域持有槽。
依赖及注入：由 ParseGeneric 注入；不反向拥有 Arena/Lexer。
对外接口：impl_declares, check_generic_bounds, check_struct_bounds, check_trait_bounds, tmpl_raw_scan, check_tmpl_value_positions, parse_trait_inst_args, enum_adt_ahead。
变化点：保持 object；写者收回 ParseGeneric；view 只读。
模式：object（解析期数据）。
为什么是它：ParseGeneric 的职责单一，放在 ParseGeneric 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseGeneric。
结构后果：字段保持：struct Parser *p; struct ParseTrait *tr; struct ParseEnum *en; struct ParseImpl *imp; struct ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseGeneric -> ParseGeneric。

## ParseImpl

类型：ParseImpl
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：object
责任：ParseImpl 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct Parser *p, struct ParseTrait *tr, struct ParseGeneric *gen 等 5 字段。
不变量：5 个字段由 ParseImpl 方法写；外部只读。
状态归属：ParseImpl。
生命周期：进程期单例，由 ct_parse_bind() 内 function-local static 持有（SH-209 DG-09 阶段 II 捆绑片，D-119）；不再有文件作用域持有槽。
依赖及注入：由 ParseImpl 注入；不反向拥有 Arena/Lexer。
对外接口：pim_sig_check, pim_abi_marker_ahead, pim_method_node, pim_missing_check, pim_drop_scan, pim_inherent, pim_dup_check, ptr_tparams, pfun_tparams, pfun_proto, pfun_global_var, pii_type_args …。
变化点：保持 object；写者收回 ParseImpl；view 只读。
模式：object（解析期数据）。
为什么是它：ParseImpl 的职责单一，放在 ParseImpl 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 ParseImpl。
结构后果：字段保持：struct Parser *p; struct ParseTrait *tr; struct ParseGeneric *gen; struct ParseEnum *en; struct ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseImpl -> ParseImpl。

## ParseSlices

类型：ParseSlices
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseSlices 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：struct ParseTrait *tr, struct ParseGeneric *gen, struct ParseEnum *en 等 5 字段。
不变量：5 个字段由 Parser 方法写；外部只读。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseSlices 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：struct ParseTrait *tr; struct ParseGeneric *gen; struct ParseEnum *en; struct ParseImpl *imp; struct ParseBody *body。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseSlices -> ParseSlices。

## ParseState

类型：ParseState
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseState 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：int *build_mode, int *check_mode, int types_mode 等 18 字段。
不变量：18 个字段由 Parser 方法写；外部只读，计数与容量成对。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseState 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：int *build_mode; int *check_mode; int types_mode; int c_strict; const char *c_base; int unit_is_hdr; int seen_decl; int *rel_line; const char *cur_record; int field_pub; int field_col; const char *out_names[16]; int pendcap; int scan_only; int decl_pub; int slice_used; int recv_declared; int fn_base。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseState -> ParseState。

## ParseTables

类型：ParseTables
文件：selfhost/ct-ast/grammar/Parser.h.ct
分类：row
责任：ParseTables 位于 selfhost/ct-ast/grammar/Parser.h.ct；字段：const char **rels, int nrels, struct Call *calls 等 9 字段。
不变量：9 个字段由 Parser 方法写；外部只读，计数与容量成对。
状态归属：Parser。
生命周期：随 Parser；会话型由 parse 入口重置，行型随池。
依赖及注入：由 Parser 注入；不反向拥有 Arena/Lexer。
对外接口：直接字段访问。
变化点：保持 row；写者收回 Parser；view 只读。
模式：row（解析期数据）。
为什么是它：ParseTables 的职责单一，放在 Parser 下可共享 parse 上下文。
为什么不是更简单写法：为每行建独立对象会复制 wire/scratch。
为什么不是别的模式：不做额外 singleton，生命周期随 Parser。
结构后果：字段保持：const char **rels; int nrels; struct Call *calls; int ncalls; int callcap; struct MapTable *maps; int nmaps; int mapcap; const char *ns_decl。
测试策略：parser 夹具/诊断逐字；check-ast 0 failed；goldens 33/33。
C 名映射：ParseTables -> ParseTables。

## SH-209 DG-09 阶段 II 捆绑片（D-119）：`Parser` 的 `ParseGeneric` / `ParseEnum` / `ParseImpl` / `ParseBody` 四个 slice 单例收进 `ct_parse_bind()` 的 function-local `static`

同一文件同一宿主（`grammar/Parser.h.ct` 的 `Parser`）的 5 条 (b) slice 单例按 D-119 捆绑为一片。本段覆盖
其中四条：文件作用域值定义 `static struct ParseGeneric g_gen;`、`static struct ParseEnum g_en;`、
`static struct ParseImpl g_imp;`、`static struct ParseBody g_body;`（原 L250–253）删除，改为既有
`ct_parse_bind(...)` 内 function-local `static struct ParseGeneric gen_session;` /
`static struct ParseEnum en_session;` / `static struct ParseImpl imp_session;` /
`static struct ParseBody body_session;`，该函数内 `g_parse.slices.{gen,en,imp,body}` 与四条会话之间的
全部 `&g_*` 引用改为对应局部变量地址；`g_parse`/`g_parse_decl` 仍按原样接线（本片不动）。
`ParseTrait` 的 `g_tr` 见 `ParseRows2.md` 同片段。

- **形态合规**：D-117 形态优先，持有槽为函数作用域，无新文件作用域持有槽、无新类型/字段/方法/get()、
  无 `char *`/goto、无 D-116 形态；未改 `--emit-c` 产物集/ABI。四类型各 5 字段布局与 15 / 6 / 16 / 15
  个 trait 实例方法（`ParseImpl` 10+6，`ParseBody` 13+2）全部保持。
- **vptr**：四个类型均带 trait impl（`ParseGenericOps`、`ParseEnumOps`、`ParseImplOps`+`ParseFuncOps`、
  `ParseBodyOps`+`ParseFieldOps`），生成 C 的 trait vptr 初始化器随实例进入 `ct_parse_bind()` 内
  function-local static（既有 `emit_vptr_stmts` 路径），`bootstrap/ct-ast/Parser.c` 删除 5 条文件级
  初始化器、在 `ct_parse_bind()` 内新增 5 条带 vptr 初始化器的 local static，行数不变。
- **验收**：`--class a` 0；`--class b` **99 → 94**（5 条，baseline 130 不动，ratchet ok）；
  `ns_stateful_types` 15（不变）；`--register` rows=94 scan=94 diff=0；seed 两段自举重签
  （144,500 行不变，仅 `Parser.c` 与 manifest 变化），`check-seed` 两轮逐字节；`check-ast` 全绿；
  g1/g6/g7、libc/charstr ratchet、`oo-gates` 4/4、`source_audit_gate.py --ct` 0 over baseline
  （`Parser.h.ct` H3 8 → 2，保留 `g_parse`/`g_parse_decl` 两条；H4 4 / H5 45 不变）、
  `p88_metrics` 9/9（发射 C 131272 不变）。
- **红→绿**：新增 `tools/parserslices_state_check.py`（34 例自测；每个迁移点含「文件作用域定义复现 /
  local static 缺失 / 接线改回 `&g_*`」三个负例）+ `test/ast/p209_parserslices_state.sh` 接
  `check-ast`；改前源码 + 新 checker 41 条违规（5 个旧定义、5 个旧名、5 个 local 缺失与 26 条接线
  缺失逐条列出），改后 checker/探针 rc=0。
- **台账**：`oo-global-owners.tsv` 删 5 行；`oo-type-spec.tsv` 的 5 个 host 行与 `ParseSlices` 行改记
  function-local 持有槽；source-audit baseline H3 8 → 2；p88/阶段 II 卡/backlog/D-117 捆绑片段同步；
  前 31 片探针与 D-119 片探针的绝对 `b/rows` pin 同步为 94，`ns_stateful_types` pin 保持 15。
