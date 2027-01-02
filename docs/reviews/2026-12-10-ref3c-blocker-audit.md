# REF-3c 开工前阻塞审计（2026-12-10）

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-AUDIT-1`（只读审计；不改源码、不改批次目标、不 bump、不打 tag） |
| 基线 | `v1.6.0` 线；审计时 HEAD `64873bb76`（`v1.6.0-6-g64873bb76`，比 `3f25f6e3d` 多 3 个纯文档提交） |
| 性质 | 只读：`selfhost/**` 与 `test/**` 一行未改；本审计只新增/修正文档 |
| 范围 | [REF-3c 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) O7.1–O7.10 是否会在开工后卡死 |
| 输入 | `REQ-FREE-FN-ZERO-1`（见 §0 第 6 条）· [需求池](../planning/requirements-pool.md)、[REF-3b 契约](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md)、[单写者队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md) |
| 工具 | `tools/gates/free_fn_check.py`、`tools/gates/type_level_check.py`、`test/ref1/check_type_caps.py`、`tools/module_check.py`、`tools/p85_inventory.py` |
| 数据 | `selfhost/types.tsv`、`tools/gates/ct-free-baseline.tsv`、`tools/gates/type-level-baseline.tsv`、`tools/gates/type-level-exceptions.tsv` |

> 行号基准：HEAD `64873bb76`。计划文件本身未被 git 跟踪；审计期间它从工作树消失，已按开工前读到的原文恢复，并在文末追加“§11 开工前阻塞清单”。

## 0. 结论

1. **批次数学是对的。** 95 个基线单元逐条与 `ct-free-baseline.tsv` 对齐，无重、无漏、无抄错；10 批合计 `1,425`，出口合计 `0`。
2. **但计划的“12 方法上限”测量口径是失真的。** `check_type_caps` 读到的 `ParseSupport 2`，真实是 **84** 个方法；`Expr 11` 真实 **71**；`Stmt 15` 真实 **34**。同一棵树还有 **21 条** `module_check --limits --fields 12 --methods 12` 违规。A9 既不是可靠的红，也不是可靠的安全网。
3. **`untagged = 0` 可达，`pure = 0` 不可达。** 33 条 `pure` 中有 23 条落在 `build/AmalgamWriter.h.ct`（16）、`build/Module.h.ct`（3）、`emit/EmitWriters.h.ct`（4）——这三个 tagged-only 单元不在 O7.1–O7.10 任何一批。按现批次编排做完，`free_fn_check` 会报 `0 legacy`，但 `pure=23` 仍留在输出里。
4. **四个批次必须先裁定，不能直接开工：O7.1、O7.4、O7.5、O7.6（外加 O7.7）。** 三个批次可开工：O7.2、O7.9；O7.3、O7.8、O7.10 带条件可开。
5. **`Stmt 15 > 12` 不是 O7.7 的“即将发生”，是既有红**：HEAD 上 `test/ref1/check_type_caps.py` 已经 `rc=1`，与任何批次无关；O7.7 只是继承它。
6. **需求本身不在池里。** 审计开始时工作树的 `docs/planning/requirements-pool.md` 有 `REQ-FREE-FN-ZERO-1`（:814–:826）；随后该节消失，`git show HEAD:docs/planning/requirements-pool.md` 与工作树都没有它（813 行，`grep -c` 为 0）。REF-3c 目前只有计划、没有需求锚点。

## 1. 类型上限：`check_type_caps.py` 实际 pin 了什么

### 1.1 pin 列表与上限

`test/ref1/check_type_caps.py:22` 定义 `CAP = 12`，`:25-34` 逐行 pin 八个类型，字段与方法上限都是 12：

| pin 类型 | 模块 | 字段上限 | 方法上限 | 实测字段 | 实测方法（gate） | 真实方法（inventory） |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `TokenStream` | lex | 12 | 12 | 5 | 0 | 53 |
| `Lexer` | lex | 12 | 12 | 5 | 5 | 17 |
| `Emitter` | emit | 12 | 12 | **12** | 11 | 44 |
| `Memory` | semantics | 12 | 12 | 7 | 12 | 43 |
| `Expr` | grammar | 12 | 12 | 5 | 11 | 71 |
| `Stmt` | grammar | 12 | 12 | 4 | **15** | 34 |
| `Parser` | grammar | 12 | 12 | 6 | 12 | 14 |
| `ParseSupport` | grammar | 12 | 12 | 3 | **2** | **84** |

复现：

```console
$ python3 test/ref1/check_type_caps.py
check_type_caps: FAIL: Stmt methods 15 > 12
$ python3 tools/module_check.py --limits --fields 12 --methods 12 | wc -l
# 21 行 violation（见 §1.4）
```

`ParseSupport`、`Expr`、`Parser`、`Emitter`、`Module`、`Lexer`、`Symbols`、`Memory` 的归属：

- **在 pin 列表**：`ParseSupport`、`Expr`、`Parser`、`Emitter`、`Lexer`、`Memory`（6 个）；
- **不在 pin 列表**：`Module`（`build/Module.h.ct`，6 字段 / 21 方法）、`Symbols`（`symbols/Symbols.type.ct`，11 字段 / 0 方法）。

`Module` 与 `Symbols` 不逃生：它们分别被 `test/ref1/check_emit_entry.py`（`Module <=50 methods`、`Module` 不得出现 `Emitter`/`emit::`）和 `test/ref1/check_symbols_methods.py:172`（`Symbols <=10 methods`）+ `test/ref1/run.sh:450-475`（`Symbols <=15 fields`、九张表各 `<=10 methods`）另行约束。

### 1.2 为什么 gate 只报 `Stmt`

`tools/module_check.py:335-343` 的 `method_count` = `max(impl_methods, proto)`；`impl_methods`（`module_check.py:285-299`）只认「`impl T {` 内、4 空格缩进、单行签名、开括号在下一行」这一种写法：

- `impl SupportOps for ParseSupport`（`grammar/ParseSupport.h.ct:1699`）的方法**一律不计**；
- `struct ParseSupport { ... } use SupportOps;`（`ParseSupport.h.ct:214-218`）把 `use` 写在收尾 `}` 同一行，`proto` 也没读到；
- 于是 83 个真实方法只剩 2 个进账。

`Stmt` 红是**格式巧合**，不是它比 `ParseSupport` 更超限：`Stmt` 的 15 个方法恰好落在被识别的缩进形态里。

**结论：** `check_type_caps` 的方法计数比真实方法面低 7–42 倍。拿它当“加方法会不会顶格”的判据，结论不可信；A9 的“`≤12 方法`”在本轮既判不出新红，也挡不住真涨。

### 1.3 各批触碰哪些 pin 类型

| 批次 | 触碰的 pin 类型 | gate 侧余量 | 真实方法面 |
| --- | --- | --- | --- |
| O7.1 | `ParseSupport` 49 条 | gate 2 → 余 10；按计划加 49 条即 **51 > 12 新红** | 84 → 133 |
| O7.2 | 无（`OwnershipPlanner`/`TypeInfer` 都是 `row`） | 不受 A9 约束 | 0 → 137 |
| O7.3 | 无（`LowerSession` 是 `row`） | 不受 A9 约束 | 0 → 236 |
| O7.4 | 无（`LModule`/`TModule` 是 `row`） | 不受 A9 约束 | 见 §2 |
| O7.5 | `Emitter` 29 条 | **字段 12 已顶格（0 余量）**；方法 11 → 余 1 | 44 → 73 |
| O7.6 | 无（`Symbols`/`Diag` 不在 pin 列表） | 受 ref1 的 `Symbols ≤10 methods` 约束 | `Symbols` 0/1 → 9 |
| O7.7 | `Expr`、`Stmt`、`Parser` | `Expr` 11 余 1；`Parser` 12 **余 0**；`Stmt` 15 **已红** | 71 / 34 / 14 |
| O7.8 | 无 | 不受 A9 约束 | — |
| O7.9 | 无 | 不受 A9 约束 | — |
| O7.10 | `Lexer` 1 条 | 5 余 7 | 17 |

“会因加方法直接顶格”的批次，按 gate 口径只有 **O7.7**（`Stmt` 先红、`Parser` 零余量）和 **O7.5**（`Emitter` 字段零余量）；按真实口径，**O7.1/O7.5/O7.7/O7.10 触碰的每个 pin 类型早已 14–84 个方法**，`12` 这个数在 HEAD 上对所有 8 个类型都不成立。

### 1.4 比 `Stmt` 更大的既有红

`test/ref1/run.sh:798-809` 的 `R6-types` 段不止跑 `check_type_caps`，还跑全树终局断言：

```console
$ python3 tools/module_check.py --limits --fields 12 --methods 12
module_check: FAIL: build/AmalgamWriter.h.ct:ct_AmalgamTrim fields 15 > 12
module_check: FAIL: build/AmalgamWriter.h.ct:ct_AmalgamTrim methods 16 > 12
module_check: FAIL: build/Module.h.ct:ct_ModulePaths methods 19 > 12
module_check: FAIL: build/Module.h.ct:Module methods 21 > 12
module_check: FAIL: emit/EmitWriters.h.ct:ct_EmitHoist methods 14 > 12
module_check: FAIL: emit/EmitWriters.h.ct:ct_EmitExprKind methods 26 > 12
module_check: FAIL: emit/EmitWriters.h.ct:ct_EmitStmtMisc methods 15 > 12
module_check: FAIL: emit/EntryWriter.h.ct:EntryWriter fields 14 > 12
module_check: FAIL: emit/EntryWriter.h.ct:EntryWriter methods 65 > 12
module_check: FAIL: grammar/Expr.h.ct:ct_ExprTemplate methods 16 > 12
module_check: FAIL: grammar/Expr.h.ct:ct_ExprConvert methods 14 > 12
module_check: FAIL: grammar/Expr.h.ct:ct_ExprScan methods 17 > 12
module_check: FAIL: grammar/Expr.h.ct:ct_ExprAtom methods 20 > 12
module_check: FAIL: grammar/Expr.h.ct:ct_ExprPostfix methods 15 > 12
module_check: FAIL: grammar/Parser.h.ct:ct_ParseImpl methods 16 > 12
module_check: FAIL: grammar/Parser.h.ct:ct_ParseBody methods 15 > 12
module_check: FAIL: grammar/Stmt.h.ct:ct_StmtOwn methods 15 > 12
module_check: FAIL: grammar/Stmt.h.ct:ct_StmtSpecial methods 13 > 12
module_check: FAIL: grammar/StmtCore.type.ct:Stmt methods 15 > 12
module_check: FAIL: tir/TBuilder.type.ct:ct_TbState fields 14 > 12
module_check: FAIL: tir/TBuilder.type.ct:ct_TypeBuilder methods 15 > 12
module_check: FAIL: tir/TBuilder.type.ct:TBuilder methods 14 > 12
```

其中 `EntryWriter`（65）、`ct_Emit*`（14/26/15）、`Expr` 子宿主（14–20）、`Parser` 子宿主（15/16）、`Stmt` 子宿主（13/15）、`TBuilder`/`ct_TbState`（14）正落在 **O7.5 / O7.4 / O7.7** 的“只做薄方法化”清单上。`test/ref1/run.sh` 不在 `selfhost/check-all.sh` 的 10 个硬门禁里，所以 `check-all` 现在是绿的；但任何一批若按 A9 原意跑 ref1，起点就是红的。

## 2. 类型分类升级（`row` → `session`/`host`）

### 2.1 只有 O7.4 写了升级，但措辞在别的批也在用

`selfhost/types.tsv` 是唯一清单（`type_level_check.py:84-109` 只读它）。当前相关行：

| 行 | 记录 | 现状 |
| ---: | --- | --- |
| `types.tsv:198` | `tir TModule row` | 计划 §4.2 要升 `session`/`host` |
| `types.tsv:237` | `lir LModule row` | 计划 §4.2 要升 `session` |
| `types.tsv:180` | `semantics ParseEntry row` | 计划 §4.2 O7.1 写“提升为 `ParseEntry` session 对象” |
| `types.tsv:366` | `semantics ParseBoundary row` | 计划 §3.1 写“归 `ParseBoundary` session 对象” |
| `types.tsv:359` | `build EmitBoundary row` | 计划 §3.1 写“由 `row` 提升为边界 session 对象” |
| `types.tsv:248` | `lir LowerSession row` | 计划 §4.2 O7.3 写“归同模块 `impl LowerSession`” |

**除 O7.4 外，其余批次一处没写 `types.tsv` 变更、没写“同批 0 自由实例/工厂”、没写 baseline 影响。** 这会造成两种都坏的结果：

- 若实际只改代码不改 kind：`type_level_check` 对这些单元仍然视而不见（`row` 被跳过，`type_level_check.py:309-311`），O7.1/O7.3/O7.5 的“session 对象”只是散文，A2 永远绿得没有意义；
- 若实际改 kind：`type_level_check` 立刻把它们计入 `facts`，同批必须 `free_instance = 0`、`free_factory = 0`、`methods > 0`，否则红（`type_level_check.py:380-399`）。

### 2.2 升级与 kinds 契约冲突

`types.tsv:5-7` 自己写了 kinds 的口径：`value`（≤5 字段、≤5 方法）、`session`（≤10 字段、≤12 方法）、`host`（其余有状态对象）。实测：

| 类型 | 字段 | 计划要求 | 冲突 |
| --- | ---: | --- | --- |
| `LModule` | **49** | O7.4 升 `session` | 49 > 10，`session` 契约直接不成立 |
| `TModule` | 6 | O7.4 升 `session`/`host`；42 条 `TModule *` 转实例方法 | 42 > 12（`session`），`host` 也过不了 `--methods 12` 终局断言 |
| `LowerSession` | 7 | O7.3 收 23+34+40+29 条首参方法 | 若不升级，`type_level_check` 不判；若升级，方法数 100+ |

### 2.3 升级会改 A2/REQ 的数字

`type_level_check` 输出“79 behaviour type(s)”来自 `types.tsv` 的非 `row` 行数。`LModule`+`TModule` 升级后是 **81**。但：

- 计划 A2（`ref3c:435`）要求逐字 `79 behaviour type(s)`；
- `REQ-FREE-FN-ZERO-1`（审计开始时在 `requirements-pool.md` 的 :814–:826 节）写“`type_level_check` 保持 `79 / 0 / 0`”。

两者都会在 O7.4 后变成陈旧字符串。baseline 本身不用加行（`type_level_check.py:421-427` 对“方法>0 且 0 债”的类型不写行），但**同批必须做到 0 实例/0 工厂**，否则 `--write-baseline` 会拒绝钉新债（`:430-440`）。

**修正文本（建议写入计划，不改批次目标）：**

> **kind 变更规则（前置）**：任何一批若要改 `types.tsv` 的 kind，必须在**同一 unit commit**内同时满足：
> 1. 该类型的同模块自由实例 = 0、自由工厂 = 0（`type_level_check --report` 该行 `instance=0 factory=0 methods>0`）；
> 2. 目标 kind 的字段/方法口径成立（`session` ≤10 字段 ≤12 方法；`host` 不受 kinds 表限制，但受 A9/终局断言约束）；
> 3. A2 的“行为类型数”改为按实测值记录（79 → 81），不再当作固定字符串；`0 pinned / 0 new` 不变；
> 4. `tools/gates/type-level-baseline.tsv` 保持无数据行（当前 `# baseline: 978197834` 下无行），不得新增行。

## 3. `method-on-temporary`：D-045 的十槽 facade

### 3.1 十条例外

`tools/gates/type-level-exceptions.tsv:11-23` 正好 10 行：9 个 `sym_*`（`sym_scope`/`sym_ctx`/`sym_types`/`sym_bares`/`sym_aliases`/`sym_imports`/`sym_adt`/`sym_fns`/`sym_cnames`，类别 `ffi`）+ `symbols_new`（类别 `ffi`）。理由逐行写着“调用方链式取表指针；方法化后 receiver 是临时值，AST 路径拒绝”。

与计划的对齐情况：

- 计划 §7 R1 承认这条风险，说“保留 D-045 facade 的 `ffi` 例外”；
- 但计划 §3.1 第 14 行又写“9 条归 `Symbols` 实例方法但先处理 method-on-temporary”——**同一份计划里一条说保留、一条说转方法**；
- 这 9 条**没有** `ct-free:` 标签（`free_fn_check` 的 65 条 tagged 里没有它们，逐 unit 列表只有 AmalgamWriter/Module/EmitWriters/EntryWriter/Parser 五个单元），所以它们算在 `Symbols` 的 30 条**未标**里。`untagged=0` 要求逐条给出归宿。

### 3.2 调用点实测

```console
$ grep -rhoE "sym_(scope|ctx|types|bares|aliases|imports|adt|fns|cnames)\([^;]*\)->" selfhost/ct-ast --include='*.ct' | wc -l
1058
```

链式调用（`receiver(...)->method(...)` 形态，方法化后必成“对临时值调用”）**1,058 处**；含“先落局部变量”的普通调用共 1,898 处（`sym_adt` 995、`sym_scope` 267、`sym_ctx` 207、`sym_fns` 160、`sym_aliases` 118、`sym_types` 51、`sym_cnames` 43、`sym_bares` 42、`sym_imports` 15）。计划 R1 写“约 1,500 处”，量级对，数字按实测应为 **1,058 处链式 / 1,898 处总计**。

### 3.3 `Symbols` 30 条的真实分解

`symbols/Symbols.type.ct`（172 个函数）里 30 条自由函数：

| 形态 | 条数 | 代表 | 转方法的后果 |
| --- | ---: | --- | --- |
| 返回表指针的 facade | 9 | `sym_scope`…`sym_cnames`（`:1676-1684`） | receiver 变临时值 → 1,058 处调用点必须落局部变量 |
| 表行 helper（首参是 `row` 表指针） | 14 | `fn_rows_at`/`fn_rows_push`…`struct_rows_*`（`:598-694`） | 只能做“表对象方法”（`sym_fns(s)->row_at()`，又是临时值）或违反 REF-3b §6“`row` 不对象化” |
| 工厂 | 1 | `symbols_new`（`:1633`） | 已在十条例外内（`ffi`） |
| 单元内 static helper | 6 | `type_index_hash`、`sym_rows_ensure`、`sym_free_char_rows`、`sym_free_pset`、`sym_free_fieldset`、`impl_tparam` | `type_index_hash` 无状态可进 namespace；其余五个带状态（表指针/行池），不满足“无状态 namespace” |

`grep` 显示 14 条表行 helper **只在本单元被调用**（每个函数 3 次出现：前向声明 + 定义 + 1 个调用点），因此最干净的归宿是**内联进唯一调用者**，不必引入表方法，也不违反 `row` 契约。计划没有写这条路径。

### 3.4 判断

**O7.6 需先裁定，不能直接开工。** 三件事必须由所有者/ARCH 一次说清：

1. 9 条 `sym_*` 是否按 D-045 保持自由函数；保持的话，`untagged=0` 逐条要何种类别（`ffi` 是唯一贴边的类别，但它们不是 C ABI，按计划 §2.3“ABI 不因可能被调用豁免”会被自己否掉）；
2. 14 条表行 helper 是否内联（建议），还是允许例外；
3. 若改为“调用点落局部变量”，1,058 处一次性改动的回退粒度与 seed 影响。

## 4. 递归方法

### 4.1 语言事实

- Ct 固有方法没有方法前向声明，不能自递归——写在 `grammar/StmtCore.type.ct:115-116` 的注释里（“an inherent method cannot recurse in Ct”），也在 [REF-3b](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md#L121-L123) 里复述；
- `lir/LowerStmt.type.ct:137-153` 就是活证据：17 个 `lw_stmt_*` 现在靠文件级前向声明互递归；
- 可用的两条出路：把方法挂到 `use` 的 trait 上（proto 自带声明），或改显式栈。

### 4.2 计划举例已过期

计划 R3 举的三例，HEAD 上两例已经解决：

- `map_fold_num` 已是 `trait StmtSwitch` 的方法（`grammar/StmtCore.type.ct:111-119` + `grammar/StmtSwitch.type.ct:174`），递归调用是 `self->map_fold_num(...)`（`:186/:193/:274/:277`），编译通过；
- `closure_walk` 已是 `Expr` 的方法（`grammar/ExprClosure.type.ct:207`），且内部已用 `Vec<int> todo` 显式栈；`grammar/ExprClosure.type.ct` 只剩 1 条自由函数（`expr_closure_host`）。

### 4.3 实测到的活跃递归单元（计划未列）

按“同单元自由函数互相调用成环 / 自调用”扫描（`p85_inventory` 的函数体）：

| 批次 | 单元 | 递归形态 |
| --- | --- | --- |
| O7.2 | `semantics/OwnershipPlanner.type.ct` | `sb_expr_is_zero`、`sb_expr_type_text`、`sb_ret_place_unsafe`、`sb_rhs_fresh`、`sb_rhs_place` 自递归；`adt_owns` ⇄ `adt_own_kind` |
| O7.2 | `semantics/TypeInfer.type.ct` | `tc_expr_type` ⇄ `tc_expr_addr` / `tc_expr_ctype` / `tc_expr_deref` / `tc_expr_index` / `tc_expr_member_or_arrow` |
| O7.3 | `lir/LowerTypes.type.ct` | `lw_adt_owns`、`lw_ret_is_fresh`、`lw_ret_unsafe_place`、`lw_spelling_glue`、`lw_struct_needs_init`、`lw_tir_rhs_place`、`lw_vptr_items`、`lw_vptr_stmts` 自递归 |
| O7.3 | `lir/LowerExpr.type.ct` | `lw_expr` ⇄ `lw_expr_body` ⇄ 20+ 个 `lw_eb_*`（`lw_eb_box`/`lw_eb_newobj`/`lw_eb_unary`/`lw_eb_match_arm`…）；`lw_expr_actual` ⇄ `lw_eb_call*`；`lw_hoist_scan` ⇄ `lw_hoist_scan_body` |
| O7.3 | `lir/LowerStmt.type.ct` | `lw_one_stmt` ⇄ 17 个 `lw_stmt_*`；`lw_one_stmt` → `lw_block_stmt` → `lw_block_finish` → `lw_fill_block` → `lw_one_stmt`；`lw_emit_hoists`/`lw_hoist_for` 同环 |
| O7.3 | `lir/CleanupPlanner.type.ct` | `lw_lir_mentions`、`lw_lir_returns` 自递归 |
| O7.4 | `tir/TModule.type.ct` | `tmod_type` 自递归 |
| O7.4 | `tir/TGraph.h.ct` | `tg_dfs` 自递归 |
| O7.5 | `emit/LirPrint.type.ct` | `lw_pw_*` 与 `lw_pws_*` 大面积互递归（`lw_pw_expr` ⇄ `lw_pw_kid` ⇄ `lw_pws_expr_*`，`lw_pw_stmt` ⇄ `lw_pws_stmt_*` …） |
| O7.5 | `emit/EmitterQuery.type.ct`、`emit/EmitterMapText.type.ct` | `default_missing_field_text`、`map_repeatable` 自递归 |
| O7.7 | `grammar/Parser.h.ct` | `trait_default_edges` 自递归 |

### 4.4 判断

**不阻塞批次，但计划必须扩写 R3。** 递归不是“O7.3 的 `lw_stmt_*` 一处”，而是横跨 O7.2/O7.3/O7.4/O7.5/O7.7 的 12 个单元、上百个函数。每条都有 `trait` 宿主或显式栈两条成熟出路（历史上已经用过），所以不构成硬阻塞；但按现计划“§3.1 只提 `lw_stmt_*`”，每批会在开工后各自发明规则，`LowerExpr`/`LirPrint` 的环尤其大。

**修正：** R3 换成“递归单元清单”（上表），并要求每批开工前选定统一规则：**同单元互递归 ⇒ 挂 `use` trait 拿 proto；纯自递归 ⇒ 显式栈**；两条都要求 goldens/seed 逐字不变。

## 5. 单写者 / seed / goldens

### 5.1 队列自相矛盾

`docs/planning/selfhost-writer-queue.md:1` 写“2026-12-10 已关闭”，但 `:7-22` 仍把 REF-3 O2–O6 排在 2027-01-04 ～ 02-24，而计划 §1.2 已声明“O6 S1/S2/S3 收口后 REF-3 标 O0–O6 已交付”。**REF-3c 在队列里没有一行**，计划 §4.4 却要求“开工前先在队列登记冻结窗口”。

- 事实：HEAD 上最近 3 个提交（`64873bb76`/`52d68dcff`/`88bf14286`）全是文档；REF-4 已收口（`ref4-pub-declaration-elision.md:5` “R4-0 → R4-5 完成”），v1-PH-5（REQ-STATIC-UNIFY-1，`v1.5.0`）与 v1-PH-6（`v1.6.0`）均已交付；
- 因此**不存在与 REF-4/v1-PH-5/v1-PH-6 的同文件在途冲突**，冲突是“队列没登记 + 队列行陈旧”。

### 5.2 每批必然改 seed

`selfhost/check-seed.sh:14-17` 的第 3/4 项是：seed 二进制重建 `selfhost/ct-ast/**`，结果必须与 `bootstrap/ct-ast` **字节一致**，再做一轮 fixpoint。任何一次 selfhost 方法化都会改内部 C 符号名与发射形态，所以**每个 unit commit 都必须带 `bash selfhost/gen-seed.sh` 的再生结果与 `bootstrap/MANIFEST.sha256` 重钉**，否则该 commit 的 A5 直接红。

计划 §4.3 同时写了两句互斥的话：“一个 unit 一个可独立回退的 commit”和“回退顺序：先回退 seed 重钉（若单独提交）”。若 seed 单独提交，unit commit 自身不是绿的（不可 bisect 验证）；若同 commit，则“unit commit”里必然包含整棵 `bootstrap/ct-ast` 的再生成。**建议**：seed 一律与 unit 同 commit，删除“若单独提交”的选项。

### 5.3 goldens 不受影响

`selfhost/check-goldens-ast.sh` 比较的是 `test/cases/*.ct` 的**用户程序**发射结果；`selfhost/check-ast.sh:263-292` 的 fixpoint 是“seed 编译自己 → 再编译 → 字节一致”，没有 committed 期望文件。方法化不改用户程序的发射语义，因此 goldens 逐字不变是可达的；真正需要重钉的只有 seed/MANIFEST。

### 5.4 `test/**` 不在范围，但 ref1 结构 fixture 钉住了这些单元

计划 §2.1 写“不在范围内：测试专用代码与 `test/**`”，可 O7.1/O7.5/O7.8/O7.10 的单元形状被下列 fixture 逐字钉住：

| fixture | 钉住的内容 | 受影响批次 |
| --- | --- | --- |
| `test/ref1/check_parse_entry.py:37-59` | `grammar/ParseUnit.h.ct` 必须拥有 `Lexer/Parser/ParseSupport/Symbols/Arena` 五个 session、公开 `parse_unit()`；`ParseBoundary` 不得再含 4 个已迁走函数 | O7.1 |
| `test/ref1/check_emit_entry.py:82-112` | `build/EmitBoundary.type.ct` 必须保留 27 个 `emit_boundary_*` 自由函数名 | O7.5 |
| `test/ref1/check_emit_entry.py:238-241` | `EntryWriter` 公开面不得出现 `struct Module`/`struct Emitter` | O7.5 |
| `test/ref1/check_emit_entry.py:268-278` | `build/LowerBoundary.type.ct` 必须保留 11 个 `lower_boundary_*` 自由函数名 | O7.10 |
| `test/ref1/check_check_entry.py:123-160` | `CheckEntry`/`CheckBoundary` 的公开记录与 `*()` 入口 | O7.8 |
| `test/ref1/check_symbols_methods.py:172-200` | `Symbols ≤10 methods`、九记录各一 trait、87 个基线方法各活一次 | O7.6 |

把 41/28/15/7 条自由函数改成方法，等于删掉这些 fixture 要求的名字。**计划必须明确“结构 fixture 允许随单元形状同步更新”，否则每一批都会在“不改 test/**”和“每批门禁绿”之间卡死。**

## 6. 计数机制

### 6.1 baseline 只缩不涨，但“缩了不重写”会留 pin

`tools/gates/free_fn_check.py:179-180` 对“未标数 < pin”只 `pass`，不强制改基线；`--write-baseline`（`:194-225`）才落盘，且拒绝涨（`:204-208`）。所以 A3（`git diff` 只删行）必须靠**每次显式 `--write-baseline`** 保证，不能靠“跑过一次 ratchet”。

### 6.2 33 条 `pure` 的真实分布与批次归属

```console
$ # 逐 unit 统计 ct-free 标签
pure 33 / ffi 13 / entry 5 / callback 14 = 65
```

| 单元 | pure | 是否在 O7.1–O7.10 | 出口要求 | 冲突 |
| --- | ---: | --- | --- | --- |
| `build/AmalgamWriter.h.ct` | 16 | **否**（tagged-only，计划 §1.4） | `pure=0` | 无批次可做；`ct_AmalgamTrim` 15 字段/16 方法已超限 |
| `build/Module.h.ct` | 3 | **否**（tagged-only） | `pure=0` | `Module` 21 方法（ref1 另限 ≤50） |
| `emit/EmitWriters.h.ct` | 4 | **否**（tagged-only） | `pure=0` | `ct_Emit*` 14–26 方法已超限 |
| `emit/EntryWriter.h.ct` | 10 | 是（O7.5） | `pure=0` | `EntryWriter` 14 字段/69 方法已超限 |

`ffi` 13 条全在 `AmalgamWriter`（`ct_amalgam_*`，真 C ABI）；`entry` 5 条：`Module` 3 + `EmitWriters` 的 `own_host` 1 + `Parser` 的 `ct_parse_io_call_line` 1；`callback` 14 条全在 `EmitWriters`（`oh_*`）。

### 6.3 两个出口不自洽

- `0 legacy`：可行。tagged 不计入 `legacy`（`free_fn_check.py:181`），最终输出会是 `free_fn_check: OK (N unit(s), 0 legacy free function(s), 32 tagged exception(s))`——`ffi/entry/callback` 的最终集合**会保留在输出里**，符合计划 §2.2；
- `pure = 0`：按现批次编排**不可达**（差 23 条，见上表）；
- `factory = 0`：当前已是 0，保持即可；
- 若强行把 23 条转方法：`EntryWriter 69 → 79`、`AmalgamWriter 17 → 32`、`Module 22 → 26`，都是在**已红类型**上继续加，`check_type_caps` 不会报（这三个不在 pin 列表），但 `module_check --limits 12/12` 会从 21 条涨到 24+ 条。

## 7. 批次数学

### 7.1 逐 unit 对齐

用脚本把计划 §3.2 的 94 行表格 + `main.ct` 与 `ct-free-baseline.tsv` 逐条比对：

```console
rows parsed 94
main row 3
dup []
baseline units missing from plan 3.2: []
plan units not in baseline: []
count mismatches: []
sum 3.2 = 1425   baseline sum = 1425
```

**无少算、无重复、无序错。**

### 7.2 批次合计

| 批次 | 未标合计 | 出口 legacy | 校验 |
| --- | ---: | ---: | --- |
| O7.1 | 178 | 1,247 | 1425−178 ✓ |
| O7.2 | 137 | 1,110 | ✓ |
| O7.3 | 236 | 874 | ✓ |
| O7.4 | 116 | 758 | ✓ |
| O7.5 | 150 | 608 | ✓ |
| O7.6 | 134 | 474 | ✓ |
| O7.7 | 197 | 277 | ✓ |
| O7.8 | 87 | 190 | ✓ |
| O7.9 | 103 | 87 | ✓ |
| O7.10 | 87 | 0 | ✓ |

O7.7 的“其余 17 单元 43”逐条核对为 `7+5+5+4+3+3+3+2+2+2+1+1+1+1+1+1+1 = 43`（grammar 29 = O7.1 两 + O7.7 十 + 十七）。

### 7.3 “按计划做完也到不了出口数”的情况

- 数字上：**0 处**，1,425 恰好减到 0；
- 判据上：**1 处**——`pure=0` 差 23 条（§6.2），任何批次组合都到不了，除非补批次或改判据。

## 8. 阻塞表

| ID | 批次 | 证据 | 严重度 | 需谁裁定 | 建议修正 |
| --- | --- | --- | --- | --- | --- |
| B1 | 全部（A9） | `check_type_caps.py:22-34` pin 8 类型 CAP=12；`module_check.py:285-343` 只认一种缩进形态 → `ParseSupport 2 vs 84`、`Expr 11 vs 71`、`Stmt 15 vs 34` | 高 | REQ + ARCH | A9 增补“以 `p85_inventory` 方法计数复核”；把 8 个 pin 类型的真实方法数列入计划，不再用 gate 数字当方法面 |
| B2 | O7.1 | `ParseSupport` 84 方法/3 字段（`ParseSupport.h.ct:261/1699`）；49 条未标；计划 §3.1 只说“不再膨胀” | 高 | ARCH | 开工前定 `ps_*` 落点（并入 `ct_PsSem`/`ParseEntry` 或拆 `ct_Ps*` 子对象），并规定本批不给 `ParseSupport` 加方法 |
| B3 | O7.4 | `types.tsv:7` session ≤10 字段 ≤12 方法；`LModule` 49 字段、`TModule` 42 个计划实例方法；`types.tsv:198/237` 现为 `row` | 高 | ARCH（D-050） | 二选一：先拆字段/方法再升级；或本轮不升 kind，只做静态入口 + namespace，并删掉 `row→session` 措辞 |
| B4 | O7.5 | `Emitter` 12 字段（0 余量）/44 方法；`EntryWriter` 14 字段/69 方法；`check_emit_entry.py:82-112` 钉 27 个 `emit_boundary_*` 名 | 高 | ARCH + EDITOR | `Emitter` 的 bind/config 落 `ct_EmitBind` 子对象；`EntryWriter` 10 条 pure 先定归属；`EmitBoundary` 方法化必须同步更新 fixture |
| B5 | O7.6 | `type-level-exceptions.tsv:11-23` 10 条；实测链式 1,058 处；14 条表行 helper 首参是 `row` 表指针 | 高 | 所有者（D-045） | 裁定 9 条 `sym_*` 归宿与类别；14 条表行 helper 内联到唯一调用者；不得引入表方法 |
| B6 | 出口 | 33 条 pure 中 23 条在 `AmalgamWriter`(16)/`Module`(3)/`EmitWriters`(4)，三单元不在任何批次 | 高 | REQ | 补批次覆盖或把 `pure=0` 改为“逐条理由的窄例外”；否则出口不可达 |
| B7 | O7.1/O7.5/O7.8/O7.10 | ref1 结构 fixture 钉住这四批的单元形状（§5.4 表）；计划 §2.1 却把 `test/**` 划出范围 | 中高 | EDITOR + ARCH | 把“不改 test/**”改为“不改测试的**语义期望**；结构 fixture 随单元形状同 commit 更新” |
| B8 | O7.2/O7.3/O7.4/O7.5/O7.7 | §4.3 的 12 个递归单元；计划 R3 只写 `lw_stmt_*`，且 `map_fold_num`/`closure_walk` 已解决 | 中 | ARCH | R3 换成递归单元清单 + 统一规则（同单元互递归挂 trait；自递归改显式栈） |
| B9 | 全部 | `selfhost-writer-queue.md:1` 已关闭，`:7-22` 仍排 REF-3 O2–O6（与“O6 已交付”矛盾），无 REF-3c 行 | 中 | REQ/ARCH | 重开队列，登记 O7.1–O7.10 冻结窗口，清理陈旧行 |
| B10 | O7.4 | A2/REQ 写死 `79 / 0 / 0`；升级后为 81 | 中 | REQ | A2 的“行为类型数”按实测记录，`0 pinned / 0 new` 不变；REQ 同步 |
| B11 | 全部 | `check-seed.sh:14-17` 要求 seed 字节一致；计划 §4.3 留“seed 若单独提交” | 中 | DEV/VERIFY | seed 重钉与 unit 必须同 commit；删除“若单独提交” |
| B12 | 全部 | `REQ-FREE-FN-ZERO-1` 在 HEAD 的 `requirements-pool.md` 里不存在（`grep -c` = 0，813 行）；审计期间它曾短暂出现在 :814–:826 | 中 | REQ | 把需求条目写回 `requirements-pool.md`（含 `status`/`owner`/`block`），否则计划没有需求锚点 |

## 9. 每批 go / no-go

| 批次 | 判定 | 理由 | 解除条件 |
| --- | --- | --- | --- |
| O7.1 | **NO-GO** | B2（`ParseSupport` 84 方法无落点）+ B7（`check_parse_entry` 钉死 `ParseUnit` 形状） | 裁定 `ps_*` 归属与 fixture 归属 |
| O7.2 | **GO** | 两个单元都是 `row`，不受 A9/类型级约束；递归（B8）有成熟解法 | 开工前把 `sb_*`/`tc_expr_*` 递归清单补进 unit 卡 |
| O7.3 | **GO（带条件）** | `LowerSession` 是 `row`，A9 不挡；但递归面最大（B8），且 `Lower/ LowerEntry` 被 `check_emit_entry` 的 `LOWER_ENTRY_POINTS` 间接约束 | 先定统一递归规则；确认 `LowerEntry` 公开入口名可保留 |
| O7.4 | **NO-GO** | B3（49 字段 / 42 方法 vs kinds 契约）+ B10（79→81） | 所有者先定“拆后再升”或“本轮不升” |
| O7.5 | **NO-GO** | B4（`Emitter` 字段顶格、`EntryWriter` 69 方法、`emit_boundary_*` 被 fixture 钉住）+ B7 | 先裁定子对象与 fixture 同步 |
| O7.6 | **NO-GO** | B5（D-045 十槽 + 1,058 处链式 + 14 条表行 helper 无归宿） | 所有者对 9 条 `sym_*` 出裁定 |
| O7.7 | **NO-GO** | B1/B5 的既有红（`Stmt 15>12`、全树 21 条 12/12）+ B7（`Stmt`/`Expr`/`Parser` 家族 fixture） | REQ 先裁定“既有红是否作背景”，并定 `Stmt` 是否在本轮拆分 |
| O7.8 | **GO（带条件）** | 9 个单元多为 `row`；但 `check_check_entry` 钉住 `CheckEntry`/`CheckBoundary` 公开入口 | 同 commit 更新该 fixture |
| O7.9 | **GO** | `pkg` 7 单元全 `row`；`ct_pkg_*` C ABI 保留 `ffi` 不改命令输出 | — |
| O7.10 | **GO（带条件）** | `main` 标 `entry` 简单；但 `LowerBoundary` 被 `check_emit_entry.py:268-278` 钉住，`Lexer` 在 pin 列表 | 同 commit 更新 fixture；`Lexer` 只做那 1 条 |

## 10. 结论

- **计划可开工，但不是十批全开。** 账目与批次串行本身站得住；卡死点全在“类型上限口径、kind 升级、D-045、33 条 pure、ref1 fixture、递归清单”六处。
- **首批应先做 O7.9 / O7.2**（无 pin 冲突、无 kind 变更、递归可解），同时并行裁定 B2/B3/B4/B5/B6。
- **O7.1/O7.4/O7.5/O7.6/O7.7 必须先裁定**；其中 O7.4/O7.6 是“裁定不改就要返工”的结构性问题，不是批次内能自行决定的。
- **A9 不能按现状使用**：它在 HEAD 上红（既有），且对 8 个 pin 类型的方法计数失真；要么按 B1 修正口径，要么把它降级为“记录不判分”。
- **seed、单写者队列、需求锚点**是流程阻塞而非设计阻塞，按 B9/B11/B12 修正即可。

> **2026-12-10 后续修订**：本审计结论已被 [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) 采纳为 §2.0（开工判定）与 §2.4（O7.0 前置）；批次结构变为 O7.0 → O7.1–O7.10 → O7.11，实际首批顺序是 O7.0 → O7.2/O7.9。本节 go/no-go 不被改写，只作为证据保留。

### 复现命令

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 65 tagged exception(s))
$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
$ python3 test/ref1/check_type_caps.py
check_type_caps: FAIL: Stmt methods 15 > 12
$ python3 tools/module_check.py --limits --fields 12 --methods 12   # 21 条 violation
$ python3 test/docs/check-docs.py
check-docs: OK
```
