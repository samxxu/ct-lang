# REF-1 W3（P2）交付报告：巨型类型拆分（第二轮）

> 中文 · 性质：**W3 部分交付证据**（DEV 起草；红证由 VERIFY 认定、范围由 EDITOR 签、
> 独立复核由 REVIEW 做）。基线 `c490b9760`；本波**不 bump、不 tag、不 push**，版本保持
> `1.3.1`；REF-1 归 `v1-PH-3`（phase 3）维护工作流。
> 卡：[REF-1 工作流](ref1-workstream.md)；路线：[§3 W3](selfhost-refactor-roadmap.md)；
> 方案：[P2](selfhost-refactor-plan.md)；脚本规格：[J-1](ref1-j1-spec.md)；
> 边界：[D-038](../decisions/D-038.md)（生成 C 逐字节只作 P0/P1 安全网，诊断逐字是硬判据）。

## 0 结论

W3 **部分交付**，按片停：

- **R3-1 完成**：`Expr` 70 字段 / 103 方法 → **16 字段 / 18 方法**；9 个
  `ct_Expr*` 表达式族宿主，字段最多 15、方法最多 22，全部 ≤20/≤25。
- **R3-3 完成**：`Stmt` 48 行 / 59 声明符 / 74 方法 → **15 字段 / 25 方法**；
  6 个 `ct_Stmt*` 语句族宿主，字段最多 14、方法最多 13。
- **R3-4 第一片完成**：建 `selfhost/ct-ast/semantics/` 切片，`Memory`（AutoDrop /
  泄漏分析）迁入；`->mem->path` 直读 502 → **0**，改走 `semantics::mem_path` /
  `mem_set_path`；边界 `semantics` 不 import `backend::emit|lir`。
- **R3-2 剩余未开工**：`Parser` 仍 43/33；8 个 W3 >400 函数原样（`parse_type`
  611 等，见 §6.2）。
- **R3-4 第二片未完成**：`OwnershipPlanner` 仍 import `backend::emit::{EmitterCore,
  EmitterText,EmitterQuery}`，须先解耦；`chk_*`（10 名 / 67 处）未入口化。
- 不写「P2 交付」、不写「重构完成」；不做任何版本/tag/push 动作。

## 1 任务状态（路线 §3 W3）

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R3-1 | `Expr` 拆 8–10 类型，每类型 ≤20/≤25 | **完成**（9 宿主） | §3、§4.1；`sh test/ref1/run.sh R3-1`、`R3-1m` |
| R3-2 | `Parser` 按阶段拆；8 个 >400 函数 | **未开工**（本波未动） | §6.2；`Parser` 仍 43/33 |
| R3-3 | `Stmt` 按语句类拆，≤20 字段、≤25 方法 | **完成**（6 宿主） | §3、§4.2；`R3-3`、`R3-3m` |
| R3-4 | `semantics` 切片 + `chk_*`/`->mem->` 入口化 | **第一片完成**：切片 + `mem_path`；余项按片停 | §3、§4.3；`R3-4` |
| R3-5 | J-7 三件套：342 诊断逐字、`--types`、生成 C | **保持基线**（J-7 3/3 绿） | §5；`sh test/ref1/j7_baseline.sh` |
| R3-6 | P2 证据与签收 | **报告草稿**；VERIFY/EDITOR 未签 | 本文件；不宣称 P2 交付 |

## 2 提交链（基线 `c490b9760` → HEAD `9265e8745`）

红/绿成对（T-7）：每片先加断言并产出红证，紧邻的下一提交转绿。

| 片 | 红提交 | 绿提交 |
| --- | --- | --- |
| R3-1 字段 | `5ebc7d501` | `5d5193e8c` |
| R3-1 ExprStaticType | `773bd5cab` | `384eaa55c` |
| R3-1 ExprTypeParse | `b7c331828` | `29c70eaad` |
| R3-1 ExprInstantiate | `cad212c8d` | `4e5be4414` |
| R3-1 ExprCallCheck（含 RecvMut/Binding） | `7238d7b79` | `6eed2ca69` |
| R3-1 ExprClosure | `12bdabe36` | `64c2b85ae` |
| R3-1 ExprSubscript | `599b579bf` | `f6bed83cf` |
| R3-1 ExprOptional（含 TraitInst） | `46ab733ef` | `3296e701f` |
| R3-1 ExprAdtCtor（含 New） | `f091fa6fc` | `7952f8652` |
| R3-1 ExprTypes（含 Try，末族） | `b4a16fdbe` | `c1e06db23` |
| 探针修正（p87 / 死 mirror） | —（红在 check-ast） | `1f698a656` |
| R3-3 字段 | `02575451d` | `21d736254` |
| R3-3 StmtUninit | `f20eb4c4f` | `63a572ea3` |
| R3-3 StmtControl | `8064e93e4` | `6d9a23233` |
| R3-3 StmtSwitch | `02b1ffb61` | `425ba22a8` |
| R3-3 StmtLoop | `d365376d0` | `bdd989a84` |
| R3-3 StmtMatch | `40b0a0114` | `18f4b9491` |
| R3-3 StmtDeferOps（末族） | `497132658` | `7e2b903cf` |
| R3-4 切片 + 入口 | `c2653b8e2` | `9265e8745` |

实现提交把 `bootstrap/ct-ast/` 与 `bootstrap/MANIFEST.sha256` 同批更新：seed 由
`bash selfhost/gen-seed.sh` 生成，**未手改**；`check-seed` 两轮逐字节通过。

## 3 红证（T-7）

复跑口径：`git archive <baseline> | tar -x -C /tmp/<task-id>`，把红提交里的测试
覆盖进归档，再在归档里按项目方式构建；不使用工作树当前产物。

| 片 | baseline | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R3-1 字段 | `c490b9760` | `sh test/ref1/run.sh R3-1` | `Expr has 70 fields (cap 20)`；`ct_ExprSlices is not declared` | 1 |
| R3-1 方法 | 各红提交父 | `sh test/ref1/run.sh R3-1m` | `ExprStaticType is still implemented by Expr`；末族 `Expr methods 30 > 25` | 1 |
| R3-3 字段 | `c1e06db23` | `sh test/ref1/run.sh R3-3` | `Stmt has 59 fields (cap 20)`；`ct_Stmt* is not declared` | 1 |
| R3-3 方法 | 各红提交父 | `sh test/ref1/run.sh R3-3m` | `StmtUninit is still implemented by Stmt`；末族 `Stmt methods 38 > 25` | 1 |
| R3-4 | `1f698a656` | `sh test/ref1/run.sh R3-4` | `semantics/ does not exist`；`502 direct ->mem->path field reads remain` | 1 |
| 探针 | `7e2b903cf` 状态 | `limits_sync --check` / `p87_parser.sh` | `MAX_TEXT is defined but never used`；`could not build the missing-slice negative` | 1 |

转绿后：`sh test/ref1/run.sh` 为 **69 passed, 0 failed**。

## 4 实现细节

### 4.1 R3-1（Expr）

- `Expr` 留 15 个核心字段（arena/lex/sym/sup/cur_func/calls/ncalls/callcap/maps/
  nmaps/build_mode/types_mode/check_mode/cur_unit/depth）+ `ct_ExprSlices slices`。
- 9 个宿主（`ct_` 前缀是 ExprCore 的辅助记录，不触发单名类型 lint）：
  StaticType（3 字段/22 方法）、TypeParse（15/7）、Instantiate（4/12）、
  CallCheck（14/8，含 RecvMut+Binding）、Closure（9/11）、Subscript（7/7）、
  Optional（1/6，含 TraitInst）、AdtCtor（1/5，含 New）、Types（9/13，含 Try）。
- 宿主是各自单元的 file-scope 单例（vptr 静态初始化），`ct_expr_bind` 一次
  回填 9 个指针与 `e` 回指；字段读 `->slices.<族>->`，方法调用同理。
- 搬迁沿单元 import DAG（Types←Try、CallCheck←Binding/RecvMut、Optional←TraitInst、
  AdtCtor←New）；宏不跨单元，随实现块复制并在原单元删死镜像。

### 4.2 R3-3（Stmt）

- `Stmt` 留 14 个核心 / 跳转边界字段 + `ct_StmtSlices`：Uninit（11/7）、
  Control（7/5）、Switch（2/7）、Loop（2/6）、Match（13/11）、Defer（10/13）。
- 5 行多声明符（`u_decl[48]; int u_dline[48]; int nu;` 等，共 11 个声明符）
  逐个计入 fixture：行数统计会把 59 看成 48。
- 方法迁移与 R3-1 同法；`StmtOps` 25 方法留 `Stmt`（恰在 ≤25 上限）。

### 4.3 R3-4（semantics 第一片）

- `backend/mem/Memory.h.ct` → `semantics/Memory.h.ct`（`namespace semantics`），
  新 `semantics/module.toml`；30 处 import 改 `semantics::Memory`；
  `main.ct` 的 `memory_get()` 改限定调用。
- 新增 `mem_path` / `mem_set_path` 入口；502 处直读、7 处写点改入口；诊断文本
  与位置不变（J-7 逐字）。
- `tools/layering_check.py` 的 AutoDrop 缝改为 `semantics::Memory`（预算仍 26
  单元，selftest 同步）；p85 函数基线路径与 dogfood 目录度量重钉。

## 5 J-7 三件套（R3-5）

入口：`sh test/ref1/j7_baseline.sh <ct-ast>`。

| # | 结果 |
| --- | --- |
| 1 | `23 passed, 0 failed`；manifest **342** 行，exit + stderr sha256 逐条一致 |
| 2 | `c2p: 58 passed, 0 failed` |
| 3 | `check-emit-goldens: 4/4` |

汇总：`j7_baseline: 3 passed, 0 failed`。342 vs 计划文字「345」的差异早于本波，
按 D-038 不静默重钉，留 REQ/REV 裁定。

## 6 指标（before → after）

| 指标 | 基线 `c490b9760` | HEAD | 口径 |
| --- | ---: | ---: | --- |
| `Expr` 字段/方法 | 70 / 103 | **16 / 18** | `module_check --limits` |
| `Expr` 宿主 | 0 | **9**（≤15 字段 / ≤22 方法） | 同上 |
| `Stmt` 字段/方法 | 48 行（59 声明符）/74 | **15 / 25** | 同上 |
| `Stmt` 宿主 | 0 | **6**（≤14 / ≤13） | 同上 |
| `Parser` 字段/方法 | 43 / 33 | 43 / 33（未动） | 同上 |
| `types.tsv` 行数 | 224 | **241** | `module_check --types` |
| 编译器单元数 | 104 | **105** | `module_check --check` |
| `->mem->path` 直读 | 502 | **0** | fixture `check_semantics_slice.py` |
| 函数 >400 行 | 17 | **16**（8 个属 W3） | `fn_size --all --max 400` |
| 发射 C 行数 | 129338 | **131193** | `p88_metrics.sh` |
| REF-1 断言 | 59 | **69** | `sh test/ref1/run.sh` |
| 版本 | 1.3.1 | **1.3.1** | `CTC_VERSION` |

### 6.1 仍超 W3 函数上限的 W3 对象（8 个）

`parse_type` 611、`parse_impl_inst` 498、`parse_func` 493、`pat_parse_atom` 478、
`parse_enum_def` 427、`parse_trait` 426、`parse_impl` 425、`parse_expr_stmt_node` 401。
其余 >400 函数属 W5/W6 债（`lw_expr_body`/`run`/`em_expr_mcall`/`lw_pw_expr`/
`lw_pw_stmt`/`emit_impls`/`pkg_index_refresh`/`load_unit`）。

### 6.2 Parser 现状

`Parser` 仍 43 字段 / 33 方法（`ParseOps` 26 + `ParseDeclOps` 8 的 impl 计数 33）。
`ParseOps` 26 已超 ≤25，拆类型时须同时把一个方法迁到第二个 trait/host。

## 7 门禁（HEAD 复跑）

| 门禁 | 结果 |
| --- | --- |
| check-all（10 道） | **OK（10 hard gates green，`72a4b60ed` 复跑）** |
| check-ast | `1845 passed, 0 failed, 6 skipped` |
| seed | `OK (102 .c + 104 .h, 两轮逐字节, 手改负例红)` |
| goldens | `4/4` |
| pkg | `165 passed, 0 failed`（check-all 内） |
| security | `10 PASS`（check-all 内） |
| sanitizer | `OK (711 checks, no sanitizer report)` |
| REF-1 | `69 passed, 0 failed` |
| J-7 | `3 passed, 0 failed` |
| 文档 / 治理 | docs OK；`g0` / `g8` 绿（check-all 前置） |
| 附加 | `layering_check` 绿（26 单元 / 预算 26）；`dogfood_metrics` OK；`p88_metrics` 9/9 |

所有门禁在 `72a4b60ed`（报告稿提交）上复跑；本报告补数是 docs-only
提交，只改本文，`test/docs/check-docs.py` 复跑仍绿。

> **TMPDIR 注意**：`sh130` 与 `p88_metrics` 的路径/行数钉子要求 TMPDIR 在仓库外
> （本报告用 `/tmp/dev-ref1w3b`）。把 TMPDIR 设到仓库内会让发射 C 带相对路径、
> `p88` 行数与 doc 钉差 30，这不是代码回归。

## 8 未完成工作与后续计划

### 8.1 R3-2（Parser + 8 函数）

- `Parser` 43/33 → ≤20/≤25：按阶段拆宿主；`ParseOps` 26 先降一个方法。
- 8 个 >400 函数一函数一提交：先加 `fn_size` 断言（红），再抽 `pdt_*`/`pdf_*`
  助手；每片 J-7 + seed。

### 8.2 R3-4 第二片

- `OwnershipPlanner` 解耦 `backend::emit::{EmitterCore,EmitterText,EmitterQuery}`
  后才能进 semantics（当前会破坏「semantics 不 import emit」边界）。
- `chk_*`（10 名 / 67 处调用/原型）入口化；`Memory` 其余 14 个字段入口化。

### 8.3 R3-6

- 本报告只到「证据草稿」；`P2 交付` 需 VERIFY 复跑 J-7/红证、EDITOR 签范围、
  REVIEW 独立复核后才能写。

## 9 边界与风险

- **不做的事**：不改用户语法/C 诊断码/ABI；不 bump 版本、不 tag、不 push；
  不手改 `bootstrap/`；不把「逐字」重钉成「看起来一样」。
- **发射 C +1,855 行**：全部来自 `->slices.<族>->` / `self->e` 一跳与
  `semantics::mem_path` 入口；只影响编译器自身源码，用户语料与 goldens 逐字节
  不变（J-7 3/3、seed 两轮）。
- **p88 容量钉子**：`nio >= 2048` 的源码拼写随字段路径变化，探针判据内容不变。
- **342 vs 345**：诊断 manifest 条数差异早于本波，按 D-038 不静默重钉。
- **semantics 路径变化**：`#line` 记录 `semantics/Memory.h.ct`；seed 已重钉，
  p85 函数基线、dogfood 目录度量同步。

## 10 sha 索引

| 项 | sha |
| --- | --- |
| 基线（W2 P1 交付） | `81aa71037` |
| 本波起点（W3 部分报告） | `c490b9760` |
| R3-1 字段红 / 绿 | `5ebc7d501` / `5d5193e8c` |
| R3-1 末族红 / 绿 | `b4a16fdbe` / `c1e06db23` |
| R3-3 字段红 / 绿 | `02575451d` / `21d736254` |
| R3-3 末族红 / 绿 | `497132658` / `7e2b903cf` |
| R3-4 红 / 绿 | `c2653b8e2` / `9265e8745` |
| 代码 HEAD（报告前） | `9265e8745` |
| 门禁复跑提交（报告稿） | `72a4b60ed`（check-all 10 绿） |
