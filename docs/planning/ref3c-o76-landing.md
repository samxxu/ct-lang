# REF-3c O7.6 落地记录：诊断、符号与源位置 10 单元 134 条、608 → 474

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O76-LANDING-1`（O7.6 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：10 个单元的 134 条未标自由函数 → 0；`free_fn_check` 608 → **474**；`pure` 26（未动）、`ffi` 17、`callback` 67 |
| 基线 | `e1e262d9c`（O7.5 收口后 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) · [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) §5 · [O7.5 落地记录](ref3c-o75-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §8 |

> 本文件回答 O7.6 的四项交付：①`Symbols` 按 D-045/D-064 方法化
> （9 个表访问器 + `Symbols::new`、14 条表行 helper 内联、6 条 static
> helper 进 `ct_SymRows`，1,058 处链式调用源码零改动）；②`Diag` 不增长
> 31 方法面，`Pos` 入口落 4 个 <=12 companion，`FILE *` sink 保留
> `callback`；③source/SymbolsTypeText/DiagRegistry 的 helper 落静态
> namespace，4 个变参 C 入口保留 `ffi`；④每个 unit 先红后绿、独立提交，
> fixture 与 seed 同 commit（B7/B11）。

## 1. 结论总表

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `source/Pos.type.ct` | 2 | 0 | `ct_PosNs` 2 |
| `source/Span.type.ct` | 3 | 0 | `ct_SpanNs` 3 |
| `source/LineIndex.type.ct` | 6 | 0 | `ct_LineIndexNs` 6（`push` 私有） |
| `source/SourceFile.type.ct` | 6 | 0 | `ct_SourceFileNs` 6 |
| `source/Intern.h.ct` | 6 | 0 | `ct_InternNs` 5（`hash` 私有）+ `ct_internf` 1 `ffi` |
| `source/Sh.h.ct` | 20 | 0 | `ct_TextNs` 8 + `ct_ScratchNs` 9 + 3 `ffi` 变参 |
| `diag/DiagRegistry.type.ct` | 2 | 0 | `ct_DiagCodeNs` 2 |
| `symbols/SymbolsTypeText.type.ct` | 23 | 0 | `ct_TypeTextNs` 12 + `ct_TypeInstNs` 11 |
| `diag/Diag.h.ct` | 36 | 0 | `ct_DiagBanner` 9 / `ct_DiagWarn` 11 / `ct_DiagCfg` 11 / `ct_DiagStats` 4 + `diag_loc` 1 `callback` |
| `symbols/Symbols.type.ct` | 30 | 0 | `Symbols` 10（9 accessor + `new`）+ `ct_SymRows` 6；14 条行 helper 内联 |
| 账目 | 608 | **474** | 减少 134 = 每 unit 2+3+6+6+6+20+2+23+36+30 |
| tagged | 110 | **115** | `ffi` 17 / `callback` 67 / `entry` 5 / `pure` 26 |
| 类型级 | `171` behaviour type(s)，0 pinned / 0 new free instance/factory | 新增 15 个 0 状态宿主（source 8 / diag 3 / symbols 4） |
| 类型上限 | `71 pinned / 31 over-cap behaviour / 40 row-with-methods / 0 removed`（与 O7.5 相同） | 每个新宿主 ≤12 方法，未向 baseline 加行 |
| 版本 | 1.7.0 未变；无 tag、无 push | |

## 2. `Symbols`：D-045/D-064 方法化

`Symbols` 保持 11 字段、`types.tsv` 的 `host` kind 和 87 条记录方法不变，
公开方法面恰好 10：

- 9 条 `sym_*` → `impl Symbols` 实例方法（`scope` / `ctx` / `types` /
  `bares` / `aliases` / `imports` / `adt` / `fns` / `cnames`），方法体仍是
  `return &self-><table>`；
- `symbols_new` 删除，`main.ct` 与 13 处 fixture 改 `Symbols::new()`；
- 14 条 `fnparam_rows_at/push` … `struct_rows_at/push` 内联到 20 个调用点
  （`at` 变 null-safe 三元式，`push` 保持 `!t || rows_ensure(...) != 0`
  的同一失败分支），不引入表方法；
- 6 条 static helper 进 `ct_SymRows`，方法数 6 ≤12。

**1,058 处链式调用不改绑局部**：`sym_scope(s)->find_var(x)` 只把访问器改写成
`s->scope()->find_var(x)`，链的形状和求值顺序不变；默认 LIR 路径与
seed 两轮 fixpoint / 33/33 goldens 证明降级结果正确。**实测偏差**：`CT_LIR=0`
的 AST 自举只对“访问器结果立刻被调用的 9 个点”拒绝（外层调用是 trait
方法时 `hoist_chain_pointer_receiver` 只收 aux 8/10）；这 9 处落局部绑定
（`struct BareTable *bt = ...; bt->alias_kind(...)`），其余 1,049 个链式
点保持内联。9 处见下表；不新增用户语法、不改诊断触发条件。

| # | 位置 | 链 |
| ---: | --- | --- |
| 1 | `grammar/Expr.h.ct:549` | `adt()->find_struct` |
| 2 | `grammar/Expr.h.ct:2926` | `bares()->alias_kind` |
| 3 | `grammar/Expr.h.ct:2930` | `ctx()->find_var` |
| 4 | `grammar/Expr.h.ct:2948` | `bares()->alias_full_text` |
| 5 | `grammar/Expr.h.ct:2976` | `bares()->alias_target_text` |
| 6 | `grammar/Expr.h.ct:7300` | `adt()->find_struct` |
| 7 | `grammar/Stmt.h.ct:3614` | `bares()->resolve_type_text` |
| 8 | `grammar/MapBuild.h.ct:562` | `bares()->resolve_type_text` |
| 9 | `emit/ShellWriter.type.ct:821` | `adt()->adt_from_type` |

`type-level-exceptions.tsv` 的 10 条 facade 例外全部删除（0 pinned）。

**实测偏差（`ct_SymRows` 的可见性）**：Ct 的方法没有前向声明，发射器又
把 inherent impl 排在 trait impl 之后，私有 static 会在首次调用之后才
定义（C99 implicit declaration 红）。把 `ct_SymRows` 声明为
`pub struct` + 6 条 `pub static` 后，原型随声明段先发射；代价是生成头
`Symbols.h` 的外部函数从 14 变成 **19**（`--externals` 在 W12 基线 10
上本来就红；`Symbols` 类型本身的方法面仍是 10）。已在 §7 记录。

## 3. `Diag`：4 个 companion + `FILE *` callback

`Diag` 的 31 方法面不动，36 条自由函数按角色落 4 个 <=12 的 0 字段
静态宿主：

| 宿主 | 方法 |
| --- | --- |
| `ct_DiagBanner` 9 | `sem_error` `sem_note` `type_fail` `sig_warn` `arity_warn` `type_warn` `amb_warn` `recv_warn` `loop_warn` |
| `ct_DiagWarn` 11 | `slice_warn` `name_warn` `str_warn` `iface_warn` `deprecated_warn` `std_shadow_warn` `cycle_warn` `cycle_limit_warn` `type_class_warn` `leak_warn` `borrow_warn` |
| `ct_DiagCfg` 11 | `emit_all` `strict` `types_level` `types_class` `codes` `leaks_error` `leaks_failed` `class_assign` `class_return` `class_container` `reset_all` |
| `ct_DiagStats` 4 | `nsem` `nwarn`（公开）+ `intern` `dup`（私有） |

每个方法都转发到同一个 `g_diag` 会话，诊断文本/码、JSON、退出码与
`ct check` 语义不变（`check_diag_session`、`w4_diag_two` 绿）。
`diag_loc` 保留自由函数并标
`ct-free: callback -- FILE * location sink kept out of the Diag method face`
（计划里“1 条 `FILE *` hook 标 callback”的落点）。

## 4. source / SymbolsTypeText / DiagRegistry

- source 四单位（`Pos` / `Span` / `LineIndex` / `SourceFile`）是 `row`，
  helper 落 `ct_PosNs` / `ct_SpanNs` / `ct_LineIndexNs` /
  `ct_SourceFileNs`；`SourceFile` 的 `new`/`release`/`pos`/`offset`/`span`/
  `slice` 只在 `ct_SourceFileNs` 内互相调用，w2_source fixture 同步。
- `Intern`（row）落 `ct_InternNs`（`hash` 私有 + `intern`/`intern_len`/
  `join`/`reset`）；`Sh`（row）拆 `ct_TextNs` 8 + `ct_ScratchNs` 9，
  `product_open`/`comment_text`/`stable_path` 等 path helper 在后者。
- `SymbolsTypeText`（row）按职责拆 `ct_TypeTextNs` 12（拼写/规范/替换）与
  `ct_TypeInstNs` 11（实例行/键），跨宿主调用显式限定。
- `DiagRegistry`（row）落 `ct_DiagCodeNs`，`Diag` 删两条 facade 原型，
  `ParseSupport` 增加 `import diag::DiagRegistry`。

## 5. 变参 C 入口：实测修正（`pure` 不新增）

四个变参入口保留自由函数并标 `ffi`：

| 入口 | 调用点 | 理由 |
| --- | ---: | --- |
| `source::ct_internf` | 248 | 变参实例方法会在每个调用点发 D035-W1 “... arguments … unchecked” 警告，改变编译器自身诊断 |
| `source::ct_text_printf` | 10 | 同上 |
| `source::ct_text_fmt` | 3 | 同上 |
| `source::ct_scratch_fmt` | 258 | 同上；正文委托 `ct_ScratchNs::die/keep` 与 `ct_InternNs::intern_len` |

因此 tagged 从 110 变为 **115**（`callback` 66 → 67、`ffi` 13 → 17），
`legacy` 仍按 608 → 474 记账；不新增 `pure`/`factory`/`facade`。

## 6. 树工具与 fixture（B7 同 commit）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o76_units.py` | 新增：10 个 unit 的 0 未标自由函数、旧名消失、方法/宿主/静态性、companion ≤12、`diag_loc` callback、批末 474；`LANDED` 逐 unit 增长 |
| `test/ref1/run.sh` | REF-3C 段注册 `O7.6 diag/symbols/source unit shape` |
| `tools/gates/ct-free-baseline.tsv` | 10 行删除；头 `# baseline: e1e262d9c` |
| `tools/gates/type-level-exceptions.tsv` | 删除 10 条 `Symbols` facade；更新表头说明（0 pinned） |
| `tools/sym_layout_check.py` | facade 识别方法化形态（`s->scope()` / `Symbols::new()`）；`HOST_FIELD_RE` 排除方法调用；6 条 selftest 锚点更新 |
| `test/ref1/check_ref2_w11.py` | 同步方法化 facade 识别与 selftest 锚点 |
| `test/ref1/check_symbols_split.py` | `sym->scope()` 不再算跨单元字段读 |
| `tools/module_check.py` | `NEW_RE` 改认 `Symbols::new`；two-instance selftest 夹具同步 |
| `test/ast/two_instance/*.ct` | 6 个 REAL fixture 改 `Symbols::new()` + `a->adt()` 等 |
| `selfhost/types.tsv` / `*/module.toml` | +15 个 host 行 |
| `test/ast/cap_path_diag.c` / `test/ast/intern_pool.sh` | 生成 C 探针改新符号（`ct_diag_ct_DiagBanner_sig_warn` 等） |
| `tools/b2_layout_check.py` / `tools/lower_layout_check.py` | 方法化后的归属/拼写判据 + 负例锚点 |
| `tools/dogfood_metrics.py` / `tools/dogfood_baseline.json` | `intern` 计数纳入 `ct_InternNs::intern*`；`source.intern` 9 → 4 |
| `docs/history/p88_metrics.md` | 发射 C live pin 177718 → 179110（+1392） |
| `docs/reviews/2026-12-09-selfhost-type-oo-audit.md` | `Diag.h.ct` 行锚点 1225 → 1187 |

## 7. 验证记录

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (66 unit(s), 474 legacy free function(s), 115 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (171 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 470 row(s), all declared, no empty shell

$ python3 test/ref1/check_o76_units.py
check_o76_units: ok (10 landed unit(s); O7.6 shape)

$ sh test/ref1/run.sh REF-3C
test/ref1: 8 passed, 0 failed

$ python3 tools/sym_layout_check.py --check
sym_layout: 10 facade(s); complete: B1,B2,B3,B4,B5; pending: -

$ python3 tools/sym_layout_check.py --selftest
sym_layout selftest: OK (6 negatives red)

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 33/33

$ python3 tools/module_check.py --externals --leaves Symbols
module_check: Symbols  externals  19 (cap 10) baseline 10   # 见 §2 实测偏差；W12 基线本来就红
```

全量验收（最终树）：

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
$ sh test/ref1/run.sh
test/ref1: 150 passed, 27 failed
$ git archive e1e262d9c | tar -x -C /tmp/... && sh test/ref1/run.sh
test/ref1: 149 passed, 27 failed
$ bash tools/check.sh g1 / g6 / g8
g1: OK (12 active phase cards) / g6: OK (436 issues) / g8: OK (PN-2 version coherence)
```

27 条 FAIL 的标签集合与基线 `e1e262d9c` **逐条相同**；多出的 1 条 pass 是
本批新增的 `check_o76_units.py`。`--externals` 与 `check_ref2_w9/w10/w12`
在基线上就是红，本批未改变其标签集合。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `e1e262d9c` | 基线 | O7.6 开工前 HEAD |
| `e017fd0b1` | `test` 红 | Pos 形状 |
| `7bff5779f` | `feat` 绿 | Pos 2 → 0（608 → 606） |
| `ee8a6ae01` | `test` 红 | Span 形状 |
| `efa6e8fb7` | `feat` 绿 | Span 3 → 0（606 → 603） |
| `234731b0c` | `test` 红 | LineIndex 形状 |
| `5a52c188c` | `feat` 绿 | LineIndex 6 → 0（603 → 597） |
| `e6de6b586` | `test` 红 | SourceFile 形状 |
| `ab45d4b8c` | `feat` 绿 | SourceFile 6 → 0（597 → 591） |
| `9015474b9` | `test` 红 | Intern 形状 |
| `fe4bb8098` | `feat` 绿 | Intern 6 → 0（591 → 585），tagged +1 |
| `2503f1d7e` | `test` 红 | Sh 形状 |
| `503ac7c75` | `feat` 绿 | Sh 20 → 0（585 → 565），tagged +3 |
| `9e15fc337` | `test` 红 | DiagRegistry 形状 |
| `8d416d306` | `feat` 绿 | DiagRegistry 2 → 0（565 → 563） |
| `4c3aca4ab` | `test` 红 | Diag 形状 |
| `7ec49d925` | `feat` 绿 | Diag 36 → 0（563 → 527），tagged +1 |
| `466337b25` | `test` 红 | SymbolsTypeText 形状 |
| `749ceb11b` | `feat` 绿 | SymbolsTypeText 23 → 0（527 → 504） |
| `b28b6063a` | `test` 红 | Symbols 形状 |
| `（本提交）` | `feat` 绿 | Symbols 30 → 0（504 → 474），删 10 条 facade 例外；本落地记录与计划状态同提交 |

## 9. 未完成 / 仍然红

1. **O7.7–O7.11 未开工**：474 条仍在 baseline；剩余 `pure` 26 条按计划归
   O7.11（`AmalgamWriter` 16 / `Module` 3 / `EmitWriters` 7）。
2. **`ct_SymRows` 的 `pub static` 偏差**：见 §2/§7，`Symbols.h` 外部函数
   14 → 19；`Symbols` 类型方法面仍为 10。若 REV 要求把外部函数收回到
   10，需要另裁一个“方法前向声明/发射顺序”方案，不能在本批用私有 static
   直接落地。
3. **4 个变参 `ffi` 入口**：见 §5；保留自由 C 入口是为了不新增 519 条
   D035-W1 警告。
4. **9 处 accessor-result 链落局部绑定**：见 §2；`CT_LIR=0` AST 自举的
   接收者规则只覆盖 aux 8/10，外层 trait 调用 hop 不在 LANG-61 已落范围内。
   这是本批唯一偏离“1,058 处不改”的点，已逐处列在 §6。
5. **ref1 的 27 条失败是既有面**：与基线 `e1e262d9c` 的 FAIL 标签集合
   逐条相同（§7）。
6. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 随每个
   unit commit 重钉（B11）。
