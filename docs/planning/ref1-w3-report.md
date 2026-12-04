# REF-1 W3（P2）交付报告：巨型类型拆分（进行中）

> 中文 · 性质：**W3 部分交付证据**（DEV 起草；红证由 VERIFY 认定、范围由 EDITOR 签、
> 独立复核由 REVIEW 做）。基线 `81aa71037`（W2 P1 交付签收）；本波**不 bump、不 tag、
> 不 push**，版本保持 `1.3.1`；REF-1 归 `v1-PH-3`（phase 3）维护工作流。
> 卡：[REF-1 工作流](ref1-workstream.md)；路线：[§3 W3](selfhost-refactor-roadmap.md)；
> 方案：[P2](selfhost-refactor-plan.md)；脚本规格：[J-1](ref1-j1-spec.md)；
> 边界：[D-038](../decisions/D-038.md)（生成 C 逐字节只作 P0/P1 安全网，诊断逐字是硬判据）。

## 0 结论

W3 **未交付**，按片停：

- **R3-2 第一片完成**：`parse_decl_node` 559 → **275** 行，抽出
  `pdn_slice_init`（102）/`pdn_brace_init`（90）/`pdn_bind_local`（114）；
  三助手与入口都 ≤400。
- **R3-5 基线入口与结果完成**：J-7 三件套（诊断逐字 / `--types` / 生成 C）
  同时绿；新增 `test/ref1/j7_baseline.sh` 作为可复跑的单一入口。
- **R3-1（Expr）/ R3-3（Stmt）/ R3-4（semantics）未开工**；R3-2 的
  `Parser` 阶段/类型拆分也未完成。W3 类型上限（≤20 字段/≤25 方法）
  对 `Expr`（70/103）、`Parser`（43/33）、`Stmt`（48/74）**仍是红**。
- 不写「P2 交付」，不写「重构完成」；REF-1 归 `v1-PH-3`（phase 3），不做任何版本/tag 动作。

## 1 任务状态（路线 §3 W3）

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R3-1 | `Expr` 拆 8–10 个表达式族类型，每类型 ≤20/≤25 | **未开工** | §6 现状与 §8.1 计划；`module_check` 仍报 70/103 |
| R3-2 | `Parser` 按 parse 阶段拆；`parse_decl_node` ≤400 | **部分**：`parse_decl_node` 完成；Parser 类型/阶段未拆 | §3 红证、§4；`Parser` 仍 43/33 |
| R3-3 | `Stmt` 按语句类拆，每类型 ≤20 字段 | **未开工** | §6；`Stmt` 仍 48/74 |
| R3-4 | `semantics` 边界：`Memory`/`OwnershipPlanner`/`chk_*` | **未开工** | §6.3；`semantics/` 尚未建立 |
| R3-5 | J-7 三件套：345 诊断逐字、`--types`、生成 C 对照 | **完成基线**（J-7 3/3 绿） | §5；`sh test/ref1/j7_baseline.sh` |
| R3-6 | P2 证据与签收 | **报告草稿**；VERIFY/EDITOR 未签 | 本文件；不宣称 P2 交付 |

## 2 提交链（基线 `81aa71037`，HEAD `6e536e2d9`）

| # | 提交 | 内容 |
| --- | --- | --- |
| 1 | `5dabe954c` | `test(ref1): R3-2 parse_decl_node ≤400 红`（只加断言） |
| 2 | `da8044763` | `refactor(parse): R3-2 parse_decl_node 拆 pdn_* 三助手`（含 seed 重钉） |
| 3 | `6b049c047` | `docs(metrics): R3-2 拆分后发射 C 行数重钉 129338` |
| 4 | `6e536e2d9` | `test(ref1): R3-5 J-7 三件套基线入口` |

实现提交把 `bootstrap/ct-ast/Stmt.c` 与 `bootstrap/MANIFEST.sha256` 同批更新：
seed 由 `bash selfhost/gen-seed.sh` 生成，**未手改**；`check-seed` 两轮逐字节通过。
`git revert da8044763` 会同时回退源码与 seed，`check-seed` 不会只剩一头。

## 3 红证（T-7）

复跑口径：`git archive <baseline> | tar -x -C .temp/red-r32`，把红提交里的
`test/ref1/run.sh` 覆盖进归档，再在归档里跑下列命令；不使用工作树当前产物。

| 项 | 值 |
| --- | --- |
| 红提交 | `5dabe954c`（父提交 = 实现前） |
| baseline | `81aa71037` |
| 命令 | `sh test/ref1/run.sh R3-2` |
| 原始输出 | `FAIL  parse_decl_node <=400 and pdn_* helpers <=400: parse_decl_node is 559 lines; no pdn_ helper extracted` |
| 汇总 / 退出码 | `0 passed, 1 failed` / `1` |

转绿后同一命令为 `1 passed, 0 failed`，全套 `sh test/ref1/run.sh` 为
`59 passed, 0 failed`。

## 4 R3-2 实现细节（本片）

`parse_decl_node` 的入口保留类型读取、指针星级、符号登记、维度/属性/初值
分派与逗号链；三个纯搬移助手：

| 助手 | 行数 | 职责 |
| --- | ---: | --- |
| `pdn_slice_init` | 102 | `T[]` 初值：数组 / 切片 / 返回切片的调用，元素类型与 escape 判定 |
| `pdn_brace_init` | 90 | `{…}` 初值：Vec/Map 构造、带方法调用的聚合、raw 文本捕获 |
| `pdn_bind_local` | 114 | 初值后绑定：move-not-copy、借用 provenance、escape/leak 标记、interface box |

- 抽出按原控制流顺序进行，没有重排判定；`parse_decl_node` 只剩 275 行。
- 三个助手都用 `struct Stmt *self` + 显式参数，不新增 trait 方法、不改 `StmtOps` 面。
- 发射 C 增加 30 行（只反映源码行数），用户语料、goldens、诊断不变。

## 5 J-7 三件套（R3-5 基线）

入口：`sh test/ref1/j7_baseline.sh`（无参时从冻结 seed 构建，套
`test/make-ct-ast-wrapper.sh` 的 C 边界 allow 注册表后跑三组）。

| # | 命令（脚本内） | 结果 |
| --- | --- | --- |
| 1 | `bash test/ast/p86_errors.sh <ct>` | `23 passed, 0 failed`；manifest **342** 行，exit + stderr sha256 逐条一致 |
| 2 | `bash test/ast/c2p_limits.sh <ct>` | `c2p: 58 passed, 0 failed` |
| 3 | `bash test/goldens/check-emit-goldens.sh <ct>` | `check-emit-goldens: 4/4` |

汇总：`j7_baseline: 3 passed, 0 failed`。

注意两点，均按原样记录、**不做静默重钉**：

1. 计划文字写「345 诊断」，当前 `test/probes/p86_error_diags.tsv` 实为 **342**
   条数据行（3 条的差异早于本波）。R3-5 报告按 342 行如实记录；是否补回/重钉
   由 REQ/REV 另定。
2. `p86_errors.sh` 必须用 C 边界 wrapper 跑：manifest 里登记于
   `test/c-boundary-allow.tsv` 的 `#include` 负例，裸编译器会先在 strict 边界
   报错；这是 harness 前置条件，不是 J-7 红。

## 6 指标（before → after）

| 指标 | 基线 `81aa71037` | HEAD `6e536e2d9` | 口径 |
| --- | ---: | ---: | --- |
| `parse_decl_node` | 559 | **275** | `fn_size --all --json` |
| `pdn_*` 助手 | 0 | **3**（102/90/114） | 同上 |
| 函数 >400 行 | 17 | **16** | `fn_size --all --max 400` |
| 编译器自发射 C 行数 | 129308 | **129338** | `p88_metrics.sh` |
| `Expr` 字段/方法 | 70 / 103 | 70 / 103（未动） | `module_check --limits` |
| `Parser` 字段/方法 | 43 / 33 | 43 / 33（未动） | 同上 |
| `Stmt` 字段/方法 | 48 / 74 | 48 / 74（未动） | 同上 |
| 四类直读合计 | 2,895 | 2,895 | `direct_read_check --check --max 7000` |
| 版本 | 1.3.1 | **1.3.1** | `CTC_VERSION` |

### 6.1 仍超 W3 函数上限的 W3 对象（8 个）

`parse_type` 611、`parse_impl_inst` 498、`parse_func` 493、`pat_parse_atom` 478、
`parse_enum_def` 427、`parse_trait` 426、`parse_impl` 425、`parse_expr_stmt_node` 401。
其余 >400 函数属 W5/W6 债（`emit_impls`/`em_expr_mcall`/`lw_*`/`load_unit`/`run`/
`pkg_index_refresh`），不在 W3 验收面。

### 6.2 R3-1 / R3-3 现状

`Expr` 仍是 70 字段 / 103 方法 / 7,096 行；`Stmt` 仍是 48 字段 / 74 方法。
字段与方法的分族方案见 §8，但本波没有落地，类型上限仍红。

### 6.3 R3-4 现状

`semantics/` 目录尚未建立；`chk_*` 61 处调用/原型（10 个不同名字）、`->mem->`
623 行仍散在 `frontend/`、`backend/`。边界工作未开工。

## 7 门禁（HEAD 复跑）

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all（10 道） | `bash selfhost/check-all.sh` | **PASS**（见 §7.1） |
| AST 编译器 | `bash selfhost/check-ast.sh` | `1845 passed, 0 failed, 6 skipped` |
| seed | `bash selfhost/check-seed.sh` | `OK (102 .c + 104 .h, 两轮逐字节, 手改负例红)` |
| goldens | `sh test/goldens/check-emit-goldens.sh <ct>` | `4/4` |
| pkg | `bash test/pkg/run.sh` | `165 passed, 0 failed`（check-all 内） |
| security | `bash test/security/run.sh` | PASS（check-all 内） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `OK (711 checks, no sanitizer report)` |
| REF-1 | `sh test/ref1/run.sh` | `59 passed, 0 failed` |
| J-7 | `sh test/ref1/j7_baseline.sh` | `3 passed, 0 failed` |
| 文档 | `python3 test/docs/check-docs.py` | OK（check-all 内） |
| 治理 | `bash tools/check.sh g0` / `g8` | 绿（check-all 前置） |

### 7.1 `check-all` 原始输出（结尾）

```console
== summary: 1845 passed, 0 failed, 6 skipped ==
check-seed: OK (102 .c + 104 .h, two rebuild rounds byte-identical, hand-edit negative red)
security probes: 10 PASS, 0 EXPECTED-FAIL
check-all: OK (10 hard gates green)
```

> **TMPDIR 注意**：`sh130` 与 `p88_metrics` 的路径/行数钉子要求 TMPDIR 在仓库外
> （本报告用 `/tmp/ref1w3-checkall`）。把 TMPDIR 设到仓库内会让发射 C 带相对路径、
> `p88` 行数与 doc 钉差 30，这不是代码回归。

## 8 未完成工作与后续计划

### 8.1 R3-1（Expr，下一步主战场）

- **字段**：70 个分为 6 组（核心指针、调用/参数、类型拼写、控制/类型检查位置、
  闭包栈、view/iter/try 清理），`struct Expr` 只留 ≤20 并持各组指针。
- **方法**：15 个 trait 共 103 个方法，按表达式族收到 6 个宿主（核心、调用、
  字面量/转换、ADT/下标/可选链、闭包/实例化、类型拼写），每宿主 ≤25；
  方法体 `self` 仍是 `struct Expr *` 的读法需要改为族宿主 + owner 指针，
  约 **361 处 `->method(` 调用点**（`parse_expr` 50、`type_append` 40、
  `parse_type_text` 32 等）随族迁移。
- **顺序**：先落字段组合（一提交，seed + J-7），再一族一提交；每族后用
  J-7 三件套与 `check-seed` 守住行为。**不建议**把 97 个方法机械均分成
  8 个 12 方法类型（路线 §7 风险已点名）。

### 8.2 R3-2 剩余

- `Parser` 43 字段 / 33 方法 → ≤20/≤25；按阶段（声明、语句、表达式、类型拼写、
  调用形）拆单元/宿主。
- 8 个 >400 的 W3 函数见 §6.1，其中 `parse_type` 611 最大；建议一函数一提交，
  每片先加 `fn_size` 断言再抽 `pdt_*`/`pdf_*` 助手。

### 8.3 R3-3（Stmt）

- 48 字段分 6 组（游标/作用域、声明、控制流、循环、match、defer/cleanup），
  方法与现有 `StmtControl`/`StmtLoop`/`StmtMatch`/`StmtDefer`/`StmtScope`
  单元对齐；先字段后方法，避免只搬文件。

### 8.4 R3-4（semantics）

- 建 `semantics` 切片：`Memory`（含 `->mem->` 623 行入口化）、`OwnershipPlanner`、
  `chk_*`（10 个名字 / 67 处调用/原型）；边界判据
  `grep -rn 'import backend::emit\|import backend::lir' selfhost/ct-ast/semantics` = 0。

### 8.5 R3-6

- 本报告只到「证据草稿」；`P2 交付` 需 VERIFY 复跑 J-7/红证、EDITOR 签范围、
  REVIEW 独立复核后才能写。

## 9 边界与风险

- **不做的事**：不改用户语法/C 诊断码/ABI；不 bump 版本、不 tag、不 push；
  不手改 `bootstrap/`；不把「逐字」重钉成「看起来一样」。
- **R3-2 只完成一片**：`Stmt.h.ct` 被触碰但 `Stmt` 类型未拆，W3 类型上限仍红；
  本报告不把「parse_decl_node 绿」写成「R3-2 绿」。
- **342 vs 345**：诊断 manifest 的条数差异早于本波，按 D-038 不做静默重钉，
  留 REQ/REV 裁定。
- **seed 与源码同批**：任何后续拆分也必须在同一提交重钉 seed，否则
  `check-seed` 红。

## 10 sha 索引

| 项 | sha |
| --- | --- |
| 基线（W2 P1 交付） | `81aa71037` |
| R3-2 红证提交 | `5dabe954c` |
| R3-2 实现提交（含 seed） | `da8044763` |
| p88 行数重钉 | `6b049c047` |
| J-7 入口 | `6e536e2d9` |
| HEAD（本报告前） | `6e536e2d9` |
