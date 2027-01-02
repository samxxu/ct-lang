# REF-1 W4（P3）状态报告：符号 / 影子 IR / 诊断（**W4「P3 交付」（记录式）**）

> 中文 · 性质：**W4（P3）的状态与证据**。按 J-12 §3.1.3 的单会话记录式签收：
> VERIFY/EDITOR/REQ 三行由 DEV 按证据记录；**用户已于 2026-12-05 补签
> W4「P3 交付」，W5 可开工**；D-046 仍待单独补签。本报告写
> **W4「P3 交付」（记录式）**，**不写「W4 收口」**。REF-1 归 `v1-PH-3`
> 第三阶段维护工作流；版本保持 **`1.3.1`**，本波**不 bump、不 tag、不 push**。
> 基线：`4e3232019`（W3 整改轮端点）。卡：[工作流](ref1-workstream.md)；
> 路线：[§3 W4](selfhost-refactor-roadmap.md)；方案：[P3](../planning/selfhost-refactor-plan.md)；
> 脚本规格：[J-1](ref1-j1-spec.md)；上一波：[W3 报告](ref1-w3-report.md)。
> 后续：R4-1b 见 [W4b 报告](ref1-w4b-report.md)；R4-2a/R4-2b/R4-4 见
> [W4c 报告](ref1-w4c-report.md)。回滚演练见 [回滚演练](ref1-w4-rollback.md)；
> T-7 映射见 [baseline 映射](ref1-w4-t7-baseline-map.tsv)。
>
> **T-7 `baseline` 映射（2026-12-05）**：3 个红提交 message 里的 `baseline:`
> 指向 rebase 前并行链（非 `HEAD` 祖先）；**不重写提交信息**（PN-5 / 6.6 T-7），
> 按实际父提交映射（R4-2b→`dc0ba4626`、R4-3→`98fa82e20`、R4-4→`b6ef1326a`）。
> 父子 6/6、红证复跑 6/6 rc=1 保持。REVIEW 原始记录见
> [W4 REV](../reviews/2026-12-05-ref1-w4-rev.md) §4。

## 0 结论（状态：R4-1…R4-5 交付，**W4「P3 交付」（记录式）**）

W4（P3）五片全部交付：R4-1（字段/可见性/入口）、R4-1b（方法面）、R4-2a/R4-2b、
R4-3、R4-4；R4-5 为证据与记录式签收。因此：

- E5-5 的机械判据成立（`Symbols` 9 字段 / 10 方法、`TModule` 6 字段、
  `Symbols` 不透明）；REVIEW 2026-12-05 已独立复核通过；
- 6 个任务各有独立红/绿提交、独立验收命令与原始输出；3 个旧 `baseline` 按
  §1 的映射表以实际父提交入证；
- 按 J-12 §3.1.3 做记录式签收：**只写「P3 交付」，不写「W4 收口」**；
  用户补签 2026-12-05 已落，W5 可开工；D-046 仍待单独补签。

| 任务 | 内容 | 状态 | 提交（红 / 绿） |
| --- | --- | --- | --- |
| R4-1 | `Symbols` 拆 `Scope` + 9 表、不透明、入口化 | **完成** | `8c2caa2b7` / `98fa82e20`（+ 修 `acffbeade`） |
| R4-1b | `SymbolOps` 87 方法拆 9 个记录 trait，`Symbols` ≤10 方法 | **完成** | `acb989e45` / `d12ffb516` |
| R4-2a | `TModule` 统计/文件表拆 `TirStats`/`TirFiles`（53 → 42） | **完成** | `25a69dd5d` / `dc0ba4626` |
| R4-2b | 十三池拆 `TirPools`/`TirBody`/`TirAdt`（42 → 6） | **完成** | `85727fab1` / `b6ef1326a` |
| R4-3 | `Diag` 会话化、错误态可双实例 | **完成** | `66bff813e` / `8e9d9e550` |
| R4-4 | 调用形/类型拼写/优先级链落 `grammar` 3 类型 | **完成** | `a113bcba0` / `5c741047f` |
| R4-5 | P3 证据、T-7 映射、回滚演练、记录式签收 | **完成（记录式）** | 本文件 + 三份附证 |

## 1 红证（T-7，先红后绿）

复跑口径：红证取红提交本身（`test(...) 红`）的父提交为 `baseline`，命令与原始
输出见下表；红提交只含夹具与 harness 段，树仍红。3 个 message `baseline:` 指向
rebase 前旧链的，按 [映射表](ref1-w4-t7-baseline-map.tsv) 用**实际父提交**入证；
提交信息不改写（PN-5 / 6.6 T-7）。红树复跑 6/6 rc=1。

| 片 | baseline（实际父提交） | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R4-1 | `4e3232019` | `python3 test/ref1/check_symbols_split.py` | `Symbols is still pub struct`；`Symbols has 60 fields (cap 15)`；`Scope is not declared`；`682 cross-unit Symbols field reads remain` | 1 |
| R4-1 | `4e3232019` | `python3 tools/module_check.py --limits --fields 15 --type Symbols`；`--opaque --leaves Symbols` | `Symbols fields 60 > 15`；`Symbols is pub struct (fields exported)` | 1 |
| R4-1b | `14836525a` | `python3 test/ref1/check_symbols_methods.py` | `Symbols has 89 methods (cap 10)`；`trait SymbolOps still exists`；`0 traits are hosted by the nine records, expected 9` | 1 |
| R4-2a | `e65f70f27` | `python3 test/ref1/check_tmodule_split.py --slice a` | `TirStats is not declared`；`TModule has 53 fields (R4-2a cap 42)`；`25 direct TModule stats/files reads remain` | 1 |
| R4-2b | `dc0ba4626`（message `5735a33c1`） | `python3 test/ref1/check_tmodule_split.py --slice b` | `TModule has 42 fields (cap 15)`；`TirPools/TirBody/TirAdt is not declared`；`669 direct TModule field reads remain` | 1 |
| R4-3 | `98fa82e20`（message `cd89b906a`） | `python3 test/ref1/check_diag_session.py` | `pub entry diag_session_new is missing`；…；`Diag still implements the implicit DiagStore trait` | 1 |
| R4-3 | `98fa82e20` | `sh test/ref1/w4_diag_two_run.sh` | `fixture did not build: w4_diag_two.ct:19:37: error: no function of that name in that namespace` | 1 |
| R4-4 | `b6ef1326a`（message `51492bda5`） | `python3 test/ref1/check_grammar_types.py` | `TypeSpelling/CallSite/PrecedenceChain is not declared`；`153 direct type_parse field reads`；`104 direct call_check field reads`；`3 bare precedence-depth reads` | 1 |

## 2 R4-1 交付（字段/可见性/入口）

**拆分**（`frontend/sym/Symbols.h.ct`）：`pub struct Symbols` 60 字段 →
不透明 `struct Symbols` **9 字段**（9 个按值组合的表记录）。

| 记录 | 字段数（含 `owner`） | 内容 |
| --- | ---: | --- |
| `Scope` | 14 | 变量表、作用域栈、闭包表、名字空间/单元/path、errmsg |
| `ParseCtx` | 4 | `self_mode` / `ret_type` / `trait_default` |
| `TypeTable` | 6 | 类型行 + 开放寻址索引 |
| `BareTable` | 4 | 导出类型的裸名表 |
| `AliasTable` | 10 | 单元别名、全局别名、展开链、声明态 |
| `ImportAliasTable` | 4 | `import … as …` 行 |
| `AdtTable` | 13 | trait 表、struct 表、方法注解、内建模板界 |
| `FnRegistry` | 8 | 函数表、泛型实例、内建层基数、atomic 标记 |
| `CNameTable` | 6 | 程序级 `cname` 注册表与索引 |

**入口**：新增 9 个 `sym_*_of` 表入口与 9 个 `sym_alias_*` 类型别名入口；
37 个单元、683 处 `sym-><field>` 直读改走入口，19 处 `sym-><alias method>`
调用改走入口。`direct_read` 的 `->sym->` 由 634 行降为 **0**。

**方法面（R4-1b）**：`trait SymbolOps` 的 87 个方法拆成 9 个记录 trait（每个
≤10 方法），`Symbols` 只留 `use TypeAliasOps`（10 方法）；每个记录带
`struct Symbols *owner` 回指。详见 [W4b 报告](ref1-w4b-report.md)。

**行为**：新旧编译器对同一源码发射逐字节相同；J-7 3/3；seed 两轮。

## 3 R4-3 交付（会话化；两实例）

- `trait DiagStore` 与隐式接收者退场：28 个方法改为 `static diag_<name>(struct
  Diag *self, …)`；`ct_*` 包装器显式传 `&g_diag`，签名不变。
- 会话入口：`diag_session_new` / `diag_session_free` / `diag_session_reset` /
  `diag_session_sem_error` / `diag_session_nsem` / `diag_session_nwarn`；
  `struct Diag` 不透明（11 字段）。
- 双实例证据：`test/ref1/w4_diag_two.ct` 断言 A=2、B=1、A 复位后 B 仍 1、
  `ct_diag_nsem()=0`；`test/ref1/w4_diag_two_run.sh` 退出 0。
- W4 函数上限：`diag_emit` 310 → 116 行，拆出 `diag_emit_json` 200 行
  （`fn_size` 口径，均 ≤300）。
- 行为：342 诊断逐字、emit goldens 4/4 不变。

## 4 切片与依赖（全部交付）

**R4-2（`TModule` 53 → 6 字段；`TBuilder` 14 字段、48 函数最大 292 行）**。
接收者名有 `self` / `w->l` / `m` / `w->m` / `s` / `l` / `b` / `tb->m` 等 14 种，
多数是 `struct TModule *` 的局部别名；必须先做逐单元接收者类型判定，否则机械
替换会改错对象。两片：

1. R4-2a（S）：`stats_*`（10 字段）与 `files`（3 字段）拆成 `TirStats` /
   `TirFiles`，`TModule` 53 → 42；
2. R4-2b（M）：13 个池按「声明/体/ADT」拆 `TirPools`（15）/`TirBody`（15）/
   `TirAdt`（9），`TModule` → 6（`pools`/`body`/`adt`/`files`/`graph`/`stats`）。

**R4-2 口径（2026-12-05 更正）**：早先写的「1,342 处直读」是**字段名裸计数**
（`-><field>` 全树命中，不做接收者类型判定），**不能机械替换**。最终夹具复算：
`e65f70f27` 上 53 个字段名的裸计数为 **1,405**（红证阶段未跳过
`RuntimeAmalgam.h.ct`、未排除取址时为 **694 = 25 + 669**）；收紧后的最终夹具为
**635 = 23（stats/files）+ 612（pools/body/adt/graph）**。R4-2a 后 `0 + 612`，
R4-2b 后 `0`。其余同名字段属于 `LModule`、`ct_amal_merge` 与行记录；按字段名
批量替换会改错对象。详见 [W4c §2](ref1-w4c-report.md) 与 [W4 REV §3](../reviews/2026-12-05-ref1-w4-rev.md)。

**R4-4（调用形/类型拼写落 `grammar` 3 类型）**：`TypeSpelling`（14）、
`CallSite`（13）、`PrecedenceChain`（2）落在既有 `grammar` 模块，宿主只留入口；
260 处直读入口化。见 [W4c §3](ref1-w4c-report.md)。

**回滚**：6/6 任务可按「一对提交」单批 `git revert`；R4-2a 需等 R4-2b、R4-1 需等
R4-1b（批次边界）。证据见 [回滚演练](ref1-w4-rollback.md)。

## 5 门禁与度量（W4 终态）

| 门禁/度量 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 全套 | `sh test/ref1/run.sh` | **98 passed / 0 failed** |
| J-7 | `bash test/ref1/j7_baseline.sh <新编译器>` | **3/3**（342 诊断逐字、`--types` 58、emit goldens 4/4） |
| seed | `bash selfhost/check-seed.sh` | **两轮逐字节 + 手改负例红**（107 .c + 109 .h） |
| 模块声明 | `python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv` | 绿（110 单元 / 19 声明 / 1 基线环） |
| 类型清单 | `python3 tools/module_check.py --types --expect 266` | 绿（249 → 266，+9 符号记录 / +2 tir / +3 grammar） |
| 不透明 | `python3 tools/module_check.py --opaque --leaves Symbols` | 绿（`Symbols` 9 字段、0 方法面外露） |
| 类型上限 | `python3 tools/module_check.py --limits --fields 15 --methods 10 --type Symbols --type TModule …` | 绿（`Symbols` 9/10；`TModule` 6；9 记录 ≤14；`Tir*` 与 3 grammar 记录 ≤15） |
| 直读棘轮 | `python3 tools/direct_read_check.py --check --max 5500` | 绿（2,261/5,500；`->sym->` 0） |
| 函数口径 | `python3 tools/fn_size.py --all --max 300` | 本波新增/改名 31 个最大 200；14 个存量 >300 函数被机械改写（行数未增），按 W3 [D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 的机械 call-site 先例**不计入「本波函数」**（EDITOR/REQ 记录式裁定）；全树 21 个 >300 归 W5/W6 |
| dogfood | `python3 tools/dogfood_metrics.py --check` | 绿（19 域） |
| p88 度量 | `bash test/ast/p88_metrics.sh <新编译器>` | 9/9（W4 终值发射 C 134,660 → 135,802；R4-1/R4-3 两片中间值 133,016 → 134,004） |
| 分层 | `python3 tools/layering_check.py --check` | 绿 |
| unit-name | `sh selfhost/unit-name-lint.sh --recursive --baseline tools/ref1-unit-name-baseline.tsv selfhost/ct-ast` | 绿（`Symbols.h.ct` 30 → 39，9 个记录同单元） |
| check-ast | `bash selfhost/check-ast.sh` | **1845 passed / 0 failed / 6 skipped** |
| 全量 | `bash selfhost/check-all.sh`（`TMPDIR=/tmp/ref1w4fix-tmp`） | **OK（10 硬门禁全绿）**，见 §8 |

## 6 注意事项（复跑口径）

- `check-all` 必须用**仓库外**的 TMPDIR（如 `TMPDIR=/tmp/ref1w4fix-tmp`）。把
  TMPDIR 放进仓库内时，`test/c-boundary-wrap.sh` 的临时夹具白名单不生效，
  会把 `#include` 夹具判成 strict 边界错误（`raw cap`、`borrow *`、`leak_json`
  等一串假红）；换 `/tmp` 后消失。这是复跑环境问题，不是代码回归。
- `TModule` 直读口径复算：`git archive e65f70f27 | tar -x -C <tmp>` 后，用
  [W4c §2](ref1-w4c-report.md) 的接收者判定夹具复算，最终夹具
  `23 (stats/files) + 612 (pools/body/adt/graph) = 635`；`694 = 25 + 669` 是收紧前
  的红证计数，1,405 是同基线的字段名裸计数，1,342 是更早的裸计数值，后两者都
  不能当作接收者判定数。
- 度量文档 `docs/history/p88_metrics.md` 的 `emitted_after` 随各片更新；R4-3 注的
  中间值已按提交正文改为 `134055 -> 134004`（-51），见 §9。
- 版本保持 `1.3.1`；不 bump、不 tag、不 push；不写被撤销的版本口径与 phase 号。

## 7 交付与遗留

| # | 项 | 现状 | 去向 |
| --- | --- | --- | --- |
| 1 | `Symbols` 9 字段 / 10 方法 | 已交付（R4-1 + R4-1b） | — |
| 2 | `TModule` 6 字段 | 已交付（R4-2a + R4-2b） | — |
| 3 | 调用形/类型拼写落 `grammar` | 已交付（R4-4） | — |
| 4 | R4-5 签收 | 本报告 + 映射表 + 回滚演练；记录式三行已落 | 用户 2026-12-05 补签（D-046 另待） |
| 5 | 全树 21 个 >300 函数、`Emitter`/`Lower` 等 | W4 范围外 | W5/W6 |

## 8 验证终态（2026-12-05，`TMPDIR=/tmp/ref1w4fix-tmp`）

| 项 | 原始输出 |
| --- | --- |
| `check-all` | `check-all: OK (10 hard gates green)` |
| 门禁 1 L0 | `summary: 165 passed, 0 failed` |
| 门禁 7 pkg | `summary: 165 passed, 0 failed` |
| 门禁 8 AST | `summary: 1845 passed, 0 failed, 6 skipped` |
| 门禁 9 warnings | 绿（生成 C `-Wall -Wextra` 零警告；723 ok） |
| 门禁 10 semantics | 绿（24 assertions） |
| 门禁 11 docs | `check-docs: OK (... v1.3.1, 10 hard gates ...)` |
| 门禁 12 goldens | 绿（25/25；emit 4/4） |
| 门禁 13 seed | `check-seed: OK (107 .c + 109 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| 门禁 14 security | `security probes: 10 PASS, 0 EXPECTED-FAIL` |
| 门禁 15 `--lib` | 绿（27 checks） |
| sanitizer | `check-sanitizers: OK (711 checks, no sanitizer report)` |
| REF-1 全套 | `test/ref1: 98 passed, 0 failed` |

**提交链（`4e3232019` 之后，均不 push、不改版本、不打 tag；实际链）**：

```console
$ git log --oneline 4e3232019..HEAD
d904855d0 docs(ref1): W4 P3 独立复核报告与治理状态
a1f54c346 docs(ref1): W4c 状态报告
5c741047f feat(grammar): R4-4 调用形/类型拼写/优先级链落 3 个 grammar 记录
a113bcba0 test(ref1): R4-4 红
b6ef1326a feat(tir): R4-2b `TModule` 十三池拆 TirPools/TirBody/TirAdt（42 → 6 字段）
85727fab1 test(ref1): R4-2b 红
dc0ba4626 feat(tir): R4-2a `TModule` 统计/文件表拆 TirStats/TirFiles（53 → 42 字段）
25a69dd5d test(ref1): R4-2a 红
e65f70f27 docs(ref1): W4b（R4-1b）状态报告
d12ffb516 feat(symbols): R4-1b SymbolOps 87 方法拆为 9 个记录 trait
acb989e45 test(ref1): R4-1b 红
14836525a docs(ref1): W4 报告补验证终态
acffbeade fix(ref1): R4-1 sym_layout selftest 锚点随 Symbols 拆分更新
5f7c90117 docs(ref1): W4（P3）状态报告草稿
8e9d9e550 feat(diag): R4-3 `Diag` 会话化，错误态可双实例
66bff813e test(ref1): R4-3 红
98fa82e20 feat(symbols): R4-1 `Symbols` 拆为 Scope + 9 表，记录不透明
8c2caa2b7 test(ref1): R4-1 红
```

红/绿父子关系 **6/6**：`8c2caa2b7`→`98fa82e20`、`acb989e45`→`d12ffb516`、
`25a69dd5d`→`dc0ba4626`、`85727fab1`→`b6ef1326a`、`66bff813e`→`8e9d9e550`、
`a113bcba0`→`5c741047f`。3 个 message `baseline:` 为旧链，按
[映射表](ref1-w4-t7-baseline-map.tsv) 的实际父提交入证（不重写历史）。

> 本记录式签收提交为 `a4c79a0f0`（`docs(ref1): W4 P3 记录式签收…`，2026-12-05）；
> 上面的链止于复核轮 `d904855d0`，报告自身不列入链。

## 9 J-12 记录式签收与口径更正

按 J-12 §3.1.3：本仓 `single-session-workflow`，标 `self-review`；下列三行由 DEV
按证据记录，**不冒充自然人签名**；用户补签 2026-12-05 已落，D-046 仍待。

| 席位 | 记录式签收（2026-12-05） | 证据 |
| --- | --- | --- |
| VERIFY | 红/绿父子 **6/6**；红树复跑 **6/6 rc=1**；单批回滚 **6/6**；`check-all` 10 道、REF-1 98/0、J-7 3/3 | 本报告 §1/§8、[回滚演练](ref1-w4-rollback.md) |
| EDITOR | 6 任务路径集合 ⊆ 声明范围（`selfhost/ct-ast`、`bootstrap`、`test/ref1`、`tools/ref1-*baseline.tsv`、`tools/sym_layout_check.py`、`docs/history`）；T-7 映射接受；R4-2 口径改 635；函数 ≤300 按 W3 D-046 机械 call-site 先例 | §4、§5、[映射表](ref1-w4-t7-baseline-map.tsv) |
| REQ | 版本保持 **`1.3.1`**；不 bump/tag/push；342 诊断裁定不变；工作流卡/治理/roadmap 同步 | [工作流](ref1-workstream.md)、[治理](ref1-governance.md)、[roadmap](../roadmap.md) |

**状态：W4「P3 交付」（记录式，2026-12-05；用户补签 2026-12-05）**。不写「W4 收口」；W5 可开工。

> **用户补签（2026-12-05）**：用户确认 W4「P3 交付」成立，W5 可开工；
> 本报告与[治理表](ref1-governance.md) §3.2 同步该事实。D-046 仍待单独补签。

口径更正（B4/B6）：R4-2 的 1,342/1,405/694 统一按最终夹具 **635 = 23 + 612**
表述；`p88_metrics.md` 的 R4-3 注由 `133998` 改为 `134004`（-51，与提交正文
一致）。

## 10 回滚演练

6 个任务各以「红 + 绿」为一对提交，在仓库外 clone 做单批 `git revert`：
newest-first 顺序 6/6 干净，每步构建成功、`--emit-c` 与树内 bootstrap 逐字节一致、
REF-1 全绿。只回滚代码时，源码/夹具/seed/tools/p88 与 `4e3232019` 的差异为空；
门禁 11 docs 会因保留的 W4 报告仍链接被回滚文件而红（其余 9 道绿）。再做全波回滚
（连 5 个 W4 文档提交一起）后树与 `4e3232019` 逐字节相同，`check-all` 10 道绿。
单独可回滚 R4-4；R4-2b/R4-1b/R4-3 源码面可单独；R4-2a 需等 R4-2b、R4-1 需等
R4-1b。详见 [回滚演练](ref1-w4-rollback.md)。

> 版本保持 `1.3.1`；本报告与附证不 bump、不 tag、不 push。
