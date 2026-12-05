# REF-1 W3（P2）交付报告：巨型类型拆分（第三轮，R3-2 收口）

> 中文 · 性质：**W3 部分交付证据**（DEV 起草；红证由 VERIFY 认定、范围由 EDITOR 签、
> 独立复核由 REVIEW 做）。第三轮基线 `a56dd6ba2`；本波**不 bump、不 tag、不 push**，
> 版本保持 `1.3.1`；REF-1 归 `v1-PH-3`（phase 3）维护工作流。
> 卡：[REF-1 工作流](ref1-workstream.md)；路线：[§3 W3](selfhost-refactor-roadmap.md)；
> 方案：[P2](selfhost-refactor-plan.md)；脚本规格：[J-1](ref1-j1-spec.md)；
> 边界：[D-038](../decisions/D-038.md)（生成 C 逐字节只作 P0/P1 安全网，诊断逐字是硬判据）。

## 0 结论

W3 按片推进，第三轮把 **R3-2 做完**，R3-4 第二片未开工：

- **R3-1 完成**（第二轮）：`Expr` 70 字段 / 103 方法 → **16 字段 / 18 方法**；
  9 个 `ct_Expr*` 表达式族宿主，字段最多 15、方法最多 22。
- **R3-3 完成**（第二轮）：`Stmt` 48 行 / 59 声明符 / 74 方法 → **15 字段 / 25 方法**；
  6 个 `ct_Stmt*` 语句族宿主，字段最多 14、方法最多 13。
- **R3-4 第一片完成**（第二轮）：`Memory` 迁入 `semantics/`，`->mem->path`
  直读 502 → **0**；`semantics` 不 import `backend::emit|lir`。
- **R3-2 完成**（第三轮）：`Parser` 43 字段 / 33 方法 → **20 字段 / 23 方法**；
  8 个 W3 >400 函数全部拆到 **≤400**（382–392 行），helper 全部 ≤400。
- **R3-4 第二片未开工**：`OwnershipPlanner` 仍 import
  `backend::emit::{EmitterCore,EmitterText,EmitterQuery}`；`chk_*`
  （10 名 / 67 处）与 `Memory` 其余 14 字段未入口化。
- 不写「P2 交付」、不写「重构完成」；不做任何版本/tag/push 动作。

## 1 任务状态（路线 §3 W3）

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R3-1 | `Expr` 拆 8–10 类型，每类型 ≤20/≤25 | **完成**（9 宿主） | `sh test/ref1/run.sh R3-1`、`R3-1m` |
| R3-2 | `Parser` 按阶段拆；8 个 >400 函数 | **完成** | §3、§4；`R3-2` |
| R3-3 | `Stmt` 按语句类拆，≤20 字段、≤25 方法 | **完成**（6 宿主） | `R3-3`、`R3-3m` |
| R3-4 | `semantics` 切片 + `chk_*`/入口化 | **第一片完成**；第二片未开工 | §5；`R3-4` |
| R3-5 | J-7 三件套：342 诊断逐字、`--types`、生成 C | **保持基线**（3/3 绿） | §6；`sh test/ref1/j7_baseline.sh` |
| R3-6 | P2 证据与签收 | **报告草稿**；VERIFY/EDITOR 未签 | 本文件；不宣称 P2 交付 |

## 2 提交链（第三轮基线 `a56dd6ba2` → HEAD）

R3-2 字段/方法各一对红绿；8 个函数一函数一对红绿（T-7）。红证在 `test` 提交的
正文里带 `baseline: <sha>` 与原始输出；绿提交紧随其后，只有一函数一事。

| 片 | 红提交 | 绿提交 |
| --- | --- | --- |
| R3-2 Parser 字段 | `74493940e` | `0a4f4834e` |
| R3-2 Parser 方法 | `cd860bd2b` | `d03951938` |
| R3-2 parse_expr_stmt_node | `9e31e74e3` | `e588635ca` |
| R3-2 parse_enum_def | `14fc73bed` | `066c06a55` |
| R3-2 parse_impl | `717539e20` | `63deef74d` |
| R3-2 parse_trait | `e7c9f3df3` | `14c9b86c3` |
| R3-2 parse_func | `fa839652b` | `7785e7b72` |
| R3-2 parse_impl_inst | `9dcc936b3` | `5bc5c5d79` |
| R3-2 pat_parse_atom | `9ff5e910a` | `edfc02368` |
| R3-2 parse_type | `0124b5e7e` | `22b30c984` |
| R2-2 门禁返修（Pos 参数） | 红在 `sh test/ref1/run.sh` | `ee83a9b56` |
| 文档死链 + p88 重钉 | —（docs/p88 红） | `5006bcbc2` |

上一轮（第二轮）完成 R3-1 / R3-3 / R3-4 第一片，关键端点：
`9e754147e`（Expr 字段）、`c23f96106`（Expr 方法末族）、
`d9e26a79c`（Stmt 字段）、`6b2b8185a`（Stmt 方法末族）、
`34d51f667`（R3-4 第一片）；第二轮报告提交 `6ccd2f919`。

## 3 红证（T-7）

复跑口径：`git archive <baseline> | tar -x -C /tmp/<task-id>`，把红提交里的测试
覆盖进归档，再在归档里按项目方式构建；不使用工作树当前产物。
红提交正文已带 `baseline:`、命令与原始输出；下表是每条的代表行。

| 片 | baseline | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R3-2 Parser 字段 | `a56dd6ba2` | `sh test/ref1/run.sh R3-2` | `Parser has 43 fields (cap 20)`；`ct_ParseTables is not declared` | 1 |
| R3-2 Parser 方法 | `0a4f4834e` | 同上 | `ParseDeclOps is still implemented by Parser`；`methods 33 > 25` | 1 |
| R3-2 parse_expr_stmt_node | `d03951938` | 同上 | `parse_expr_stmt_node is 401 lines (cap 400)` | 1 |
| R3-2 parse_enum_def | `e588635ca` | 同上 | `parse_enum_def is 427 lines (cap 400)` | 1 |
| R3-2 parse_impl | `066c06a55` | 同上 | `parse_impl is 425 lines (cap 400)` | 1 |
| R3-2 parse_trait | `63deef74d` | 同上 | `parse_trait is 426 lines (cap 400)` | 1 |
| R3-2 parse_func | `14c9b86c3` | 同上 | `parse_func is 493 lines (cap 400)` | 1 |
| R3-2 parse_impl_inst | `7785e7b72` | 同上 | `parse_impl_inst is 498 lines (cap 400)` | 1 |
| R3-2 pat_parse_atom | `5bc5c5d79` | 同上 | `pat_parse_atom is 478 lines (cap 400)` | 1 |
| R3-2 parse_type | `edfc02368` | 同上 | `parse_type is 611 lines (cap 400)` | 1 |
| R2-2 返修 | `22b30c984` | `sh test/ref1/run.sh` | `0 bare (int line, int col) parameter pairs: 1 remain` | 1 |

## 4 实现细节

### 4.1 R3-2（Parser 类型）

- `Parser` 留 20 字段：游标/协作者核心 17 个 + `ct_ParseTables`（9 字段，import
  / call / map 表）+ `ct_ParseState`（17 字段，模式与声明读取状态）+ `decl`
  指针。两个记录按值嵌入，字段总数 9 + 17 + 20 的记录都在 ≤20。
- 方法：`ParseDeclOps` 的 8 个方法与 `drop_release_scan/walk` 迁
  `ct_ParseDecl`（10 方法）；该方法体用 `self->p->` 回指 `Parser`，`Parser`
  只保留 `ParseOps` 的 23 个实测方法（trait 原型 24，`method_count` 口径
  取 impl/proto 较大者，实测 23）。
- 外部访问：`build/Module.h.ct`、`tool/driver/Driver.h.ct`、`main.ct` 的
  `p->maps/ncalls/...` 改走 `p->tables.*` / `p->state.*`。
- `types.tsv` 241 → **244**（`ct_ParseTables`、`ct_ParseState`、`ct_ParseDecl`
  三行），`--expect 244`；`module.toml` 的 `types` 同步。

### 4.2 R3-2（8 个 >400 函数）

| 函数 | before | after | 拆出的 helper |
| --- | ---: | ---: | --- |
| `parse_type` | 611 | **382** | `tp_atomic` 42 / `tp_align` 44 / `tp_type_word` 48 / `tp_fnptr` 121 |
| `parse_impl_inst` | 498 | **350** | `pii_type_args` / `pii_use_clause` |
| `parse_func` | 493 | **332** | `pfun_global_var` |
| `pat_parse_atom` | 478 | **299** | `ppa_struct_pattern` |
| `parse_enum_def` | 427 | **389** | `ped_early_tmpl` |
| `parse_trait` | 426 | **370** | `ptr_tparams` |
| `parse_impl` | 425 | **389** | `pim_inherent` / `pim_dup_check` |
| `parse_expr_stmt_node` | 401 | **392** | `pes_matseq` |

helper 全部 ≤121 行；`fn_size --all --max 400` 里这 8 个对象与
`tp_*`/`pii_*`/`pfun_*`/`ppa_*`/`ped_*`/`ptr_*`/`pim_*`/`pes_*` 全部在限内。
`parse_type` 的四个 helper 以 `struct Expr *` 为接收者，保持原 unit 的
`Expr` 切片调用；`parse_func`/impl 系列 helper 以 `struct Parser *` 为接收者。

### 4.3 R3-4（semantics 第一片）

- `backend/mem/Memory.h.ct` → `semantics/Memory.h.ct`（`namespace semantics`），
  新 `semantics/module.toml`；30 处 import 改 `semantics::Memory`。
- 新增 `mem_path` / `mem_set_path`；502 处直读、7 处写点改入口；诊断文本与
  位置不变（J-7 逐字）。
- `tools/layering_check.py` 的 AutoDrop 缝改为 `semantics::Memory`（预算仍 26
  单元），p85 函数基线与 dogfood 目录度量同步。

## 5 R3-4 第二片（未完成）

- `OwnershipPlanner` 仍 import `backend::emit::{EmitterCore,EmitterText,
  EmitterQuery}`，并直接读 `Emitter` 的 `arena/sym/out/gtparam/...` 字段与
  调用 `emit_indent/emit_expr/...`；先解耦后才能进 `semantics`。
- `chk_*`（10 名 / 67 处）仍是 frontend/parse 内的直读/直调，未入口化。
- `Memory` 其余 14 字段（`nowner` 26、`leak_active` 26、`leak_frame` 14、
  `leak_impl` 12、`in_builtin_layer` 8 等）仍有 111 处 `mem->字段` 直读。
- `semantics` 当前 import `backend::emit|lir` = **0**（第一片成果保持）。

## 6 J-7 三件套（R3-5）

入口：`sh test/ref1/j7_baseline.sh <ct-ast>`。

| # | 结果 |
| --- | --- |
| 1 | `23 passed, 0 failed`；manifest **342** 行，exit + stderr sha256 逐条一致 |
| 2 | `c2p: 58 passed, 0 failed` |
| 3 | `check-emit-goldens: 4/4` |

汇总：`j7_baseline: 3 passed, 0 failed`。342 vs 计划文字「345」的差异早于本波，
按 D-038 不静默重钉，留 REQ/REV 裁定。

## 7 指标（before → after）

| 指标 | 第二轮 HEAD `a56dd6ba2` | 本轮 HEAD | 口径 |
| --- | ---: | ---: | --- |
| `Parser` 字段/方法 | 43 / 33 | **20 / 23** | `module_check --limits` |
| `Parser` 宿主 | 0 | **3**（Tables 9 / State 17 / Decl 1 字段） | 同上 |
| W3 >400 函数 | 8 | **0** | `fn_size --all --max 400` |
| 全部 >400 函数 | 16 | **8**（全属 W5/W6） | 同上 |
| `types.tsv` 行数 | 241 | **244** | `module_check --types` |
| 编译器单元数 | 105 | **105** | `module_check --check` |
| `->mem->path` 直读 | 0 | **0** | `check_semantics_slice.py` |
| 发射 C 行数 | 131193 | **131632** | `p88_metrics.sh` |
| REF-1 断言 | 69 | **81** | `sh test/ref1/run.sh` |
| 版本 | 1.3.1 | **1.3.1** | `CTC_VERSION` |

仍超 400 的 8 个函数全部属于后续波：`lw_expr_body` 891、`run` 866、
`em_expr_mcall` 660、`lw_pw_expr` 647、`lw_pw_stmt` 541、`emit_impls` 532、
`pkg_index_refresh` 450、`load_unit` 448（W5/W6 债，不属 W3）。

## 8 门禁（本轮复跑）

| 门禁 | 结果 |
| --- | --- |
| check-all（10 道） | **OK（10 hard gates green）** |
| check-ast | `1845 passed, 0 failed, 6 skipped`（check-all gate 8） |
| seed | `OK (102 .c + 104 .h, 两轮逐字节, 手改负例红)` |
| goldens | `check-goldens-ast: 25/25`；J-7 emit goldens `4/4` |
| pkg | check-all gate 7 绿（pkg 套件 0 failed） |
| security | `10 PASS`（check-all 内） |
| sanitizer | `OK (711 checks, no sanitizer report)`（独立复跑） |
| REF-1 | `81 passed, 0 failed` |
| J-7 | `3 passed, 0 failed` |
| 文档 / 治理 | `check-docs: OK`；`p88_metrics: 9/9`；`g0` / `g8` 绿 |
| 附加 | `layering_check` 绿（26 单元 / 预算 26） |

> **TMPDIR 注意**：`sh130` 与 `p88_metrics` 的路径/行数钉子要求 TMPDIR 在仓库外
> （本轮用 `/tmp/dev-ref1w3c`）。把 TMPDIR 设到仓库内会让发射 C 带相对路径、
> `p88` 行数与 doc 钉差 30，这不是代码回归。

## 9 收尾与未完成工作

### 9.1 本轮的收尾动作

- 文档死链：R3-4 第一片把 `Memory` 搬到 `semantics/` 后，7 份文档的 13 个
  `backend/mem/Memory.h.ct` 链接失配；一条 `ExprNewObject` 的旧行锚点也超出
  现文件长度。已归位/去锚（`5006bcbc2`）。
- p88 发射行数：R3-2 的 host 一跳让编译器自身 C 131193 → **131632**；只重钉
  metrics 文档，用户语料、goldens、自举与 seed 两轮不变。

### 9.2 R3-4 第二片（下一轮）

1. 给 `OwnershipPlanner` 的 `Emitter` 访问做最小接口（字段读 + 7 个打印调用），
   把状态/决策搬进 `semantics`；`semantics` 仍不得 import `backend::emit|lir`。
2. `chk_*` 10 名 / 67 处入口化；`Memory` 其余 14 字段（111 处直读）入口化。
3. 每片先红后绿，gate 同本轮（seed / J-7 / REF-1 / p88 / docs）。

### 9.3 R3-6

本报告只到「证据草稿」；`P2 交付` 需 VERIFY 复跑 J-7/红证、EDITOR 签范围、
REVIEW 独立复核后才能写。

## 10 边界与风险

- **不做的事**：不改用户语法/C 诊断码/ABI；不 bump 版本、不 tag、不 push；
  不手改 `bootstrap/`；不把「逐字」重钉成「看起来一样」。
- **发射 C +439 行**：全部来自 `Parser` 的 host 一跳与 helper 拆分；只影响
  编译器自身源码，用户语料与 goldens 逐字节不变（J-7 3/3、seed 两轮）。
- **342 vs 345**：诊断 manifest 条数差异早于本波，按 D-038 不静默重钉。
- **semantics 路径变化**：`#line` 记录 `semantics/Memory.h.ct`；seed 已重钉，
  p85 函数基线、dogfood 目录度量同步。

## 11 sha 索引

| 项 | sha |
| --- | --- |
| W3 第二轮基线（R3-1/R3-3/R3-4 第一片） | `a56dd6ba2` |
| R3-2 Parser 字段红 / 绿 | `74493940e` / `0a4f4834e` |
| R3-2 Parser 方法红 / 绿 | `cd860bd2b` / `d03951938` |
| R3-2 首个函数红 / 绿 | `9e31e74e3` / `e588635ca` |
| R3-2 末函数红 / 绿 | `0124b5e7e` / `22b30c984` |
| R2-2 返修 | `ee83a9b56` |
| 文档 / p88 重钉 | `5006bcbc2` |
