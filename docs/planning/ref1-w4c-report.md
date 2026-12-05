# REF-1 W4c（P3）状态报告：`TModule` 拆记录 + 调用形/类型拼写落 grammar（**W4「P3 交付」（记录式）**）

> 中文 · 性质：**W4c（R4-2a/R4-2b/R4-4）的状态与证据**。按 J-12 §3.1.3 的单会话
> 记录式签收：三行由 DEV 按证据记录，自然人/用户补签待。本文件写
> **W4「P3 交付」（记录式）**，**不写「W4 收口」**。REF-1 归
> [v1-PH-3](../phases/v1-PH-3/card.md) 第三阶段维护工作流；版本保持 **`1.3.1`**，
> 本波**不 bump、不 tag、不 push**。
> 基线：`e65f70f27`；卡：[工作流](ref1-workstream.md)；路线：[§3 W4](selfhost-refactor-roadmap.md)；
> 上一波：[W4 报告](ref1-w4-report.md) · [W4b 报告](ref1-w4b-report.md)。
> T-7 映射：[baseline 映射](ref1-w4-t7-baseline-map.tsv)；回滚：
> [演练](ref1-w4-rollback.md)。
>
> **T-7 映射（2026-12-05）**：R4-2b/R4-4 红提交 message 里的 `baseline:` 是 rebase
> 前旧链（`5735a33c1` / `51492bda5`），实际父提交分别为 `dc0ba4626` / `b6ef1326a`；
> 不重写提交信息，按映射入证。§2 口径已按最终夹具更正为 635 = 23 + 612。

## 0 结论（状态：R4-2a / R4-2b / R4-4 交付，**W4「P3 交付」（记录式）**）

本轮完成 W4 剩下的三片：

| 任务 | 内容 | 状态 | 提交（红 / 绿） |
| --- | --- | --- | --- |
| R4-2a | `TModule` 的统计与文件表拆 `TirStats` / `TirFiles`，53 → 42 字段 | **完成（记录式）** | `25a69dd5d` / `dc0ba4626` |
| R4-2b | 十三张池拆 `TirPools` / `TirBody` / `TirAdt`，42 → **6** 字段 | **完成（记录式）** | `85727fab1` / `b6ef1326a` |
| R4-4 | 调用形 / 类型拼写 / 优先级链落 `grammar` 三个记录 | **完成（记录式）** | `a113bcba0` / `5c741047f` |
| R4-5 | P3 证据与记录式签收 | 已落（用户/自然人补签待） | 本文件 + 三份附证 |

`TModule` 最终只组合 `pools` / `body` / `adt` / `files` / `graph` / `stats`
六个链接，所有记录 ≤15 字段；`TBuilder` 14 字段、0 个 impl 方法、48 个自由函数
最大 292 行（≤300）。R4-4 的三个记录仍在 module `grammar`（`frontend/parse`），
模块归属未改。

## 1 红证（T-7，先红后绿）

红证取各 `test(...) 红` 提交本身；`baseline` 为对应实现提交的**实际父提交**
（R4-2b/R4-4 的 message 旧链按映射表替换，不重写历史），命令与原始输出如下。

| 片 | baseline（实际父提交） | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R4-2a | `e65f70f27` | `python3 test/ref1/check_tmodule_split.py --slice a` | `TirStats is not declared`；`TModule has 53 fields (R4-2a cap 42)`；`25 direct TModule stats/files reads remain` | 1 |
| R4-2a | `e65f70f27` | `sh test/ref1/run.sh R4-2a` | `test/ref1: 0 passed, 3 failed` | 1 |
| R4-2b | `dc0ba4626`（message `5735a33c1`） | `python3 test/ref1/check_tmodule_split.py --slice b` | `TModule has 42 fields (cap 15)`；`TirPools/TirBody/TirAdt is not declared`；`669 direct TModule field reads remain` | 1 |
| R4-2b | `dc0ba4626` | `sh test/ref1/run.sh R4-2b` | `test/ref1: 0 passed, 3 failed` | 1 |
| R4-4 | `b6ef1326a`（message `51492bda5`） | `python3 test/ref1/check_grammar_types.py` | `TypeSpelling/CallSite/PrecedenceChain is not declared`；`153 direct type_parse field reads`；`104 direct call_check field reads`；`3 bare precedence-depth reads` | 1 |
| R4-4 | `b6ef1326a` | `sh test/ref1/run.sh R4-4` | `test/ref1: 0 passed, 2 failed` | 1 |

## 2 R4-2 交付（`TModule` 53 → 6 字段）

**R4-2a**（[TModuleTypes.h.ct](../../selfhost/ct-ast/backend/tir/TModuleTypes.h.ct)）：
`TirStats`（10：四个覆盖计数、五个累计量、`stat_ms`）与 `TirFiles`
（3：`files`/`nfiles`/`fcap`）按值组合；`TModule` 53 → 42 字段。

**R4-2b**：十三个行池按「声明 / 体 / ADT」拆：

| 记录 | 字段数 | 内容 |
| --- | ---: | --- |
| `TirPools` | 15 | unit / decl / type / expr / stmt 五张池 |
| `TirBody` | 15 | scope / var / cleanup / inst / member 五张池 |
| `TirAdt` | 9 | struct / adt / root 三张池 |
| `TModule` | **6** | `pools` / `body` / `adt` / `files` / `graph` / `stats` |

53 个基线叶子字段逐一保留、无重复；新增入口 `tmod_stats` / `tmod_files` /
`tmod_pools` / `tmod_body` / `tmod_adt` / `tmod_graph`，`m->field` 与
`self->field` 的 TModule 直读归零。

**关于直读口径（2026-12-05 更正）**。早先写的「1,342 处直读」是**字段名裸计数**
（树内 `-><field>` 命中，不做接收者类型判定），**不能机械替换**；同一基线
`e65f70f27` 用最终夹具复算，53 个字段名的裸计数为 **1,405**。红证阶段（夹具尚未
跳过 `RuntimeAmalgam.h.ct`、未排除 `&self->files` 这类取址）为 **694 = 25 + 669**，
是收紧前的计数。**最终夹具口径为 635 = 23（stats/files）+ 612（pools/body/adt/
graph）**；R4-2a 后 `0 + 612`，R4-2b 后 `0`。

裸计数里其余同名字段属于 `LModule`、`ct_amal_merge` 或行记录（例如 `m->decls`
在 `RuntimeAmalgam.h.ct` 是 `ct_amal_merge.decls`），所以按字段名批量替换会改错
对象；必须按接收者类型判定后再入口化。`RuntimeAmalgam.h.ct` 的 `m` 保留原读法，
夹具显式跳过该单元。复算见 [W4 REV §3](../reviews/2026-12-05-ref1-w4-rev.md)。

## 3 R4-4 交付（3 个 grammar 记录）

| 记录 | 字段数 | 宿主 | 内容 |
| --- | ---: | --- | --- |
| `TypeSpelling`（[TypeSpelling.h.ct](../../selfhost/ct-ast/frontend/parse/TypeSpelling.h.ct)） | 14 | `ct_ExprTypeParse` | 函数指针名/维度、functor 深度、`atomic`/trait 标志、声明前缀、实例拼写、限定路径 scratch、泛型界、裸 tag、`sizeof` 标志 |
| `CallSite`（[CallSite.h.ct](../../selfhost/ct-ast/frontend/parse/CallSite.h.ct)） | 13 | `ct_ExprCallCheck` | 直接调用 io 表、调用位置、实参位置帧、fn-value 标志 |
| `PrecedenceChain`（[PrecedenceChain.h.ct](../../selfhost/ct-ast/frontend/parse/PrecedenceChain.h.ct)） | 2 | `Expr` | 递归深度与 1024 上限 |

`ct_ExprTypeParse` 只留 `e` + `spelling`，`ct_ExprCallCheck` 只留 `e` + `site`，
`Expr` 的 `int depth` 换为 `struct PrecedenceChain prec`；入口为
`expr_type_spelling` / `expr_call_site` / `expr_prec`（[ExprCore.h.ct](../../selfhost/ct-ast/frontend/parse/ExprCore.h.ct)）。
三记录加入既有 [grammar module.toml](../../selfhost/ct-ast/frontend/parse/module.toml)
的 `owns` / `types`，未新建模块、未改模块归属。260 处直读入口化
（类型拼写 153、调用形 104、优先级链 3）。

## 4 门禁与度量（本报告提交时）

| 门禁/度量 | 命令 | 结果 |
| --- | --- | --- |
| 全量硬门禁 | `TMPDIR=/tmp/ref1w4c-tmp bash selfhost/check-all.sh` | **`check-all: OK (10 hard gates green)`** |
| 门禁 1 L0 | `./test/run.sh` | `4 passed, 0 failed` |
| 门禁 7 pkg | `bash test/pkg/run.sh` | `165 passed, 0 failed` |
| 门禁 8 AST | `bash selfhost/check-ast.sh` | `1845 passed, 0 failed, 6 skipped` |
| 门禁 9 warnings | `bash selfhost/check-warnings.sh` | `723 ok, 0 failed` |
| 门禁 10 semantics | `bash selfhost/check-semantics.sh` | `OK (24 assertions)` |
| 门禁 11 docs | `python3 test/docs/check-docs.py` | `check-docs: OK (... v1.3.1, 10 hard gates ...)` |
| 门禁 12 goldens | `bash selfhost/check-goldens-ast.sh` | `25/25`；`check-emit-goldens: 4/4` |
| 门禁 13 seed | `bash selfhost/check-seed.sh` | `OK (107 .c + 109 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| 门禁 14 security | `bash test/security/run.sh` | `10 PASS, 0 EXPECTED-FAIL` |
| 门禁 15 `--lib` | `bash test/ast/lib_contract.sh` | `27 checks` |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `OK (711 checks, no sanitizer report)` |
| REF-1 全套 | `TMPDIR=/tmp/ref1w4c-tmp sh test/ref1/run.sh` | **98 passed / 0 failed** |
| J-7 | `bash test/ref1/j7_baseline.sh <新编译器>` | **3/3**（342 诊断逐字、`--types` 58、goldens 4/4） |
| 模块声明 | `python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv` | 绿（110 单元 / 19 声明 / 1 基线环） |
| 类型清单 | `python3 tools/module_check.py --types --expect 266` | 绿（263 → 266，+3 grammar 记录） |
| 类型上限 | `python3 tools/module_check.py --limits --fields 15 …` | 绿（`TModule` 6、`TirPools`/`TirBody` 15、`TirAdt` 9、`TirFiles` 3、`TirStats` 10、`TypeSpelling` 14、`CallSite` 13、`PrecedenceChain` 2） |
| 方法/函数 | `python3 tools/module_check.py --limits --methods 20 --type TBuilder`；`tools/fn_size.py` | `TBuilder` 0 方法，48 函数最大 292 行（≤300） |
| 直读棘轮 | `python3 tools/direct_read_check.py --check --max 5500` | 绿（2,261/5,500；`->sym->` / `self->lex->` / `->arena->nodes[` 均 0） |
| p88 度量 | `bash test/ast/p88_metrics.sh <新编译器>` | 9/9（发射 C 134,660 → 135,802） |
| 分层 | `python3 tools/layering_check.py --check` | 绿（check-all 内） |
| 行为等价 | 新旧编译器对同一源码 `build --emit-c` | `diff -r` 无差异；生成 C `-Wall -Wextra` 零警告 |

## 5 提交链（`e65f70f27` 之后；均不 push、不改版本、不打 tag；实际链）

```console
$ git log --oneline e65f70f27..HEAD
d904855d0 docs(ref1): W4 P3 独立复核报告与治理状态
a1f54c346 docs(ref1): W4c 状态报告
5c741047f feat(grammar): R4-4 调用形/类型拼写/优先级链落 3 个 grammar 记录
a113bcba0 test(ref1): R4-4 红
b6ef1326a feat(tir): R4-2b `TModule` 十三池拆 TirPools/TirBody/TirAdt（42 → 6 字段）
85727fab1 test(ref1): R4-2b 红
dc0ba4626 feat(tir): R4-2a `TModule` 统计/文件表拆 TirStats/TirFiles（53 → 42 字段）
25a69dd5d test(ref1): R4-2a 红
```

红/绿父子关系（实际链）：`25a69dd5d`→`dc0ba4626`、`85727fab1`→`b6ef1326a`、
`a113bcba0`→`5c741047f`。R4-2b/R4-4 红提交 message 的 `baseline:` 为旧链，
按 [映射表](ref1-w4-t7-baseline-map.tsv) 的实际父提交入证（不改写历史）。
`bootstrap/` 由 `selfhost/gen-seed.sh` 重新生成，未手改。

## 6 交付后的遗留（W4 范围外）

| # | 项 | 现状 | 去向 |
| --- | --- | --- | --- |
| 1 | R4-5 签收 | 记录式三行已落（VERIFY/EDITOR/REQ）；用户/自然人补签待 | 补签 |
| 2 | W4 函数 ≤300 | 新增 31 个最大 200；14 个存量 >300 被机械改写（行数未增），按 W3 D-046 机械 call-site 先例**不计入「本波函数」**（EDITOR/REQ 记录式裁定）；全树 21 个 >300 属 W5/W6 | W5/W6 |
| 3 | `TModule` 直读口径 | 最终夹具 **635 = 23 + 612**；694（25+669）是收紧前红证计数；1,342/1,405 是字段名裸计数，不能机械替换 | 已记录 |

本片按 J-12 §3.1.3 做记录式签收，状态为 **W4「P3 交付」（记录式）**；
**不写「W4 收口」**。版本 1.3.1，未 bump/tag/push。
