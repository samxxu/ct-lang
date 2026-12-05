# REF-1 W4（P3）状态报告：符号 / 影子 IR / 诊断（DEV 起草，**不签收**）

> 中文 · 性质：**DEV 起草的 W4 状态与证据**。本文件**不签收**、不写「P3 交付」、
> 不写「W4 收口」；签收归 VERIFY（红证）与 EDITOR（范围）。REF-1 归 `v1-PH-3`
> 第三阶段维护工作流；版本保持 **`1.3.1`**，本波**不 bump、不 tag、不 push**。
> 基线：`4e3232019`（W3 整改轮端点）。卡：[工作流](ref1-workstream.md)；
> 路线：[§3 W4](selfhost-refactor-roadmap.md)；方案：[P3](../planning/selfhost-refactor-plan.md)；
> 脚本规格：[J-1](ref1-j1-spec.md)；上一波：[W3 报告](ref1-w3-report.md)。
> 后续：R4-1b（方法面）已由 [W4b 报告](ref1-w4b-report.md) 交付（DEV 起草，不签收）；
> 本文件 §4/§7 的「未做」条目保留为上一轮口径。
>
> **REVIEW 附注（2026-12-05）**：本报告 §8 的提交链与红/绿 sha 是 rebase 前旧链；
> 实际链与 `baseline` 映射见 [W4 REV](../reviews/2026-12-05-ref1-w4-rev.md) §4。
> 「不签收」结论不变。

## 0 结论（状态：部分交付，不签收）

W4（P3）共五片；本轮完成 R4-1 的**字段/可见性/入口**部分与 R4-3 全部；
**R4-1 的方法面、R4-2、R4-4 未开工**。因此：

- 不声称「P3 交付」、不声称「W4 完成」，E5-5 尚不成立（`Symbols` 对外方法仍 89）；
- 已完成的两片各有独立红/绿提交、独立验收命令与原始输出（§2、§3）；
- 未开工的片给出下一片的切法与阻塞理由（§4），不写成「历史遗留」。

| 任务 | 内容 | 状态 | 提交 |
| --- | --- | --- | --- |
| R4-1 | `Symbols` 拆 `Scope` + 9 表、不透明、入口化 | **字段/可见性/入口完成；方法面未做** | 红 `0e5272046` / 绿 `cd89b906a` |
| R4-2 | `TBuilder`/`TModule` ≤15 字段 | **未开工**（`TBuilder` 基线已 14；`TModule` 仍 53） | — |
| R4-3 | `Diag` 会话化、错误态可双实例 | **完成** | 红 `75ef035a3` / 绿 `9c4934253` |
| R4-4 | 调用形/类型拼写落 `grammar` 3 类型 | **未开工** | — |
| R4-5 | P3 证据与签收 | **本文件即报告草稿；签收未做** | 本文件 + `186a6d4e8` |

## 1 红证（T-7，先红后绿）

复跑口径：红证取红提交本身（`test(...) 红`）的父提交为 `baseline`，命令与原始
输出见下表；红提交只含夹具与 harness 段，树仍红。

| 片 | baseline | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R4-1 | `4e3232019` | `python3 test/ref1/check_symbols_split.py` | `Symbols is still pub struct`；`Symbols has 60 fields (cap 15)`；`Scope is not declared`；`682 cross-unit Symbols field reads remain` | 1 |
| R4-1 | `4e3232019` | `python3 tools/module_check.py --limits --fields 15 --type Symbols` | `FAIL: frontend/sym/Symbols.h.ct:Symbols fields 60 > 15` | 1 |
| R4-1 | `4e3232019` | `python3 tools/module_check.py --opaque --leaves Symbols` | `FAIL: Symbols is pub struct (fields exported)` | 1 |
| R4-3 | `cd89b906a` | `python3 test/ref1/check_diag_session.py` | `pub entry diag_session_new is missing`；…；`Diag still implements the implicit DiagStore trait` | 1 |
| R4-3 | `cd89b906a` | `sh test/ref1/w4_diag_two_run.sh` | `fixture did not build: w4_diag_two.ct:19:37: error: no function of that name in that namespace` | 1 |

## 2 R4-1 交付（字段/可见性/入口；方法面未做）

**拆分**（`frontend/sym/Symbols.h.ct`）：`pub struct Symbols` 60 字段 →
不透明 `struct Symbols` **9 字段**（9 个按值组合的表记录）。

| 记录 | 字段数 | 内容 |
| --- | ---: | --- |
| `Scope` | 13 | 变量表、作用域栈、闭包表、名字空间/单元/path、errmsg |
| `ParseCtx` | 3 | `self_mode` / `ret_type` / `trait_default` |
| `TypeTable` | 5 | 类型行 + 开放寻址索引 |
| `BareTable` | 3 | 导出类型的裸名表 |
| `AliasTable` | 9 | 单元别名、全局别名、展开链、声明态 |
| `ImportAliasTable` | 3 | `import … as …` 行 |
| `AdtTable` | 12 | trait 表、struct 表、方法注解、内建模板界 |
| `FnRegistry` | 7 | 函数表、泛型实例、内建层基数、atomic 标记 |
| `CNameTable` | 5 | 程序级 `cname` 注册表与索引 |

**入口**：新增 9 个 `sym_*_of` 表入口与 9 个 `sym_alias_*` 类型别名入口；
37 个单元、683 处 `sym-><field>` 直读改走入口，19 处 `sym-><alias method>`
调用改走入口。`direct_read` 的 `->sym->` 由 634 行降为 **0**。

**行为**：新旧编译器对同一源码发射逐字节相同；J-7 3/3；seed 两轮。

**未完成（不声称）**：`Symbols` 仍是 `use SymbolOps, TypeAliasOps`（89 方法），
路线要求的「对外 ≤10 方法」**未达成**。原因是方法面要按表把手写实现迁到 9 个
记录上（每记录 1 个 trait、`owner` 回指），属独立一片，见 §4 的 R4-1b 切法。

## 3 R4-3 交付（会话化；两实例）

- `trait DiagStore` 与隐式接收者退场：28 个方法改为 `static diag_<name>(struct
  Diag *self, …)`；`ct_*` 包装器显式传 `&g_diag`，签名不变。
- 会话入口：`diag_session_new` / `diag_session_free` / `diag_session_reset` /
  `diag_session_sem_error` / `diag_session_nsem` / `diag_session_nwarn`；
  `struct Diag` 不透明（11 字段）。
- 双实例证据：`test/ref1/w4_diag_two.ct` 断言 A=2、B=1、A 复位后 B 仍 1、
  `ct_diag_nsem()=0`；`test/ref1/w4_diag_two_run.sh` 退出 0。
- W4 函数上限：`diag_emit` 310 → 拆出 `diag_emit_json`（195 行），余 114 行。
- 行为：342 诊断逐字、emit goldens 4/4 不变。

## 4 未开工片：切法与阻塞

**R4-2（`TModule` 53 → ≤15；`TBuilder` 已 14 字段、最大函数 292 行）**。
`TModule` 的字段直读共 1,342 处，接收者名有 `self` / `w->l` / `m` / `w->m` /
`s` / `l` / `b` / `tb->m` 等 14 种，其中多数是 `struct TModule *` 的局部别名。
与 `Symbols` 不同（接收者名统一以 `sym` 结尾），这一片必须先做逐单元接收者
类型判定，否则机械替换会改错对象。建议切两片：

1. R4-2a（S）：`stats_*`（10 字段）与 `files`（3 字段）拆成 `TirStats` /
   `TirFiles` 两个 ≤15 记录，`TModule` 53 → 41；
2. R4-2b（M）：13 个池按「声明/体/ADT」拆 `TirPools`（15）/`TirBody`（15）/
   `TirAdt`（9），`TModule` → 7；每片先加字段夹具再动代码。

**R4-1b（方法面）**：按 9 个记录建 9 个 trait（各 ≤10 方法），`Symbols` 只留
组合字段与 ≤10 个入口方法；方法体内的字段引用按所属记录改 `self->field`，
跨记录改 `self->owner-><record>.field`。需要先加「`Symbols` 方法 ≤10」夹具。

**R4-4（调用形/类型拼写落 `grammar` 3 类型）**：R3-2 已把 `Parser` 拆到
≤20 字段，调用形与类型拼写的 parse 段可直接提升为 3 个 grammar 类型；本轮
未动，下一轮从 `ExprTypeParse` / 调用形判定两处切。

## 5 门禁与度量（本报告提交时）

| 门禁/度量 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 全套 | `sh test/ref1/run.sh` | **87 passed / 0 failed** |
| J-7 | `bash test/ref1/j7_baseline.sh <新编译器>` | **3/3**（342 诊断逐字、`--types` 58、emit goldens 4/4） |
| seed | `bash selfhost/check-seed.sh` | **两轮逐字节 + 手改负例红** |
| 模块声明 | `python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv` | 绿（107 单元 / 19 声明 / 1 基线环） |
| 类型清单 | `python3 tools/module_check.py --types --expect 258` | 绿（249 → 258，+9 记录） |
| 不透明 | `python3 tools/module_check.py --opaque --leaves Symbols` | 绿 |
| 类型上限 | `python3 tools/module_check.py --limits --fields 15 --type Symbols --type Scope … --type CNameTable` | 绿（`Symbols` 9、各记录 ≤13） |
| 直读棘轮 | `python3 tools/direct_read_check.py --check --max 5500` | 绿（2,261/5,500；`->sym->` 0） |
| 函数上限 | `python3 tools/fn_size.py --prefix diag_,sym_*_of,sym_alias_ --max 300` | 绿（触及函数全 ≤300） |
| dogfood | `python3 tools/dogfood_metrics.py --check` | 绿（19 域） |
| p88 度量 | `bash test/ast/p88_metrics.sh <新编译器>` | 9/9（发射 C 133,016 → 134,004） |
| 分层 | `python3 tools/layering_check.py --check` | 绿 |
| unit-name | `sh selfhost/unit-name-lint.sh --recursive --baseline tools/ref1-unit-name-baseline.tsv selfhost/ct-ast` | 绿（`Symbols.h.ct` 30 → 39，9 个记录同单元） |
| 全量 | `bash selfhost/check-all.sh`（`TMPDIR=/tmp/ref1w4tmp`） | **OK（10 硬门禁全绿）**，见 §8 |

## 6 注意事项（复跑口径）

- `check-all` 必须用**仓库外**的 TMPDIR（如 `TMPDIR=/tmp/ref1w4tmp`）。把
  TMPDIR 放进仓库内时，`test/c-boundary-wrap.sh` 的临时夹具白名单不生效，
  会把 `#include` 夹具判成 strict 边界错误（`raw cap`、`borrow *`、`leak_json`
  等一串假红）；换 `/tmp` 后消失。这是复跑环境问题，不是代码回归。
- 度量文档 `docs/history/p88_metrics.md` 的 `emitted_after` 随两片各自更新
  （R4-1 `+1039`、R4-3 `-51`），每次都在同一提交内。
- 版本保持 `1.3.1`；不 bump、不 tag、不 push；不写被撤销的版本口径与 phase 号。

## 7 未完成清单（交下一轮）

| # | 项 | 现状 | 下一片 |
| --- | --- | --- | --- |
| 1 | `Symbols` 对外方法 ≤10 | 89 方法未迁 | R4-1b |
| 2 | `TModule` ≤15 字段 | 53 字段未拆 | R4-2a/R4-2b |
| 3 | 调用形/类型拼写落 `grammar` | 未开工 | R4-4 |
| 4 | R4-5 签收 | 本报告草稿；VERIFY/EDITOR 未签 | — |

## 8 验证终态（2026-12-05，`TMPDIR=/tmp/ref1w4tmp`）

R4-1 的 selftest 锚点随拆分更新（`186a6d4e8`）后，全量复跑通过：

| 项 | 原始输出 |
| --- | --- |
| `check-all` | `check-all: OK (10 hard gates green)` |
| 门禁 1 L0 | `summary: 165 passed, 0 failed` |
| 门禁 7 pkg | `summary: 165 passed, 0 failed` |
| 门禁 8 AST | `summary: 1845 passed, 0 failed, 6 skipped` |
| 门禁 9 warnings | 绿（生成 C `-Wall -Wextra` 零警告） |
| 门禁 10 semantics | 绿 |
| 门禁 11 docs | `check-docs: OK (5377 relative links in 588 files, v1.3.1, 10 hard gates, …)` |
| 门禁 12 goldens | 绿（4/4） |
| 门禁 13 seed | `check-seed: OK (104 .c + 106 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| 门禁 14 security | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| 门禁 15 `--lib` | 绿 |
| sanitizer | `check-sanitizers: OK (711 checks, no sanitizer report)` |
| REF-1 全套 | `test/ref1: 87 passed, 0 failed` |

**提交链（`4e3232019` 之后，均不 push、不改版本、不打 tag）**：

```console
$ git log --oneline 4e3232019..HEAD
186a6d4e8 fix(ref1): R4-1 sym_layout selftest 锚点随 Symbols 拆分更新
ed51c8c3b docs(ref1): W4（P3）状态报告草稿（不签收）
9c4934253 feat(diag): R4-3 `Diag` 会话化，错误态可双实例
75ef035a3 test(ref1): R4-3 红
cd89b906a feat(symbols): R4-1 `Symbols` 拆为 Scope + 9 表，记录不透明
0e5272046 test(ref1): R4-1 红
```

红/绿父子关系：`0e5272046` → `cd89b906a`、`75ef035a3` → `9c4934253`；
两条 `test(...) 红` 的 `baseline`（`4e3232019` / `cd89b906a`）均为对应实现提交的
父提交。
