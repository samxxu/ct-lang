# REF-1 W4c（P3）状态报告：`TModule` 拆记录 + 调用形/类型拼写落 grammar（DEV 起草，**不签收**）

> 中文 · 性质：**DEV 起草的 W4c 状态与证据**。本文件**不签收**、不写「P3 交付」、
> 不写「W4 收口」；签收归 VERIFY（红证）与 EDITOR（范围）。REF-1 归
> [v1-PH-3](../phases/v1-PH-3/card.md) 第三阶段维护工作流；版本保持 **`1.3.1`**，
> 本波**不 bump、不 tag、不 push**。
> 基线：`e65f70f27`；卡：[工作流](ref1-workstream.md)；路线：[§3 W4](selfhost-refactor-roadmap.md)；
> 上一波：[W4 报告](ref1-w4-report.md) · [W4b 报告](ref1-w4b-report.md)。
>
> **REVIEW 复核（2026-12-05）**：E5-5 机械判据通过；「P3 交付」未签
> （VERIFY/EDITOR/REQ 与回滚演练待补）。本报告 §1/§5 的红/绿 sha 是 rebase 前
> 旧链，实际链与 `baseline` 映射见 [W4 REV](../reviews/2026-12-05-ref1-w4-rev.md) §4；
> §2 的 1,342/1,405/694 口径按 REV §3 更正（红证 694、最终夹具 635）。

## 0 结论（状态：R4-2a / R4-2b / R4-4 交付，不签收）

本轮完成 W4 剩下的两片：

| 任务 | 内容 | 状态 | 提交 |
| --- | --- | --- | --- |
| R4-2a | `TModule` 的统计与文件表拆 `TirStats` / `TirFiles`，53 → 42 字段 | **完成（不签收）** | 红 `60778b35c` / 绿 `5735a33c1` |
| R4-2b | 十三张池拆 `TirPools` / `TirBody` / `TirAdt`，42 → **6** 字段 | **完成（不签收）** | 红 `6d5cd1f31` / 绿 `51492bda5` |
| R4-4 | 调用形 / 类型拼写 / 优先级链落 `grammar` 三个记录 | **完成（不签收）** | 红 `5fb8f64b4` / 绿 `9cb0f8acc` |
| R4-5 | P3 证据与签收 | 本文件为报告草稿；VERIFY/EDITOR 未签 | 本文件 |

`TModule` 最终只组合 `pools` / `body` / `adt` / `files` / `graph` / `stats`
六个链接，所有记录 ≤15 字段；`TBuilder` 14 字段、0 个 impl 方法、48 个自由函数
最大 292 行（≤300）。R4-4 的三个记录仍在 module `grammar`（`frontend/parse`），
模块归属未改。

## 1 红证（T-7，先红后绿）

红证取各 `test(...) 红` 提交本身；`baseline` 为对应实现提交的父提交，命令与
原始输出如下。

| 片 | baseline | 命令 | 原始输出（节选） | 退出码 |
| --- | --- | --- | --- | --- |
| R4-2a | `e65f70f27` | `python3 test/ref1/check_tmodule_split.py --slice a` | `TirStats is not declared`；`TModule has 53 fields (R4-2a cap 42)`；`25 direct TModule stats/files reads remain` | 1 |
| R4-2a | `e65f70f27` | `sh test/ref1/run.sh R4-2a` | `test/ref1: 0 passed, 3 failed` | 1 |
| R4-2b | `5735a33c1` | `python3 test/ref1/check_tmodule_split.py --slice b` | `TModule has 42 fields (cap 15)`；`TirPools/TirBody/TirAdt is not declared`；`669 direct TModule field reads remain` | 1 |
| R4-2b | `5735a33c1` | `sh test/ref1/run.sh R4-2b` | `test/ref1: 0 passed, 3 failed` | 1 |
| R4-4 | `51492bda5` | `python3 test/ref1/check_grammar_types.py` | `TypeSpelling/CallSite/PrecedenceChain is not declared`；`153 direct type_parse field reads`；`104 direct call_check field reads`；`3 bare precedence-depth reads` | 1 |
| R4-4 | `51492bda5` | `sh test/ref1/run.sh R4-4` | `test/ref1: 0 passed, 2 failed` | 1 |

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

**关于「1,342 处直读」的口径**。按字段名裸计数，树内 `->field` 命中
1,405 处；按接收者类型判定后，真正属于 `TModule` 的是 **694 处**
（13 字段 × 统计/文件 + 池字段），其余 711 处同名字段属于 `LModule`、
`ct_amal_merge` 或行记录（例如 `m->decls` 在 `RuntimeAmalgam.h.ct` 是
`ct_amal_merge.decls`）。机械替换会改错对象，因此本轮先做接收者判定再入口化；
`RuntimeAmalgam.h.ct` 的 `m` 保留原读法，夹具显式跳过该单元。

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

## 5 提交链（`e65f70f27` 之后；均不 push、不改版本、不打 tag）

```console
$ git log --oneline e65f70f27..HEAD
9cb0f8acc feat(grammar): R4-4 调用形/类型拼写/优先级链落 3 个 grammar 记录
5fb8f64b4 test(ref1): R4-4 红
51492bda5 feat(tir): R4-2b `TModule` 十三池拆 TirPools/TirBody/TirAdt（42 → 6 字段）
6d5cd1f31 test(ref1): R4-2b 红
5735a33c1 feat(tir): R4-2a `TModule` 统计/文件表拆 TirStats/TirFiles（53 → 42 字段）
60778b35c test(ref1): R4-2a 红
```

红/绿父子关系（旧链）：`60778b35c` → `5735a33c1`、`6d5cd1f31` → `51492bda5`、
`5fb8f64b4` → `9cb0f8acc`；三个 `test(...) 红` 的 `baseline` 在旧链均为对应实现提交的
父提交。本分支 rebase 后的实际红/绿与 `baseline` 父提交见 REV §4。
`bootstrap/` 由 `selfhost/gen-seed.sh` 重新生成，未手改。

## 6 未完成与不声称

| # | 项 | 现状 | 下一片 |
| --- | --- | --- | --- |
| 1 | R4-5 签收 | REVIEW 已复核（E5-5 机械判据通过）；「P3 交付」未签，VERIFY/EDITOR/REQ 与回滚演练待补 | 签收 |
| 2 | W4 函数 ≤300 | 新增 31 个函数最大 200；14 个存量 >300 函数被机械改写（行数未增），口径待 EDITOR/REQ；树内 21 个 >300 属 W5 | W5 / 口径裁定 |
| 3 | `TModule` 直读「1,342」 | 红证口径 694（25+669）；最终夹具 635（23+612）；其余同名字段属 LModule / ct_amal_merge / 行记录，不改 | 口径已记录（REV §3） |

本片不声称「P3 交付」、不声称「W4 收口」；版本 1.3.1，未 bump/tag/push。
