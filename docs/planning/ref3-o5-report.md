# REF-3 O5 · Expr/Parser/Stmt 子对象化执行报告（S1–S3）

| 项 | 值 |
| --- | --- |
| 范围 | `grammar/Expr.h.ct`、`grammar/Parser.h.ct`、`grammar/Stmt.h.ct`：自由函数宿主 → 带 host/collaborator 的子对象 |
| 基线 | `232ccc906`（v1.4.0，O4 收口） |
| 分支 | `issue/ref3o5`（不 push） |
| 性质 | 纯结构重构；不改用户语法、诊断、生成 C 字节、用户可见 C ABI |
| 状态 | **S1/S2/S3 已交付（2026-12-09）；O5 收口** |
| 验收 | `python3 test/ref3/check_grammar_objects.py`；`selfhost/check-all.sh`；`selfhost/check-seed.sh`；`selfhost/check-sanitizers.sh` |

## 1 M0 红（结构夹具）

`test/ref3/check_grammar_objects.py` 分 stage 1–3，对应 Expr / Parser / Stmt
三片；第 4 项在每个 stage 核对 import 图无环。红证提交 `d5ef7069d`
（`test(ref3): O5 M0 红`）在 baseline 上给出 `FAIL (24 of 28)`：
三片的目标子对象均不存在，converted free functions（`tmpl_*`、`pf_*`、
`trait_*`、`parser_*`、`stmt_ps_*` 等）仍是自由函数宿主。

```console
$ python3 test/ref3/check_grammar_objects.py --structure-only --stage 3   # baseline 232ccc906
check_grammar_objects: FAIL (24 of 28)
  FAIL  ct_ExprSlices composes the six expression sub-objects: missing tmpl, conv, scan, atom, postfix, chain
  FAIL  Expr.h.ct.ct_ExprTemplate is declared
  ... 24 条（Parser/Stmt 的对象同样缺失）
exit: 1
```

同一次 baseline 上 behaviour 四项全绿——红的是对象边界，不是产品差异：

```console
$ python3 test/ref3/check_grammar_objects.py --behaviour-only
  ok    ct-ast builds from the current source
  ok    generated products are byte-identical to baseline (12 files)
  ok    diagnostic transcript is byte-identical to baseline
  ok    S4 product still runs and prints the expected output
check_grammar_objects: OK (4 checks)
```

## 2 S1 · Expr（`e7e521bef`）

`Expr.h.ct` 的 87 个内部 free helper 按调用图收进 6 个同单元子对象：

| 对象 | 职责 | host/collaborator | trait | impl 行 |
| --- | --- | --- | --- | ---: |
| `ct_ExprTemplate` | 模板字面量展开、占位符、flush/fmt | `Expr *e` + 5 个兄弟 | `ExprTemplateOps` | 340 |
| `ct_ExprConvert` | binding 转换、argtemp、strview、out-conv | 同上 | `ExprConvertOps` + `ExprConvertArgOps` | 535 + 24 |
| `ct_ExprScan` | view/iter/borrow 扫描、vararg 告警、cast 判定 | 同上（另持 vararg scratch） | `ExprScanOps` | 451 |
| `ct_ExprAtom` | primary 形式（字面量、`_Generic`、`offsetof`、`$`、qualified path） | 同上 | `ExprAtomOps` + 3 个窄 trait | 510 + 474 + 530 + 95 |
| `ct_ExprPostfix` | 后缀/调用/成员/下标/optional/try | 同上 | `ExprPostfixOps` + 3 个窄 trait | 496 + 456 + 491 + 180 |
| `ct_ExprChain` | 优先级链 `expr_parse_*` | 同上 | `ExprChainOps` | 170 |

- `ct_ExprSlices` 组合六个对象；`ct_expr_bind` 一次性注入 host 与兄弟指针。
- `g_vararg_warned[64]` / `g_nvararg_warned` 两个文件级 scratch 删除，归
  `ct_ExprScan` 的 `vararg_warned` / `nvararg_warned` 字段。
- 自由函数 103 → 16：6 个跨单元入口（`expr_get`、`ct_expr_bind`、
  `expr_borrow_root`、`expr_view_bind`、`expr_iter_push`、`expr_iter_pop`）
  与 10 个 `ct-free: pure` 的字符串分类器。
- `ExprOps` facade（`parse_expr`/`parse_args`/`template_expand`/`parse_unary`
  等）本片保留，方法拆分列入 §11 未完成边界。

## 3 S2 · Parser（`5f898456a`）

`Parser.h.ct` 的 helper 家族收进 5 个同单元子对象，`Parser` 增加
`ct_ParseSlices`（`tr`/`gen`/`en`/`imp`/`body`）：

| 对象 | 职责 | host/collaborator | trait | impl 行 |
| --- | --- | --- | --- | ---: |
| `ct_ParseTrait` | trait 声明读取、签名匹配、默认方法 | `Parser *p` + 4 个兄弟 | `ParseTraitOps` | 483 |
| `ct_ParseGeneric` | 泛型边界、impl 前置、enum-ADT lookahead | 同上 | `ParseGenericOps` | 523 |
| `ct_ParseEnum` | `ped_*` enum/ADT 声明 | 同上 | `ParseEnumOps` | 293 |
| `ct_ParseImpl` | `pim_*`/`ptr_*`/`pfun_*`/`pii_*` impl 与函数声明 | 同上 | `ParseImplOps` + `ParseFuncOps` | 453 + 505 |
| `ct_ParseBody` | out 扫描、字段/use 列表、record body、borrow 参数 | 同上 | `ParseBodyOps` + `ParseFieldOps` | 445 + 198 |

- 两个 `top_decl_*_guard` 原本已收 `ct_ParseDecl *`，按真实宿主改为
  `ct_ParseDecl` 的方法（`ParseTopOps`/`ParseTopOwnOps`），不再以自由函数
  冒充满足宿主。
- 自由函数 77 → 30（inventory 口径；按定义解析为 24）：保留
  `ct_parse_*` C ABI 入口 / `parse_get` / `parser_st_hook` 回调，以及
  `struct_name_text`/`trait_default_edges`/`tmpl_raw_receiver`/`pp_is`
  四个 `ct-free: pure`。
- `ParseOps`/`ParseDeclOps` facade 保留，宽 impl 拆分列入 §11。

## 4 S3 · Stmt（`d8e7c132f`）

`Stmt.h.ct` 的 helper 家族收进 5 个同单元子对象；`ct_StmtSlices` 增加
`agg`/`own`/`brace`/`assign`/`special`：

| 对象 | 职责 | host/collaborator | trait | impl 行 |
| --- | --- | --- | --- | ---: |
| `ct_StmtAgg` | 聚合初始化 lookahead 与构建 | `Stmt *e` + 4 个兄弟 | `StmtAggOps` | 199 |
| `ct_StmtOwn` | AutoDrop / closure / borrow 检查 | 同上 | `StmtOwnOps` | 437 |
| `ct_StmtBrace` | Vec/Map brace 初始化与 key 解码 | 同上 | `StmtBraceOps` | 298 |
| `ct_StmtAssign` | `pdn_*`/`pd_*`/`pes_*` 声明与赋值 | 同上 | `StmtAssignOps` + `StmtAssignBodyOps` | 439 + 163 |
| `ct_StmtSpecial` | `stmt_ps_*` 语句形式 | 同上 | `StmtSpecialOps` + `StmtSpecialAttrOps` | 533 + 102 |

- 自由函数 46 → 6（inventory 口径；按定义解析为 3）：`ct_stmt_bind` /
  `stmt_get` 两个跨单元入口，加 `agg_span_end` 一个 `ct-free: pure`。
- `StmtOps` facade 保留，宽 impl 拆分列入 §11。

## 5 状态、不变量与协作者

- 每个子对象只持两类数据：`struct <Host> *<host>` 回指，以及它实际调用
  的兄弟对象指针；没有第二份 cursor/arena/symbols，也没有新的文件级
  `g_*`。三个 root（`g_expr`/`g_parse`/`g_stmt`）仍是原有的单实例 facade。
- 不变量：一次 parse 只有一条 walk 路径；兄弟指针在 `ct_*_bind` 中一次性
  注入，之后只读；子对象之间不互相 reset 状态；`ct_ExprScan` 是 vararg
  scratch 的唯一 owner。
- 互递归按调用图放在同一单元内，用对象指针互调而不是新增 import 边：
  Expr 的 atom ↔ postfix ↔ chain、Parser 的 trait/generic/impl/body、
  Stmt 的 special/own/assign 都是同文件兄弟指针。

## 6 自由函数 / 对象计数

| 单元 | 自由函数（inventory） | 方法（inventory） | 新对象 | 新窄 trait |
| --- | ---: | ---: | ---: | ---: |
| `Expr.h.ct` | 103 → 16 | 12 → 99 | 6 | 13 |
| `Parser.h.ct` | 77 → 30 | 23 → 70 | 5 | 9 |
| `Stmt.h.ct` | 46 → 6 | 12 → 52 | 5 | 7 |
| 合计 | **226 → 52** | 47 → 221 | **16** | **29** |

所有新子对象的 `impl` 块 ≤600 行（最大 `ExprConvertOps` 535、
`StmtSpecialOps` 533、`ExprAtomPathOps` 530、`ParseGenericOps` 523）。
仅四座 facade（`ExprOps` 1,630、`ParseOps` 2,331、`ParseDeclOps` 716、
`StmtOps` 1,364）仍超 600，见 §11。

## 7 逐字节 / 行为证据

夹具从当前源码重建 ct-ast（seed → emit → cc），与 baseline 逐字节比较：

- 12 个产物 sha256 全部相同（S1 `out.c`；S2 `greeter.c`；S3 `main.c`、
  `ct_runtime.c`、`ct_runtime.h`；S4 `greeter.c`、`Vec.c`、`String.c`、
  `Str.c`、`Str.h`、`String_.h`、`Vec.h`）；
- 诊断 transcript sha256 `1c949289…` 不变（`L31_14_assign.ct`，rc=1）；
- S4 产物运行输出与 `greeter.expected.out` 一致；
- `check-warnings.sh` 748/0；`check-grammar-objects` 82 checks。

## 8 门禁

| 门禁 | 结果 |
| --- | --- |
| `check-all.sh` | **OK（10 道硬门禁绿）** |
| gate 1 `test/run` | 4/0 |
| gate 7 pkg | 168 passed, 0 failed |
| gate 8 `check-ast` | 1860 passed, 0 failed, 7 skipped |
| gate 9 warnings | 748/0 |
| gate 10 semantics | 24 |
| gate 11 docs | OK（6087 relative links / 661 files；v1.4.0；10 hard gates） |
| gate 12 goldens | 33/33 + emit goldens 4/4 |
| gate 13 seed | 123 `.c` + 125 `.h`，两轮 byte-identical，手改负例红 |
| gate 14 security | 10 PASS |
| gate 15 lib contract | 27 checks |
| `check-sanitizers.sh` | **OK（712 checks，无 sanitizer 报告）** |

## 9 提交

| sha | 内容 |
| --- | --- |
| `d5ef7069d` | M0 红：三片对象边界夹具 + baseline 红证 |
| `e7e521bef` | S1：Expr 6 个对象、103→16 自由函数 |
| `5f898456a` | S2：Parser 5 个对象、77→30 自由函数 |
| `d8e7c132f` | S3：Stmt 5 个对象、46→6 自由函数 |
| 本提交 | bootstrap seed 重生成（123 `.c` + 125 `.h`）、report、计划状态 |

## 10 未完成 / 边界

1. **facade 宽 impl 未拆**：`ExprOps` 1,630、`ParseOps` 2,331、
   `ParseDeclOps` 716、`StmtOps` 1,364 仍是单块；本片只把自由函数宿主
   对象化，方法级拆分留 O5b/O6。夹具对这四个 facade 显式 skip。
   **O5b 已收口（2026-12-09）**：[O5b 报告](ref3-o5b-o6s3-report.md)。
2. **卫星空壳未动**：`ExprStaticType`、`ExprTypes`、`StmtMatch` 等 9+6 个
   `int unused` 单元仍是文件级命名空间；它们已在 O5 之外登记，未在本片
   改成对象。**O5b 已收口（2026-12-09）**：[O5b 报告](ref3-o5b-o6s3-report.md)。
3. `g_expr`/`g_parse`/`g_stmt` 三个 root 单例保留（facade 实例，不是
   scratch）；`g_maps` 仍是 Parser 拥有的 heap 块。
4. 子对象用 `struct <Host> *` 回指共享 cursor/arena/symbols，而不是
   评审建议的独立 `ExprEnv`/`ParseEnv` 值对象；这是按调用图落地的最小
   缝，进一步收窄为 env 注入留 O6。
5. 31 个内部 `pub` helper（`expr_parse_*`、`parser_out_*`、`stmt_ps_*` 等）
   由文件级函数改为对象方法后不再出现在生成头；它们没有跨单元消费者，
   与 O4 的 58 个 `tb_*` 同口径。用户可见 C ABI（`ct_parse_*`、`ct_expr_*`、
   `ct_stmt_*`、`ct_tir_*`、`ct_emit_*` 等入口）未改。
6. `p88_metrics` 的 `emitted_after` 157051 → 159932（+2881 行，对象
   vtable/转发与注入）；`tools/b4_layout_check.py` 的 primary 夹具从
   “文件级 static helper”改为 `ct_ExprAtom` 方法，判据不变。
7. 未 push、未 bump 版本、未打 tag；`bootstrap/ct-ast` 与
   `MANIFEST.sha256` 在收口提交内重生成，seed 两轮为源码定点。
