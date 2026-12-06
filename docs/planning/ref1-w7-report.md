# REF-1 W7 报告：R6-revdep 白名单（55→31）、R6-2c 未开工、G1 仍未交付

> **本报告不写「重构完成」，也不写「G1 交付」。** W7 的交付是 **R6-revdep**：
> 把 `grammar → semantics` 从未登记的 55 条（五类；含 W6g 的 `TraitSlot` 共 56）
> 变成“删掉 24 条 + 白名单钉住 31 条（含 TraitSlot 32 条）”的可复核债。
> **R6-2c 未开工**：`build/module.toml` 的 deps 仍 11，`Module.h.ct` 仍有 6,581 行
> 和 1,024 处对 7 个非目标模块的限定引用，没有改 deps 造假。
> E5-7 的「无反向 import」按原始条数仍红，因此 **G1 交付未达成**。
> 版本保持 **1.3.1**，REF-1 归 `v1-PH-3`；未 push、未 tag、未改 `CTC_VERSION`。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6h`，分支 `issue/ref1w6h` |
| 基线 | `15e8f1926`（W6g HEAD） |
| 本轮提交 | `1eb974eb8`（红）→ `64765c161`（实现）→ `e2e7df387`（seed）→ `19680d42d`（p88 重钉）→ 文档末笔 |
| 版本 | **1.3.1 不动** |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现/红证）；D-051 的 REQ/EDITOR 记录式签收待 |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-revdep | `grammar → semantics` 55→31（总 56→32），31 条白名单 | **交付** | §1；`check_revdep --expect 31`、`layering_check --check` |
| R6-2c | `build` deps → program/semantics/emit/lir | **未开工（按片停）** | §2；deps 仍 11，无假依赖 |
| E5-7 判定 | 六项逐项复跑 | **G1 未达成** | §3；反向 import 项红 |

## 1 R6-revdep：55 → 31

### 1.1 口径

D-049 §4 的 55 = `Memory` 26 + `TypeCheck` 23 + `TypeChk` 2 + `TypeInfer` 3 +
`TypeInitRewrite` 1。W6g 把 `TraitSlot` 下沉到 semantics，所以全量 semantics
import 是 56。本轮把“全部 semantics import”作为白名单对象（32 行），
`--expect` 仍钉 D-049 的五类小计（31），两个数在报告里分开写。

### 1.2 删除（净减 24）

| 类别 | 条数 | 做法 |
| --- | ---: | --- |
| 死 import | 19 | 单元完全不引用被 import 的 unit：`ExprCallCheck/ExprClosure/ExprInstantiate/ExprOptional/ExprRecvMut/ExprTraitInst/ExprTry/ExprTypeParse/ExprTypeText/ExprTypes/Stmt/StmtControl/StmtLoop/StmtRangeText/StmtSwitch/StmtUninit` 各 1，`ExprNewObject` 1，`ExprBinding` 2 |
| `type_key_text` 改道 | 4 | `ExprPure/ExprStaticType/ExprSubscript/Parser/StmtMatch` 的 17 处改调 `symbols::type_key_text_low`（实现本就在 symbols，`TypeCheck::type_key_text` 只是一行转发）；`ExprPure/ExprStaticType/ExprSubscript/StmtMatch` 随之删 `TypeCheck` import；`Parser` 因 `ct_parse_bind` 的 `struct TypeCheck *` cast **保留** |
| `ExprBinding` 多余 import | 1 | 三参 `tc_inst_method_ret_text` 属 `TypeInfer`，删 `TypeCheck` |

计数：五类 55 → **31**；全部 semantics 56 → **32**；未白名单 **0**；stale **0**。

### 1.3 白名单与门禁

- `tools/ref1-revdep-whitelist.tsv`：32 行，每行
  `unit<TAB>import<TAB>reason<TAB>remove-by`。
- `tools/layering_check.py`：`grammar` 的 `FORBIDDEN` 加入 `semantics`；
  白名单行放行并计数，未列出的反向 import 红，白名单里已消失的 import（stale）
  也红。`--selftest` 增 4 个负例（无白名单红、白名单绿、另一单元无行红、stale 红）。
- `test/ref1/check_revdep.py` + `run.sh R6-revdep`：同一判据的 REF-1 夹具，
  `--expect 31`。

```console
$ python3 test/ref1/check_revdep.py --expect 31
check_revdep: 32 reverse import(s) observed (31 in the five D-049 units), 32 whitelisted, 0 unlisted, 0 stale
$ python3 tools/layering_check.py --check
layering: 110 unit(s), 14 module(s), 0 forbidden edge(s), 32 whitelisted edge(s)
$ python3 tools/layering_check.py --selftest
layering: selftest ok (forbidden reverse edges, whitelist red/green/stale, cli root)
$ sh test/ref1/run.sh R6-revdep
  ok    lir/tir import grammar = 0
  ok    grammar->semantics reverse imports are whitelisted
```

### 1.4 一个不能删的“死 import”

`ExprCore.h.ct` 的 `import semantics::TypeChk;` 没有文本使用，但它是**加载顺序边**：
`Expr` 先 import `ExprCore`、再 import `ExprAdtCtor`，而 `ExprAdtCtor` 调用
`semantics::chk_type_text`。在基线树上只删这一条：

```console
$ ctc build --emit-c -I <tree> <tree>/main.ct --outdir <out>
<tree>/grammar/ExprAdtCtor.h.ct:233:43: error: no function of that name in that namespace
rc=1
$ # 只删 ExprTypes.h.ct 的同一条：rc=0
```

所以它进白名单，理由是“load-order edge”，不是“活代码使用”。

### 1.5 红证（T-7）

```console
$ git log --oneline -2
1eb974eb8 test(ref1): R6-revdep grammar→semantics 红
15e8f1926 docs(ref1): W6g 报告补最终提交清单
$ python3 test/ref1/check_revdep.py --expect 30     # 红提交的树
check_revdep: 56 reverse import(s) observed (55 in the five D-049 units), 0 whitelisted, 56 unlisted, 0 stale
check_revdep: FAIL: selfhost/ct-ast/grammar/Expr.h.ct:27: Expr.h.ct imports semantics::Memory (not in tools/ref1-revdep-whitelist.tsv)
...
check_revdep: FAIL: observed 55 five-type reverse import(s), expected 30
rc=1
```

`baseline: 15e8f1926`（红提交的父提交）；红证用 `1eb974eb8` 的树复跑，不是当前树。

## 2 R6-2c：未开工，按片停

### 2.1 现状（实测，`64765c161`）

| 项 | 实测 |
| --- | --- |
| `selfhost/ct-ast/build/module.toml` 的 `deps` | **11**：`source ast diag emit grammar lex lir program semantics symbols tir` |
| 目标 | 4：`program semantics emit lir` |
| `build/Module.h.ct` | **6,581** 行 |
| `build` 对非目标模块的限定引用 | `symbols` 306、`source` 221、`ast` 201、`lex` 108、`grammar` 56、`diag` 51、`tir` 8（合计 **1,024**） |
| 目标模块引用 | `lir` 81、`emit` 48、`semantics` 29、`program` 5 |

```console
$ grep '^deps' selfhost/ct-ast/build/module.toml
deps = ["source", "ast", "diag", "emit", "grammar", "lex", "lir", "program", "semantics", "symbols", "tir"]
$ wc -l selfhost/ct-ast/build/Module.h.ct
    6581 selfhost/ct-ast/build/Module.h.ct
```

### 2.2 为什么不动

[R6-2c 方案](ref1-r6-2c-project.md) 的 S1–S5 是**依赖倒置**，不是 import 改名：

- `Module` 同时是解析器宿主（`load_unit` 递归装载 + `Lexer`/`Parser`/`ParseSupport`
  生命周期 + `Symbols` 作用域重置 + `Memory` 路径/泄漏状态）与发射宿主
  （`tir::ct_tir_shadow_*`、`tir::ct_verifier_errors`、`lir::*`、`emit::*`）；
- 目标 deps 只有 program/semantics/emit/lir，意味着 `Module` 的 1,024 处
  source/ast/symbols/lex/grammar/diag/tir 引用必须整体外移；S1 的
  `parse_unit(path, opts, out_program)` 会把 unit 装载、符号表、诊断路径一起搬走，
  S2 再搬 `TypeCheck`/`Memory`，S4 再搬 LIR/TIR 入口——每片都是数千行级改动；
- 只要 `Module` 还调用 `grammar::*`/`symbols::*`（S1 之后仍需 `grammar` 或把调用
  搬到 `cli`），deps 就不可能先到 4。删 deps 一行会让
  `module_check --check --recursive` 先红（import 不在 deps），这就是“造假”。

本轮 20 小时的可用窗口里，先完成能独立验收的 R6-revdep；R6-2c 按片停，
方案仍为 [ref1-r6-2c-project.md](ref1-r6-2c-project.md)，没有半成品、没有假 deps。

## 3 E5-7 全绿判定：G1 未交付

| # | 判据 | 命令 | 实测 | 结论 |
| --- | --- | --- | --- | --- |
| 1 | 14 模块 + 每模块 `module.toml` + 旧目录消失 | `python3 tools/module_check.py --tree` | rc=0；14 个 `module.toml`；`frontend/backend/runtime/tool` 不在 | **绿** |
| 2 | 模块图无环 | `python3 tools/module_check.py --check --recursive` | `110 unit(s), 14 declaration(s), 62 edge(s), 0 cycle(s)` | **绿** |
| 3 | 真实类型清单、无空壳 | `python3 tools/module_check.py --types` | `301 row(s), all declared, no empty shell` | **绿** |
| 4 | 类型 ≤12 字段 / ≤12 方法 | `python3 tools/module_check.py --limits --fields 12 --methods 12` | rc=0；0 条行为类型超限（row 行仅展示豁免） | **绿** |
| 5 | 函数 ≤250 | `python3 tools/fn_size.py --all --max 250` | `2040 function(s) measured, cap 250`，rc=0 | **绿** |
| 6 | 四类直读 = 0 | `python3 tools/direct_read_check.py --check --expect 0` | `total 0`（四类均 0） | **绿** |
| 7 | **无反向 import** | `python3 tools/layering_check.py --check` | `0 forbidden`，但 **32 whitelisted**（五类 31） | **红（原始条数 ≠ 0）** |
| 8 | 命名只写「G1 交付」 | 文档扫描 | 本报告写「G1 未交付」；无「重构完成」「W5 收口」 | **合规** |

> 结论：E5-7 的机械六项（模块/环/类型清单/类型上限/函数/直读）已绿，但
> **反向 import 项按 D-049 的原始条数仍红**（31 条白名单不是 0）。所以
> **「G1 交付」不成立**；白名单只是把债登记，不是把债还清。E5-7 全绿所需的
> R6-2c（build deps 4）也未做。

## 4 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | check-all 内 gate 8 | **1845 passed, 0 failed, 6 skipped** |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK（107 .c + 109 .h，两轮逐字节，手改负例红）** |
| goldens | check-all gate 12 / `check-emit-goldens` | **25/25 · 4/4** |
| pkg | check-all gate 7 | **165 passed, 0 failed** |
| security | check-all gate 14 | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks，无 sanitizer 报告）** |
| REF-1 | `sh test/ref1/run.sh` | **142 passed, 0 failed** |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3** |
| docs | `python3 test/docs/check-docs.py` | **OK（v1.3.1，10 hard gates）** |

> 上表的原始输出已在 `.temp/` 留档；提交里只引用命令与结论。seed 重新生成后
> `check-seed` 先单独跑通，再进 `check-all` 的 gate 13。
>
> 第一次全量 `check-all` 只红一处：`p88/metrics` 的发射 C 计数
> （`49115 -> 141150`，文档钉 `141173`）。根因是删掉的 24 条 import 让 23 个
> 单元头各少一行 include；在 `19680d42d` 重钉 `docs/history/p88_metrics.md`
> 后，`p88_metrics.sh` 9/9，重跑 `check-all` 10 道全绿。这是计数漂移，不是行为回归。

## 5 T-7 映射

| 任务 | 红提交 | 实现提交 | 红证 |
| --- | --- | --- | --- |
| R6-revdep | `1eb974eb8` | `64765c161` | §1.5；`baseline: 15e8f1926`；rc=1 |
| seed（chore） | — | `e2e7df387` | 红证属 R6-revdep；本提交只重钉生成物 |

`git merge-base --is-ancestor 15e8f1926 HEAD` 为真；`64765c161` 的直接父提交是
`1eb974eb8`。

## 6 未完成与下一步

| # | 未完成 | 建议 |
| --- | --- | --- |
| 1 | `grammar → semantics` 原始 31 条 ≠ 0 | **R6-revdep-2**：`Module` 把 unit path 作为纯数据交给 `ParseSupport`，替换 488 处 `semantics::mem_path`，约 15 个单元可掉 `Memory`（估 31→16） |
| 2 | `chk_*`/`tc_*`/`maps` 与 own/leak 账本的 parse-time 耦合 | **R6-invert-checker**：把类型判定/所有权分析后移（v1-PH-4 候选），不要在 grammar 里改名 |
| 3 | `ExprCore → TypeChk` 加载顺序边 | 让编译器先加载全部单元再做限定名解析；删 import 不是解法 |
| 4 | R6-2c build deps 11 → 4 | 按 [S1–S6 方案](ref1-r6-2c-project.md) 独立立项；本轮 1,024 处引用未动 |
| 5 | D-051 签收 | REQ/EDITOR 记录式签收；未签前白名单只作 DEV 钉值 |

> 版本仍 **1.3.1**；不 push、不改版本、不 tag；不写「重构完成」「收口」。
