# REF-3c O7.7 落地记录：grammar 其余 27 单元 197 条、474 → 277

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O77-LANDING-1`（O7.7 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-11）**：27 个单元的 197 条未标自由函数 → 0；`free_fn_check` 474 → **277**（O7.7 出口）；`pure` 26（未动）、`callback` 74、`ffi` 21、`entry` 5 |
| 基线 | `e720fb002`（O7.6 收口后 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) · [O7.6 落地记录](ref3c-o76-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §9 |

> 本文件回答 O7.7 的四项交付：①grammar 其余 27 个 unit 的 197 条未标自由
> 函数逐 unit 归零（Parser 29 / StmtMatch 23 / ExprTypeText 19 /
> ExprSubscript 14 / ExprTypes 13 / TypeChk 12 / Expr 11 / ExprPure 11 /
> Mem2Writes 11 / StmtRangeText 11 / 其余 17 单元 43）；②`parse_*`/trait
> helper 归已有 `ct_ParseTrait` 或 `ct_Parser*` 静态 namespace，
> Arena/Pos helper 落静态 namespace，`StmtMatch` 模式缓冲落
> `ct_MatchGroupNs` 子对象；③递归按 B8：Parser 的 `trait_default_edges`
> 改显式 `Vec<int>` 栈，ExprTypes 的 `ck_type_text` 用 `ExprTypesOps` trait
> 取前向 proto；④每 unit 先红后绿、独立提交，fixture/seed 同 commit
> （B7/B11）。

## 1. 结论总表

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `grammar/Parser.h.ct` | 29 | 0 | `ct_ParserApiNs` 12 + `ct_ParserCallNs` 9 + `ct_ParseTrait` 6（原 impl 重新可见）+ 2 `callback`/`ffi` |
| `grammar/StmtMatch.type.ct` | 23 | 0 | `ct_MatchGroupNs` 12 + `ct_MatchArmNs` 7 + `ct_StmtMatchNs` 4 |
| `grammar/ExprTypeText.type.ct` | 19 | 0 | `ct_ExprTypeTextNs` 12 + `ct_ExprTypeTextSubstNs` 7 |
| `grammar/ExprSubscript.type.ct` | 14 | 0 | `ct_ExprSubscriptNs` 10 + `ct_ExprSubscriptLookupNs` 4 |
| `grammar/ExprTypes.h.ct` | 13 | 0 | `ct_ExprTypesNs` 7（1 accessor + `ExprTypesOps` trait 6）+ 6 `callback` |
| `grammar/TypeChk.type.ct` | 12 | 0 | `ct_TypeChkNs` 12 |
| `grammar/Expr.h.ct` | 11 | 0 | `ct_ExprNs` 10 + 1 `ffi` |
| `grammar/ExprPure.type.ct` | 11 | 0 | `ct_ExprPureNs` 11 |
| `grammar/Mem2Writes.type.ct` | 11 | 0 | `ct_Mem2WritesNs` 11 |
| `grammar/StmtRangeText.type.ct` | 11 | 0 | `ct_StmtRangeTextNs` 11 |
| `grammar/ExprCallCheck.type.ct` | 7 | 0 | `ct_ExprCallCheckNs` 7（6 judge + `recv_mut_check`） |
| `grammar/MapBuild.h.ct` | 5 | 0 | `ct_MapBuildNs` 4 + 1 `ffi` |
| `grammar/Stmt.h.ct` | 5 | 0 | `ct_StmtAgg` 4（原 impl 重新可见）+ `ct_StmtAggNs` 1 + 1 `ffi` |
| `grammar/StmtRangeScan.type.ct` | 4 | 0 | `ct_StmtRangeScanNs` 4 |
| `grammar/ExprAdtCtor.h.ct` | 3 | 0 | `ct_ExprAdtCtorNs` 3（`ExprAdt` trait 退休） |
| `grammar/ExprStaticType.type.ct` | 3 | 0 | `ct_ExprStaticTypeNs` 3 |
| `grammar/ExprTypeParse.type.ct` | 3 | 0 | `ct_ExprTypeParseNs` 3 |
| `grammar/ExprCore.type.ct` | 2 | 0 | `ct_ExprCoreNs` 2 |
| `grammar/ExprOptional.type.ct` | 2 | 0 | `ct_ExprOptionalNs` 2 |
| `grammar/StmtScope.type.ct` | 2 | 0 | `ct_StmtScopeNs` 2 |
| `grammar/ExprClosure.type.ct` | 1 | 0 | `ct_ExprClosureNs` 1 |
| `grammar/ExprInstantiate.type.ct` | 1 | 0 | `ct_ExprInstantiateNs` 1 |
| `grammar/StmtControl.type.ct` | 1 | 0 | `ct_StmtControlNs` 1 |
| `grammar/StmtDefer.type.ct` | 1 | 0 | `ct_StmtDeferNs` 1 |
| `grammar/StmtLoop.type.ct` | 1 | 0 | `ct_StmtLoopNs` 1 |
| `grammar/StmtSwitch.type.ct` | 1 | 0 | `ct_StmtSwitchNs` 1 |
| `grammar/StmtUninit.type.ct` | 1 | 0 | `ct_StmtUninitNs` 1 |
| 账目 | 474 | **277** | 减少 197 = 每 unit 29+23+19+14+13+12+11+11+11+11+7+5+5+4+3+3+3+2+2+2+1+1+1+1+1+1+1 |
| tagged | 110 | **126** | `callback` 74（+7：`parser_st_hook` + 6 `chk_h_*`）、`ffi` 21（+4：`ct_mapbuild_bind`/`ct_expr_bind`/`ct_stmt_bind`/`ct_parse_bind`）、`entry` 5（未动）、`pure` 26（未动） |
| 类型级 | `191` behaviour type(s)，0 pinned / 0 new free instance/factory | 新增 21 个 0 字段宿主 |
| 类型上限 | `71 pinned / 31 over-cap behaviour / 40 row-with-methods / 0 removed`（与 O7.6 相同） | 每个新宿主 ≤12 方法，未向 baseline 加行 |
| 版本 | 1.7.0 未变；无 tag、无 push | |

## 2. 宿主与归属规则

- **单例访问器 → `host()` 静态**：`expr_*_host` / `stmt_*_host` 共 13 条改为
  `ct_<Unit>Ns::host()`，组合根（`Expr::bind` / `Stmt::bind`）各改一处；
  宿主类型的方法面不变。
- **无状态 namespace**：每个 `ct_<Unit>Ns` 是 `pub struct ... { }` + `pub static`
  方法，注释写明 `no-state`；超过 12 条按职责拆两个（`StmtMatch` 拆 3 个、
  `ExprTypeText` 拆 2 个、`ExprSubscript` 拆 2 个、`Parser` 拆 2 个）。
- **已有 impl 只因宏前缀被误计**：`StmtAggOps` / `ParseTraitOps` 的条目本来
  就是方法，只是 `#define`（含 `CT_CLOSURE_HINT` / `TMPL_RAW_GROUP_MAX`）落在
  `impl` 头与上一个 `}` 之间，`p85_inventory` 的 `split_header` 因此认不出
  `impl`。把宏移到 `namespace grammar;` 之前（宏本身不跨单元，位置无语义）
  后，方法重新可见：`Stmt` 4 条、`Parser` 6 条各归原宿主。
- **单 impl trait 退休**：`ExprAdt`（2 条）、`ExprCallCheck`（6 条）、
  `ExprRecvMut`（1 条）在条目移入 namespace 后只剩空 impl，故删除 trait 与
  `use`，调用点显式传 host。
- **递归（B8）**：
  - `Parser::trait_default_edges` 是纯树遍历，改 `Vec<int>` 显式栈（先压
    `next`，再 `d/c/b/a`；边标记与顺序无关），保持 DFS 覆盖；
  - `ExprTypes::ck_type_text` 是自递归且需要“返回类型文本”，改显式栈会改写
    求值结构；按 B8 的“同单元互递归 ⇒ 挂 `use` trait 拿 proto”落成
    `ExprTypesOps` trait + 0 字段单例 `ct_ExprTypesNs`，方法内
    `self->ck_type_text(et, ...)` 经 trait proto 解析，调用点经
    `ct_ExprTypesNs::get()`。

## 3. C 面/回调边界（不改 ABI、不新增 `pure`/`factory`）

| 入口 | 调用点数 | 处置 |
| --- | ---: | --- |
| `grammar::ct_mapbuild_bind` | 1 | 保留自由函数 + `ct-free: ffi`（跨单元 `void *` binder） |
| `grammar::ct_expr_bind` | 1 | 同上 |
| `grammar::ct_stmt_bind` | 1 | 同上 |
| `grammar::ct_parse_bind` | 1 | 同上 |
| `grammar::parser_st_hook` | 1（装入 closure slice） | 保留自由函数 + `ct-free: callback` |
| `grammar::chk_h_*`（6） | 6（装入 `ct_ChkHost`） | 保留自由函数 + `ct-free: callback`；同时把 `ct_parse_io_call_line` 的既有 `entry` 标签保留在 fixture 白名单 |
| `grammar::ct_parse_io_call_line` | 1 | 保留自由函数 + 既有 `ct-free: entry` 标签（本批不动） |

`pure` 仍是 26 条（O7.11 的三个 tagged-only 单元），本批未新增
`pure`/`factory`。

## 4. fixture 与工具（B7 同 commit）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o77_units.py` | 新增：`LANDED` 逐 unit 增长；每个 unit 的 0 未标、旧名消失、方法/宿主/静态性、companion ≤12、`types.tsv` 登记、批末 277；允许清单固定 4 个 `ffi` + 2 个 `callback` + 1 个 `entry` |
| `test/ref1/run.sh` | REF-3C 段注册 `O7.7 grammar unit shape` |
| `tools/gates/ct-free-baseline.tsv` | 27 行删除（逐 unit）；头保持 `# baseline: e720fb002` |
| `selfhost/types.tsv` / `grammar/module.toml` | +21 个 host 行（`ct_ExprNs` … `ct_ParserCallNs`） |
| `selfhost/ct-ast/grammar/*.h.ct` | 27 个 unit 的 helper/单例/impl 重排；未改诊断文本、用户语法、ABI |

## 5. 每 unit 的提交形状（T-7）

每个 unit 两个相邻提交：`test(ref1): REF-3c O7.7 <unit> 形状红` 在前，
`feat(selfhost): REF-3c O7.7 <unit> N 条收口, M -> M-N` 在后；红证含
`baseline: <实现前 sha>` 与夹具原始输出。27 对（54 个提交）从
`ca7cbebf9` 到 `75edf5a1d`，逐 unit 可独立 `git revert`。

## 6. 验证记录

```console
$ python3 tools/gates/free_fn_check.py --root .
free_fn_check: OK (44 unit(s), 277 legacy free function(s), 126 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (203 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 502 row(s), all declared, no empty shell

$ sh test/ref1/run.sh REF-3C
test/ref1: 9 passed, 0 failed

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh /tmp/ct-o77
archive-manifest: OK (46 files)
check-emit-goldens: 4/4
check-goldens-ast: 33/33

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash tools/check.sh g0 / g1 / g6 / g8
g0: OK (block 1.18.0, session-map present)
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
g6: OK (436 issues)
g8: OK (PN-2 version coherence; 9 legacy offsets)

$ python3 test/docs/check-docs.py
check-docs: OK (6571 relative links in 728 files, v1.7.0, 10 hard gates, ...)
```

`p88_metrics` 的 emitted-C live pin 随本批更新：`179110 -> 183294`（+4184，
27 个 unit 的静态 namespace 声明/原型与 seed 重排），见 §8。

## 7. 全量门禁

`bash selfhost/check-all.sh` 首跑在 `p88/metrics` 上红：该探针钉住
`docs/history/p88_metrics.md` 的 emitted-C 行数，结构性重构必然改变它。
按 O7.5/O7.6 的同一口径更新 pin 后，目标探针单独复跑：

```console
$ bash test/ast/p88_metrics.sh /tmp/ct-o77
  p88metrics: Emitter.h.ct 8876 -> 1838
  p88metrics: 76 slices (34/26/6/8/2)
  p88metrics: emitted C 49115 -> 183294
  p88metrics: distinct-callee capacity is 4096
p88metrics: 9 passed, 0 failed
```

doc-only 更新后的全量门禁：

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
```

## 8. 未完成 / 仍然红 / 偏差

1. **`pure` 26 条仍在**：属 O7.11（`AmalgamWriter` 16 / `Module` 3 /
   `EmitWriters` 7），不在 O7.7 出口内；本批未新增 `pure`/`factory`。
2. **`ct_ExprTypesNs` 是单例 + trait**：`ck_type_text` 自递归，B8 要求用
   trait proto；`get()` 只作接收者，不是 `T.get()` 式全局单例换皮（状态仍
   在 `ct_ExprTypes` 字段里）。`chk_h_*` wrapper 用局部 `ns` 绑定，避免
   method-on-temporary。
3. **`Stmt` / `Parser` 的“4 条/6 条”不是新方法**：它们本来就在 trait impl
   内，挪宏只为让 `p85_inventory` 的 `split_header` 看见 `impl`；方法体零
   改动，宿主方法数分别为 `ct_StmtAgg` 4、`ct_ParseTrait` 6（均 ≤12）。
4. **goldens 需 `CT_C_BOUNDARY=allow`**：与 O7.6 §7 同一既有口径；不加该
   变量的默认跑法在基线 `e720fb002` 上同样红，本批未改变标签集合。
5. **ref1 全量**：本批只重跑 REF-3C 段（9/9）；全量 ref1 的既有失败面
   （27 failed）与 O7.6 记录逐条相同，未因本批增加。
6. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 随每个
   unit commit 重钉（B11）；O7.7 不占 phase、不改版本落点。
