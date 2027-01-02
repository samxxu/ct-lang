# REF-1 W6f 报告：R6-fn 收口（9→0 个 >250）；类型/反向 import/R6-2c 未做

> **本报告不写「重构完成」，也不写「G1 交付」。** 本轮只交付 R6-fn：
> 余下 **9** 个 >250 函数逐函数红→绿降到 ≤250，全树 `fn_size --all --max 250`
> **0** 个超限。类型 13 条 / 8 类型、反向 import、R6-2c 按片停，给出现状与
> 独立方案，未改 `deps`、未拆类型。版本保持 **1.3.1**，REF-1 归 `v1-PH-3`；
> 未 push、未 tag、未改 `CTC_VERSION`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6f`，分支 `issue/ref1w6f` |
| 基线 | `18eef2940`（W6e HEAD） |
| 本轮 HEAD | `8550d06cf`（源码+seed；文档提交随后） |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现与红证）；REQ/EDITOR 记录式签收待补 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-fn | 余 9 个函数 ≤250（9→0） | **交付** | §1；`sh test/ref1/run.sh R6-fn` 21 passed |
| 类型 ≤12/12 | 13 条 / 8 类型 | **未做（按片停）** | §3 |
| 反向 import | grammar→semantics 55、lir/tir→grammar 2 | **未做（按片停）** | §4 |
| R6-2c | build deps → program/semantics/emit/lir | **未做（独立立项）** | [方案](ref1-r6-2c-project.md) |

## 1 R6-fn（9 个，全部交付）

| 函数 | 前 | 后 | 拆出的 helper（final lines） |
| --- | ---: | ---: | --- |
| `parse_enum_def` | 399 | 205 | `ped_tparams` 64 / `ped_payload` 45 / `ped_adt_variants` 50 / `ped_adt_template` 48 / `ped_enum_consts` 37 |
| `parse_impl` | 397 | 239 | `pim_sig_check` 102 / `pim_method_node` 38 / `pim_missing_check` 25 / `pim_drop_scan` 14 |
| `parse_func` | 329 | 228 | `pfun_tparams` 99 / `pfun_proto` 27 |
| `parse_type` | 382 | 101 | `tp_qualified` 94 / `tp_ident_bare` 214 |
| `parse_trait` | 383 | 150 | `ptr_method` 242 |
| `parse_impl_inst` | 375 | 229 | `pii_tparams` 83 / `pii_self_type` 51 / `pii_new_impl` 44 |
| `MapBuild.parse` | 361 | 249 | `mapb_host` 114 / `mapb_cover` 25 |
| `parse_expr_stmt_node` | 390 | 203 | `pes_plain_assign` 149 / `pes_compound` 49 |
| `pat_parse_atom` | 326 | 174 | `ppa_variant` 161 |

```console
$ python3 tools/fn_size.py --all --max 250
fn_size: 2086 function(s) measured, cap 250, baseline 2d444630f
$ sh test/ref1/run.sh R6-fn
test/ref1: 21 passed, 0 failed
```

### 1.1 红证（T-7）

每个函数各一个 `test(ref1): R6-fn <fn> 红` 提交，父提交即实现提交；红证在
提交正文与 `test/ref1/run.sh` 的 `check_fn_cap --cap 250` 行。基线
`18eef2940` 的原始输出（各函数一行）：

```console
check_fn_cap: FAIL: parse_enum_def is 399 lines (cap 250)
check_fn_cap: FAIL: parse_impl is 397 lines (cap 250)
check_fn_cap: FAIL: parse_func is 329 lines (cap 250)
check_fn_cap: FAIL: parse_type is 382 lines (cap 250)
check_fn_cap: FAIL: parse_trait is 383 lines (cap 250)
check_fn_cap: FAIL: parse_impl_inst is 375 lines (cap 250)
check_fn_cap: FAIL: parse is 361 lines (cap 250)
check_fn_cap: FAIL: parse_expr_stmt_node is 390 lines (cap 250)
check_fn_cap: FAIL: pat_parse_atom is 326 lines (cap 250)
```

### 1.2 拆分中自伤与修正

| 现象 | 根因 | 修正 |
| --- | --- | --- |
| `Vec`/`Option` 核心层报 `expected a method name` | `parse_type` 拆出 `tp_ident_bare` 时漏了 3 处 `n = strlen(out)`，`n` 回到 0，下一标识符被当类型吞掉 | 三处 `parse_inst_type`/`parse_trait_inst_type` 后恢复 `n = (int)strlen(out)`；`30_enum`/`124_generic_struct`/`219_generic_trait` 复跑 ok |
| 首次 `parse_impl_inst` 拆分后 build 静默失败 | 把整个方法循环搬进 free helper，helper 调用 `self->out_check_body` 等 vtable 方法；首版在拿掉 `mline` 赋值/参数后触发 | 放弃该切法（`git checkout` 回退，未入库）；改为只拆头/`self` 类型/`N_IMPL` 建立三段，方法循环留在原方法，build 与 16 个泛型/ADT 夹具复跑 ok |

以上均未留下半成品；被回退的尝试不在提交历史里。

## 2 回滚

| 片 | 回滚 | 影响面 |
| --- | --- | --- |
| 单函数 | 成对 `git revert <test> <impl>` | 该函数回原行数，其余函数不动 |
| 本批全部 | `git revert` 9 对提交 + seed 提交 | 源码与 seed 回 W6e |
| R6-fn 测试夹具 | `git revert` 对应 `test` 提交 | `test/ref1/run.sh` 少一行断言 |

seed 提交 `84af12587` 只由 `gen-seed.sh` 生成，回滚本批时最后回滚它。

## 3 类型 ≤12/12：13 条 / 8 类型（未做，按片停）

`python3 tools/module_check.py --limits --fields 12 --methods 12` 仍 13 条：

| 类型 | fields / methods | 备注 |
| --- | --- | --- |
| `ParseSupport` | 22 / 66 | 最大；helper 面已 62 个 `ps_*` 入口 |
| `Parser` | 20 / 23 | 本批新增 helper 全为 free function，未加方法数 |
| `Stmt` | 15 / 25 | 同上 |
| `Expr` | 16 / 18 | |
| `Lexer` | 17 / 0 | 17 字段 |
| `TokenStream` | 17 / 0 | 17 字段 |
| `Memory` | 15 / 16 | 字段/方法均超 |
| `Emitter` | 0 / 14 | 方法 14 |

**为什么本轮不做（不凑数）：**

- [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) 选 B：`types.tsv` **284 行按真实拆分只降不升**。
  任何“把字段/方法搬进新 struct”的拆分都会新增声明行（284→285+），与棘轮字面冲突；
  要么先由 REQ/EDITOR 裁定“拆类型允许临时增行、以超限条数下降为准”，要么走
  “删减字段/合并到既有小类型”的路线。
- 8 个类型都在调用面中心（`Parser`/`Expr`/`Stmt`/`ParseSupport`），拆字段要改
  `symbols`/`ParseSupport`/`Grammar` 的公开入口；不是机械改名。W6 的 ≤12/12 需
  单独一片、逐类型红绿，并同步 `types.tsv` + `module.toml` 的 `types` 互含。

**建议顺序（下一片，每类型一提交）：**

1. `Memory`：own 表（`own_decl/nowner/own_kind/own_var/own_base/own_cap`）与
   leak 状态（`leak_active/leak_frame/leak_impl/ret_owned`）各自成子记录；外部只有
   `semantics::mem_*` 访问器，改点集中。
2. `Lexer` / `TokenStream`：字段按“源位置 / 当前 token / 字面量扫描”分组。
3. `Emitter`：把 2 个查询类方法移到既有 `EmitterQuery`，方法 14→12。
4. `Expr` / `Stmt` / `Parser` / `ParseSupport`：最后做，需先冻结调用面。

## 4 反向 import：grammar→semantics 55、lir/tir→grammar 2（未做，按片停）

| 边 | 实测 | 明细 |
| --- | ---: | --- |
| grammar → semantics | **55** | `Memory` 26、`TypeCheck` 23、`TypeChk` 2、`TypeInfer` 3、`TypeInitRewrite` 1 |
| lir → grammar | 1 | `LowerTypes.h.ct` → `grammar::ExprTypeText` |
| tir → grammar | 1 | `TBuilder.h.ct` → `grammar::ExprTypeText` |

`layering_check.py --reverse-deps` 仍 **0 forbidden edge**：当前表只禁 grammar→tir/lir/emit/build，
未把 grammar→semantics 列为禁止边。所以这是**目标分层**的债，不是现有门禁的红。

**为什么不能机械“入口化”：** 本语言**没有 re-export**（全仓 0 处）。建一个
`semantics/Semantics.h.ct` 只会多一个 unit，grammar 仍看不见 `Memory`/`TypeCheck`
类型；要让 grammar 只依赖一个入口，必须把 55 个调用点改成入口函数（返回纯数据/
诊断），或者把 5 个 semantics unit 合并/下沉。前者是 API 倒置（与 R6-2c 同源），
后者改变类型清单。两者都超出本轮“函数拆分”的边界，故按片停。

**建议：** 与 R6-2c 合并成一个“依赖倒置”项目：先做 `semantics` 入口（S2），
再让 grammar 的 55 个 import 收敛到入口；`ExprTypeText` 下沉到 `ast`/`source`
后再删 lir/tir 的两条边。任何一步都必须保持 `module_check --check --recursive`
无环、`check-ast` 1845、seed 两轮不变。

## 5 R6-2c：独立立项

未动 `build/module.toml` 与 `Module.h.ct`，没有伪造 deps。方案与切片见
[ref1-r6-2c-project.md](ref1-r6-2c-project.md)：S1 ParseEntry → S2 CheckEntry →
S3 EmitEntry → S4 LowerEntry → S5 program 收口 → S6 门禁/回滚。

## 6 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | check-all 内 gate 8 | **1845 passed, 0 failed, 6 skipped** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（106 .c + 108 .h，两轮逐字节，手改负例红）** |
| goldens | `check-goldens-ast.sh` / `check-emit-goldens.sh` | **25/25 · 4/4** |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **138 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK（v1.3.1，10 hard gates）** |

> 第一次终局 `check-all` 在 gate 8 抓到 `p88metrics`：R6-fn 让编译器自身发射 C
> 139191 → 139482（+291），文档仍写旧值。已更新
> [p88_metrics](../history/p88_metrics.md) 并复跑该探针（9 passed）；随后整轮复跑。
> 这是度量文档漂移，不是行为回归：79 用户语料、25 goldens、seed 两轮均未变。


## 7 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`；未写「1.5.0」「v1-PH-5」
  「重构完成」「G1 交付」。
- `bootstrap/` 全部由 `gen-seed.sh` 重新生成，未手改；`check-seed` 两轮逐字节。
- 本报告只主张 R6-fn 交付；类型/反向 import/R6-2c 的未完成如实列出，不折成“基本完成”。
