# REF-3c O7.5 落地记录：发射与边界 10 单元 150 条、758 → 608

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O75-LANDING-1`（O7.5 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：10 个单元的 150 条未标自由函数 → 0；`free_fn_check` 758 → **608**；`pure` 37 → **26**、`entry` 7 → **5**（`pure=0` 的剩余 26 条归 O7.11） |
| 基线 | `11542cb05`（O7.5 开工前 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) §4/§6.3 · [O7.4 落地记录](ref3c-o74-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §8 |

> 本文件回答 O7.5 的四项交付：①`ct_LirPrinter` 对象 + 五个子对象；
> ②`Emitter`/`EntryWriter`/`EmitBoundary` 按 D-067 B4 落到 8 个伴生宿主；
> ③小单元的 0 字段静态 namespace；④每 unit 先红后绿、独立提交，fixture
> 与 seed 同 commit（B7/B11）。

## 1. 结论总表

| unit | 旧 | 新 | 宿主（方法数） |
| --- | ---: | ---: | --- |
| `emit/LirPrint.type.ct` | 50 | 0 | `ct_LirPrinter` 2 静态入口 + `ct_LirPrinter` 持有的 5 个子对象：`ct_LirCond` 8 / `ct_LirExpr` 11 / `ct_LirExprLeaf` 9 / `ct_LirStmt` 9 / `ct_LirStmtArm` 11 |
| `emit/Emitter.h.ct` | 29 | 0 | `ct_EmitBind` 7 / `ct_EmitCfg` 12 / `ct_EmitRun` 10 |
| `build/EmitBoundary.type.ct` | 28 | 0 | `ct_EmitBoundaryCfg` 10 / `ct_EmitBoundaryPlan` 9 / `ct_EmitBoundaryRun` 9 |
| `emit/EmitterQuery.type.ct` | 11 | 0 | `ct_EmitQueryNs` 11 |
| `emit/EmitterText.type.ct` | 9 | 0 | `ct_EmitTextNs` 9 |
| `emit/EmitHeader.type.ct` | 7 | 0 | `ct_EmitHeaderNs` 7 |
| `emit/EmitterMapText.type.ct` | 6 | 0 | `ct_EmitMapTextNs` 6 |
| `emit/EntryWriter.h.ct` | 16 | 0 | `ct_EntryText` 6 / `ct_EntryMap` 9 + `ee_lir_body` 1 条 `callback` |
| `emit/Init.type.ct` | 4 | 0 | `ct_InitNs` 4 |
| `emit/EmitterCore.type.ct` | 3 | 0 | `ct_EmitName` 3 |
| 账目 | 758 | **608** | 减少 150 = 每 unit 13+…+50 逐项相加 |
| tagged | 122 | **110** | `ffi` 13 / `entry` 5 / `callback` 66 / `pure` 26 |
| 类型级 | `136` → **156** behaviour type(s)，0 pinned / 0 new free instance/factory | 新增 20 个 0 状态宿主 |
| 类型上限 | `71 pinned / 31 over-cap behaviour / 40 row-with-methods / 0 removed` **与 O7.4 相同** | 没有新增/增长超限类型，未向 baseline 加行 |
| 版本 | 1.7.0 未变；无 tag、无 push | |

**B1-6 的证据**：本批 20 个新宿主每个字段 ≤6、方法 ≤12，`type_cap_report`
的 pinned/over-cap/row-with-methods 三个数字与 O7.4 完全一致；`ct_LirPrinter`
没有用“一个大对象 48 方法”的写法，而是 5 个 `<=12` 的子对象 + 2 个静态入口。

## 2. `LirPrint`：`ct_LirPrinter` + 五个 `use` trait 子对象

打印器从 50 个自由函数改成对象，`ct_LirPrinter` 持 `struct LowerSession *w`：

- 入口：`ct_lir_try_body` → `ct_LirPrinter::try_body`、`ct_lir_emit` →
  `ct_LirPrinter::emit`，两条都是 `pub static`。这同时完成 §2.2 对 2 条多余
  `entry` 标签的复核：它们是打印内部入口，不是进程/命令入口，改为静态方法后
  `entry` 7 → 5。
- 48 条 helper 按职责分五个 0 字段静态子对象（每类一个 `use` trait）：

| 子对象 | trait | 方法 |
| --- | --- | --- |
| `ct_LirCond` | `LirCondOps` | `cond_group` `cond_row` `cond_rows` `or_bind` `conds` `ind` `bin_op` `assign_op` |
| `ct_LirExpr` | `LirExprOps` | `kid` `match_ternary` `expr` `expr_0..7` |
| `ct_LirExprLeaf` | `LirExprLeafOps` | `expr_8..13` `cast_operand_primary` `cast` `postfix_base` |
| `ct_LirStmt` | `LirStmtOps` | `block` `cleanups` `decl` `stmt` `stmts_only` `ret` `match_stmts` `try_stmts` `params` |
| `ct_LirStmtArm` | `LirStmtArmOps` | `stmt_0..10` |

- **递归（B8）**：`lw_pw_*` ⇄ `lw_pws_*` 的 37 条属于同一个强连通簇，全部
  落在上述 `use` trait 的 impl 里；trait proto 使同簇互递归不需要方法前向
  声明（O7.3 先例）。跨子对象调用走 `self->p-><field>.<method>(...)` 的
  vtable 分派，因此不存在“静态方法必须被调者在前”的排序问题。
- 方法体保留局部 `struct LowerSession *w = self->w;`，原 `w->cursor…` 文本
  不动；只有“第一个参数是 `w`”的调用做 `w, ` 消参。`cond` 组本来就没有
  session 首参，保持原样。
- `lw_pw_params` 的 `ct-free: pure` 标签随方法化删除：`pure` 37 → 26。

## 3. `Emitter` / `EntryWriter` / `EmitBoundary`（D-067 B4）

- `Emitter`：`Emitter` 仍 12 字段/44 方法，零增长。29 条 = `ct_EmitBind`
  7 + `ct_EmitCfg` 12 + `ct_EmitRun` 10。`shell_ctx_init` 的调用点在
  `impl EmitOps` 里（早于 `g_emit`），所以只有它那一个 `ct_EmitCfg` impl
  块前置到 `impl EmitOps for Emitter` 之前；Ct 允许同类型多个 impl 块，
  方法面仍是 12。
- `EntryWriter`：`EntryWriter` 14 字段/69 方法不动；16 条 = `ct_EntryText`
  6 + `ct_EntryMap` 9 + 1 条 `callback`。**实测修正**：`ee_lir_body` 的地址
  被 `ct_emit_set_body_hook(ee_lir_body)` 取作 C 函数指针，Ct 没有方法值
  形态，与 O7.1 的 47 条 ParseEntry hook 同口径保留自由函数并标
  `ct-free: callback -- installed as the emitter body-hook function pointer`；
  因此 `ct_EntryMap` 是 9 条而非裁定的 10 条，`ref3c_shells --check` 仍绿
  （free 名在树、签名可读），登记表不改。
- `EmitBoundary`：保持 `row` anchor（B3），28 条 = Cfg 10 / Plan 9 / Run 9，
  `abi_source` 补进 Plan。`build/Module.h.ct` 的 38 处调用改成
  `ct_EmitBoundary*::<name>(...)`；`check_emit_entry.py` 的 27 项名单改为
  三组（10/9/9），新增“无 `emit_boundary_*` 自由定义”与三宿主/Module
  调用面断言（B7 同 commit）。

## 4. 小单元：0 字段静态 namespace

| unit | 宿主 | 说明 |
| --- | --- | --- |
| `EmitterCore` | `ct_EmitName` | 该单元没有自己的 anchor 类型（`Emitter` 在 `EmitterCore.h.ct`，不得增长）；3 条 `ct_export_*` 落新 namespace，79 处调用点变 `ct_EmitName::<name>` |
| `Init` | `ct_InitNs` | `Init` 已 9 trait 方法 + 2 字段，4 条不再塞入 |
| `EmitterMapText` | `ct_EmitMapTextNs` | `map_repeatable` 纯自递归改显式栈（B8） |
| `EmitHeader` | `ct_EmitHeaderNs` | 7 条 ABI helper；companion 声明+impl 放在 `ABI_*` 宏之后、`impl Emitter` 之前（`Emitter` 方法要调用它们，且 `p85_inventory` 需要 delimiter 才能把 `impl Emitter` 认成宿主） |
| `EmitterText` | `ct_EmitTextNs` | 9 条既有 helper，名字去 `sb_`/`ee_`/`ct_` 前缀 |
| `EmitterQuery` | `ct_EmitQueryNs` | `default_missing_field_text` 自递归改显式栈；`next` 链在 a/b/c/d 之后访问的顺序用 LIFO 反序压栈保持 |

`row` anchor（`EmitterText`/`EmitterQuery`/`EmitHeader`/`EmitterMapText`/
`EmitBoundary`/`LirPrint`）一律不加方法，避免“新 row 带方法”红。

## 5. 树工具与 fixture（B7 同 commit）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o75_emit.py` | 新增：10 个 unit 的 0 自由函数、每个旧函数的方法/宿主/静态性、companion ≤12、`ee_lir_body` 的 `callback` 例外、批末 608 |
| `test/ref1/run.sh` | REF-3C 段注册 `O7.5 emit/build unit shape` |
| `test/ref1/check_emit_entry.py` | `BOUNDARY_POINTS` 27 → Cfg/Plan/Run 三组（10/9/9，补 `abi_source`）；Module 调 `ct_EmitBoundaryCfg::bind` / `ct_EmitBoundaryPlan::plan_program`；拒绝残留 `emit_boundary_*` |
| `test/ref1/check_w5_printer.py` | `lw_pw_*` 定义检查改为 `ct_LirPrinter` + 五个 trait impl + 无旧自由定义；LirPrint 方法 ≤250 行 |
| `test/ref1/check_ref3c_shells.py` | O7.5 全部落地后 `--emit` 不再打印骨架，改为断言不出现旧名 |
| `tools/gates/ct-free-baseline.tsv` | 10 行删除；头 `# baseline: 11542cb05` |
| `selfhost/types.tsv` / `*/module.toml` | +20 个 host 行（6 LirPrint + 3 Emitter + 3 EmitBoundary + 2 EntryWriter + 6 小单元） |

## 6. 验证记录

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (73 unit(s), 608 legacy free function(s), 110 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (156 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --check
type_cap_report: OK (71 pinned type(s), 31 over-cap behaviour type(s), 40 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 455 row(s), all declared, no empty shell

$ python3 tools/gates/ref3c_report.py --check
free=608 legacy; pure=26 callback=66 ffi=13 entry=5; type-cap 71 pinned; OK

$ python3 test/ref1/check_o75_emit.py
check_o75_emit: ok (10 landed unit(s); O7.5 shape)

$ sh test/ref1/run.sh REF-3C
test/ref1: 7 passed, 0 failed

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

全量验收（最终树，提交 `36b10c6aa` + 本文档提交）：

```console
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)          # gate 8: 1885 passed, 0 failed, 7 skipped
$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 33/33
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash test/ast/p88_metrics.sh <ct-ast>      -> 9 passed, 0 failed
$ bash test/ast/p88_docs.sh <ct-ast>         -> 26 passed, 0 failed
$ python3 tools/dogfood_metrics.py --check   -> dogfood_metrics: OK
$ python3 test/docs/check-docs.py            -> check-docs: OK
$ bash tools/check.sh g1                     -> g1: OK (12 active phase cards)
$ bash tools/check.sh g6                     -> g6: OK (436 issues)
$ bash tools/check.sh g8                     -> g8: OK (PN-2 version coherence; 9 legacy offsets)
$ sh test/ref1/run.sh                        -> 149 passed, 27 failed
$ git archive 11542cb05 | tar -x -C /tmp/... && sh test/ref1/run.sh
                                             -> 148 passed, 27 failed
```

27 条 FAIL 标签集合与基线 `11542cb05` 逐条相同（多出的 1 条 pass 是本批新增
的 `check_o75_emit.py`）；只有计数文本随新增 20 个宿主/方法数变化
（behaviour rows 136 → 156、function count 2528 → 2551），与 O7.4 记录的
口径一致。`test/ref3/check_emitwriters_objects.py` 的 3 条失败在基线上相同
（本批未引入）。

## 7. 未完成 / 仍然红

1. **O7.6–O7.11 未开工**：608 条仍在 baseline；剩余的 26 条 `pure` 按计划
   全部归 O7.11（`AmalgamWriter` 16 / `Module` 3 / `EmitWriters` 7），本批
   不再持有 `pure`。
2. **`entry` 已回到 5**：`main` / `ct_*` 命令入口；O7.5 的 2 条打印内部入口
   已转静态方法。
3. **`ee_lir_body` 是与裁定的唯一偏差**：`ct_EntryMap` 9 而非 10，理由是
   Ct 没有方法值形态；登记表与 `ref3c_shells --check` 不需要改，落地记录
   与提交信息写明。
4. **ref1 的 27 条失败是既有面**：与基线 `11542cb05` 的 FAIL 标签集合相同
   （交付报告列出的 diff）。
5. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 随每个
   unit commit 重钉（B11）。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `11542cb05` | 基线 | O7.5 开工前 HEAD |
| `057d2e06b` | `test` 红 | EmitterCore 形状 |
| `08d0232d1` | `feat` 绿 | EmitterCore 3 → 0（758 → 755） |
| `e36c53a48` | `test` 红 | Init 形状 |
| `4f5aefc27` | `feat` 绿 | Init 4 → 0（755 → 751） |
| `c6185b4a5` | `test` 红 | EmitterMapText 形状 |
| `5d52a6be6` | `feat` 绿 | EmitterMapText 6 → 0（751 → 745） |
| `932282fc9` | `test` 红 | EmitHeader 形状 |
| `2f45c005e` | `feat` 绿 | EmitHeader 7 → 0（745 → 738） |
| `2b78bf9b5` | `test` 红 | EmitterText 形状 |
| `098bf83e0` | `feat` 绿 | EmitterText 9 → 0（738 → 729） |
| `32c34acd2` | `test` 红 | EmitterQuery 形状 |
| `83e4d0c7c` | `feat` 绿 | EmitterQuery 11 → 0（729 → 718） |
| `f89cca2d8` | `test` 红 | EntryWriter 形状 |
| `8aef3a8ea` | `feat` 绿 | EntryWriter 16 → 0（718 → 712），`pure` −10 |
| `e9ca0d881` | `test` 红 | EmitBoundary 形状 |
| `46de72aaa` | `feat` 绿 | EmitBoundary 28 → 0（712 → 684） |
| `70ffad910` | `test` 红 | Emitter 形状 |
| `4c2dee63b` | `feat` 绿 | Emitter 29 → 0（684 → 655） |
| `9bc9e0b0c` | `test` 红 | LirPrint 形状 |
| `c3604b062` | `feat` 绿 | LirPrint 50 → 0（655 → 608），`pure` −1、`entry` −2；对象命名 `ct_LirPrinter`（unit-name-lint）；修正 emit/module.toml 的 exports/types 面 |
| `（本提交）` | `docs` | 本落地记录与排期/队列状态 |
