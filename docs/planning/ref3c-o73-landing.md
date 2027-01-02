# REF-3c O7.3 落地记录：LIR 8 单元 236 条、1,110 → 874

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O73-LANDING-1`（O7.3 落地记录；无 phase 号、不 bump、不打 tag、不 push） |
| 状态 | **已交付（2026-12-10）**：8 个 LIR 单元的 236 条未标自由函数 → 0；`free_fn_check` 1,110 → **874**；`pure` 38 → 37（本批只拥有 `LowerExpr` 的 1 条） |
| 基线 | `93e9e0aa0`（O7.3 开工前 HEAD；v1.7.0） |
| 依据 | [REF-3c 计划](ref3c-free-function-closeout.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [O7.0 裁定](../design/ref3c-o70-rulings.md) §6.3（B8）· [O7.2 落地记录](ref3c-o72-landing.md) |
| 性质 | selfhost 结构重构；不改用户语法、C ABI、诊断文本/诊断码、goldens 期望、版本 |
| 复现 | §6 |

> 本文件回答 O7.3 的四项交付：①所有 `LowerSession *` 首参函数归同模块
> `impl LowerSession`（卫星 impl 允许）；②类型拼写/范围/编排 helper 进
> 静态 namespace（`ct_` companion）；③递归按 B8 用 `use` trait 承载前向
> 声明，DFS 顺序与输出逐字不变；④每个 unit 先红后绿、独立提交，fixture
> 与 seed 同 commit。

## 1. 结论总表

| 项 | 结论 |
| --- | --- |
| `lir/LowerSession.type.ct` | 30 → 0；23 条 session-first 归 `impl LowerSession` 实例方法，6 条表构造归同一类型的 `pub static`；`lw_session_new` 移到 `ct_LwSessionFactory`（`Lower.h.ct`） |
| `lir/LowerTypes.type.ct` | 50 → 0；34 条 session-first 归 `LowerSession`（8 条自递归进 `impl LwTypesRec`），16 条拼写/范围 helper 分进 `ct_LwTypesNs1`（12）/`ct_LwTypesNs2`（4） |
| `lir/LowerExpr.type.ct` | 45 未标 + 1 `pure` → 0；41 条 session-first 归 `LowerSession`（26 条表达式/hoist 递归进 `impl LwExprRec`），`lw_export_c_name` + 4 条 `lw_conds_*` 进 `ct_LwExprNs`；`pure` tag 随方法化删除 |
| `lir/LowerStmt.type.ct` | 29 → 0；29 条全部归 `LowerSession`，其中 19 条语句走查递归进 `impl LwStmtRec` |
| `lir/Lower.h.ct` | 24 → 0；5 条 session-first 归 `LowerSession`，16 条编排/入口 statics 分进 `ct_LwHostNs1`（12）/`ct_LwHostNs2`（4），3 条 `LowerHooks` 目标保留自由函数并标 `callback` |
| `lir/LirExpect.type.ct` | 22 → 0；分进 `ct_LverNs1`（12）/`ct_LverNs2`（10），`ct_lir_verify` / `lw_*` 的判定逻辑与诊断逐字不动 |
| `lir/CleanupPlanner.type.ct` | 21 → 0；21 条 session-first 归 `LowerSession`，`lw_lir_mentions` / `lw_lir_returns` 及其 5 个调用者进 `impl LwCleanupRec` |
| `lir/LowerEntry.type.ct` | 15 → 0；分进 `ct_LwEntryNs1`（12）/`ct_LwEntryNs2`（3），文件头的 15 条 `pub` 前置声明删除 |
| 递归（B8） | 4 个 trait impl，全部在 `LowerSession` 上：`LwTypesRec`（8）/`LwExprRec`（26）/`LwStmtRec`（19）/`LwCleanupRec`（2）；不新增显式栈，DFS 顺序与输出逐字不变 |
| `LowerSession` 方法面 | **159**（153 条实例方法 + 6 条表构造静态） |
| 新增类型 | 10 个 0 字段 companion：`ct_LwSessionFactory`、`ct_LwTypesNs1/2`、`ct_LwExprNs`、`ct_LwHostNs1/2`、`ct_LverNs1/2`、`ct_LwEntryNs1/2`；每个 ≤12 方法 |
| 账目 | `free_fn_check`: `87 unit(s), 874 legacy free function(s), 122 tagged exception(s)`；减少 236 = 236 |
| tagged | 122：`ffi` 13 / `entry` 7 / `callback` 65 / `pure` 37（本批不增 `pure`；37 属 O7.5/O7.11） |
| 类型级 | `type_level_check`: `123 behaviour type(s), 0 pinned, 0 new free instance/factory`（113 → 123，新增 10 个 companion） |
| 类型上限 | `type_cap_report`: `67 pinned, 31 over-cap behaviour, 36 row-with-methods, 0 removed`；`LowerSession` 以 `row 7 159` 进入 only-down 基线，其余 LIR 单元 marker 仍为 0 方法 |
| 版本 | 1.7.0 未变；无 tag、无 push |

## 2. `LowerSession`：153 条实例方法 + 6 条静态构造

`LowerSession` 是 `row`（D-067 B3），O7.3 按计划把全部 session-first helper
收进它的同模块卫星 impl：

- `impl LowerSession` 的实例方法：`lw_type` / `lw_abort` / `lw_struct_row` /
  `lw_own_at` / `lw_add_cleanups_to_block` / `lw_expr`（trait 内）/
  `lw_one_stmt`（trait 内）等；方法体内 `w->` 改 `self->`，调用面从
  `lw_x(w, …)` 改 `w->lw_x(…)`。
- `pub static` 表构造：`href_table_new` / `slot_table_new` /
  `into_table_new` / `own_table_new` / `param_table_new` /
  `closure_table_new` 留在 `LowerSession`（不新开类型）。
- 工厂 `lw_session_new` 移到 `Lower.h.ct` 的 `ct_LwSessionFactory`：见 §3。

`LowerSession` 的 7 个字段不变；`type_cap_report --type LowerSession` 报
`fields=7 methods=159 baseline=159 delta=+0`。

## 3. 递归与 vptr 原型（B8）

Ct 的固有方法没有方法前向声明；B8 的统一规则是「同单元互递归挂 `use`
trait，纯自递归改显式栈」。本批 4 个递归簇全部用 `use` trait：

| trait | 方法数 | 成员 |
| --- | ---: | --- |
| `LwTypesRec` | 8 | `lw_vptr_items`、`lw_vptr_stmts`、`lw_struct_needs_init`、`lw_adt_owns`、`lw_spelling_glue`、`lw_ret_is_fresh`、`lw_tir_rhs_place`、`lw_ret_unsafe_place` |
| `LwExprRec` | 26 | `lw_expr` ⇄ `lw_expr_body` ⇄ 23 个 `lw_eb_*` / `lw_expr_actual` / `lw_expr_kid`，加 `lw_hoist_scan` ⇄ `lw_hoist_scan_body` |
| `LwStmtRec` | 19 | `lw_one_stmt` ⇄ 17 个 `lw_stmt_*`，加 `lw_block_stmt` / `lw_block_finish` / `lw_fill_block` / `lw_emit_hoists` / `lw_hoist_for` |
| `LwCleanupRec` | 2 | `lw_lir_mentions`、`lw_lir_returns`（各自自递归） |

trait 声明在 `LowerSession.h.ct`（基单元），`pub struct LowerSession { … }
use LwTypesRec, LwExprRec, LwStmtRec, LwCleanupRec;`；每个簇在所属单元
各有一个 `impl Trait for LowerSession` 块。trait 方法在同一个 impl 块内
顺序无关，因此互递归不需要显式栈，DFS 顺序与输出逐字不变（33/33 goldens
与 seed 两轮逐字节）。

**heap session 的 vptr。** `use` 给 `LowerSession` 添了 4 个
compiler-emitted vptr 字段；静态对象由编译器在静态初始化器里填表，`calloc`
出来的对象不会。`Lower.h.ct` 因此声明一个零值原型
`static struct LowerSession g_lw_proto;`，`ct_LwSessionFactory::lw_session_new`
在 `calloc` 后执行 `*w = g_lw_proto;`，把四个 vptr 一并复制。原型必须放在
host：只有 host 同时 import 四个实现单元，低层单元 import 它们会闭合
import cycle。两份 session 仍各自拥有行表（B4 的双 session 性质不变）。

## 4. 静态 namespace 与 callbacks

| 单元 | namespace | 方法 |
| --- | --- | --- |
| `LowerTypes` | `ct_LwTypesNs1` / `ct_LwTypesNs2` | 拼写/文本/范围/谓词 helper（≤12/组） |
| `LowerExpr` | `ct_LwExprNs` | `lw_export_c_name` + `lw_conds_init/append/take/free` |
| `Lower` | `ct_LwHostNs1` / `ct_LwHostNs2` | 模式开关、`lw_tables_have_*`、`lw_lower_*`、`ct_lir_*`、`lw_session_take` |
| `LirExpect` | `ct_LverNs1` / `ct_LverNs2` | `lfail`、v5/v7/v8/v9/v10 与辅助 |
| `LowerEntry` | `ct_LwEntryNs1` / `ct_LwEntryNs2` | 15 条入口转发 |

`LowerHooks` 的三个目标 `lw_cb_expr` / `lw_cb_block_stmt` /
`lw_cb_match_arm` 仍是被 `w->hooks.cb_* = …` 赋值的 C 函数指针，Ct 没有
方法值形态，按 §2.3 保留自由函数并标
`ct-free: callback -- installed as a LowerHooks function pointer`。

## 5. 树工具与 fixture（B7 同 commit）

| 路径 | 改动 |
| --- | --- |
| `test/ref1/check_o73_lir.py` | 新增：8 个 unit 的 0 未标、方法归属、trait 簇、`ct_` companion ≤12、`pure` 清零与最终 874 断言；`LANDED` 每 unit 前进一步（红先于实现） |
| `test/ref1/run.sh` | REF-3C 段注册 `O7.3 LIR unit shape` |
| `tools/lower_layout_check.py` | `find_function` / `is_method` 认方法、trait 方法与静态方法；`lw_session_new` 允许在 host 工厂；seam 接受 `self->hooks`；selftest 改为复制真实单元（合成自由函数 fixture 已不代表本树） |
| `tools/gates/ct-free-baseline.tsv` | 8 行删除；头 `# baseline: 93e9e0aa0` |
| `tools/gates/type-cap-baseline.tsv` | `lir LowerSession row 7 159`（row + 方法面是 O7.3 的设计，按 D-067 B1-2 登记；其余 marker 仍 0 方法） |
| `selfhost/types.tsv` / `lir/module.toml` | +10 个 `host` companion |
| `docs/history/p88_metrics.md` | live pin `emitted_after` 171415 → 173121 |
| `tools/dogfood_baseline.json` | `lir` 域 L2 pin 刷新（`vec` 26→22、`vec_op` 70→69、`errdefer` 6→4）：O7.3 删掉 15 条带 `Vec<int>` 的前置声明与部分过场注释；body 内的 L2 构造一个未减，C-style/其他域不动 |

## 6. 验证记录

```console
$ python3 tools/gates/free_fn_check.py --root .
free_fn_check: OK (87 unit(s), 874 legacy free function(s), 122 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (123 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)

$ python3 tools/type_cap_report.py --root . --check
type_cap_report: OK (67 pinned type(s), 31 over-cap behaviour type(s), 36 row-with-methods type(s), 0 removed)

$ python3 tools/module_check.py --types
module_check: types.tsv: 422 row(s), all declared, no empty shell

$ python3 test/ref1/check_o73_lir.py
check_o73_lir: ok (8 landed unit(s); O7.3 shape)

$ sh test/ref1/run.sh REF-3C
test/ref1: 5 passed, 0 failed

$ CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 33/33

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash tools/check.sh g1 / g6 / g8
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
g6: OK (436 issues; verified=416 rejected=15 deferred=2 superseded=3)
g8: OK (PN-2 version coherence; 9 legacy offsets)

$ python3 test/docs/check-docs.py
check-docs: OK

$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)

$ sh test/ref1/run.sh                 # HEAD（含 O7.3）
test/ref1: 147 passed, 27 failed
$ git archive 93e9e0aa0 | tar -x -C /tmp/o73-base && cd /tmp/o73-base && sh test/ref1/run.sh
test/ref1: 146 passed, 27 failed
$ diff <base FAIL 列表> <HEAD FAIL 列表>
（27 条失败标签逐条相同；仅 “113/123 behaviour rows”、“2483/2527 functions”
 三处计数文本随本批变化）

$ bash test/ast/p88_metrics.sh <ct-ast>
p88metrics: 9 passed, 0 failed          # emitted C 171415 -> 173121
$ bash test/ast/p88_docs.sh <ct-ast>
p88docs: 26 passed, 0 failed
$ python3 tools/dogfood_metrics.py --check --root .
dogfood_metrics: OK (16 domains, C-style down-only / L2 up-only)
```

`tools/gates/free_fn_check.py` 的 `--ratchet` 头改为 `93e9e0aa0`，本批 8 个
unit 的变动都在 ratchet 范围内。

## 7. 未完成 / 仍然红

1. **O7.4–O7.11 未开工**：874 条仍在 baseline；剩余 `pure` 37 条按计划由
   O7.5 / O7.11 收口，本批不新增也不代收。
2. **`entry` 仍 7 条**：计划出口是 5；多出的 2 条在 `LirPrint`，按 §2.1
   归 O7.5 复核后转方法 / callback / ffi。本批不动 `LirPrint` 的自由函数。
3. **`LowerSession` 的 `row + methods` 是新登记的类型级债**：D-067 B1-2 的
   only-down 基线已登记（159），存量收敛归 [REQ-CAP-CONV-1](req-cap-conv-1-card.md)。
4. **未 bump / 无 tag / 无 push**：版本仍是 1.7.0；`bootstrap/**` 随 unit
   commit 重钉（B11）。

## 8. 提交清单

| sha | 类型 | 内容 |
| --- | --- | --- |
| `93e9e0aa0` | 基线 | O7.3 开工前 HEAD |
| `94d3c82f9` | `test` 红 | LowerSession 形状 |
| `8a93dc443` | `feat` 绿 | LowerSession 30 → 0 + fixture + seed + pin |
| `419c592b9` | `test` 红 | LowerTypes 形状 |
| `a420e996e` | `feat` 绿 | LowerTypes 50 → 0 + trait + companions |
| `d60bf0b5f` | `test` 红 | CleanupPlanner 形状 |
| `832a0a6cc` | `feat` 绿 | CleanupPlanner 21 → 0 |
| `c19579dfd` | `test` 红 | LowerExpr 形状 |
| `c1a9544b8` | `feat` 绿 | LowerExpr 45 + pure 1 → 0 |
| `e3a364f55` | `test` 红 | LowerStmt 形状 |
| `ee60586b3` | `feat` 绿 | LowerStmt 29 → 0 |
| `eac06726b` | `test` 红 | LowerEntry 形状 |
| `03384ecc5` | `feat` 绿 | LowerEntry 15 → 0 |
| `b5857ba8d` | `test` 红 | LirExpect 形状 |
| `e101f83a8` | `feat` 绿 | LirExpect 22 → 0 |
| `17e561414` | `test` 红 | Lower 形状 |
| `5d12b959e` | `feat` 绿 | Lower 24 → 0，1,110 → 874，工具与 fixture |
| `7ad2fc18b` | `chore` | `lir` dogfood L2 pin 刷新（前置声明/过场注释删除） |
| `（本提交）` | `docs` | 本落地记录与排期 |
