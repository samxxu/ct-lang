# REF-1 R6-2c 独立复核与完成度判定报告

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-07 |
| 席位 | REV（终局复核）兼 REVIEW（独立复核）；EDITOR（范围/证据）、REQ（版本/命名）按同一证据记录式签收。本仓单会话，按 J-12 §3.1.3 标 `self-review`，用户/自然人补签待 |
| 复核树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1done`；分支 `issue/ref1done`；复核 HEAD `e00b8ba3f`（R6-2c 末）；签收提交只含 `docs/`（见提交记录） |
| 基线 | `v1.3.2` 发布提交 `f6c3c331f`；R6-2c 的 S1–S6 与三份交付记录在其后 |
| 对象 | R6-2c S1–S6；`build/module.toml` deps；D-040 D1–D4/E5-7；D-048/D-050；J-12 W6/R6-2c |
| 版本 | **1.3.2 不动**；不 bump、不 tag、不 push、不改 `CTC_VERSION` |
| 结论 | **R6-2c 完成**（deps 4、`Module` 无 ast/source/diag/symbols/lex/grammar/tir 直连、S1–S6 红/绿 6/6、门禁全绿）。REF-1 只能写 **「G1 交付 + R6-2c 完成」**；**不得写「重构完成」**，也不签「P5 交付」/「收口」。 |

> 本报告只做只读复核与治理签收：不改源码、版本、seed、tag，不 push。本报告不声称
> REF-1 收口或全量 DoD 完成；未纳入 E5-7 命令列的项目在 §4 如实列出。

## 0 结论

### 0.1 一句话

- **R6-2c 的结构与行为目标全部达成**：`build/module.toml` 的 `deps` 恰为
  `program/semantics/emit/lir`；`build/Module.h.ct` 不再 import 或限定引用
  ast/source/diag/symbols/lex/grammar/tir；六个切片各有一对「先红后绿」提交，
  红树按实际父提交复跑 6/6 为红，绿树 6/6 为绿。
- **REF-1 不能写「重构完成」**：D-040 §3 的「重构完成」要求方案 §2 全部门禁绿，
  而 `--exports --max 3`（rc=1）、`--two-instance`（未实现）、D-045 的叶子方法计数、
  D-040 D1 的单元/代码行/单单元参考数（123 / 92,375 / 35 个 >800 单元）未纳入，
  且参考数未达；
  E5-7 命令列通过不等于全量 DoD 通过。
- 因此本报告签 **「G1 交付 + R6-2c 完成」**，**不签「P5 交付」、不写「收口」、
  不写「重构完成」**。

### 0.2 R6-2c 完成判据

| # | 判据 | 实测 | 判定 |
| --- | --- | --- | --- |
| 1 | `build/module.toml` deps 恰为 `program/semantics/emit/lir` | `deps = ["program", "semantics", "emit", "lir"]` | **通过** |
| 2 | `Module` 无 ast/source/diag/symbols/lex/grammar/tir 直连 | 七个 namespace 限定引用均为 0；import 只有 `build/program/semantics` | **通过** |
| 3 | `build/` 每个单元只 import 这四个模块（同模块除外） | `check_build_deps.py` rc=0；import 集合 = `build/emit/lir/program/semantics` | **通过** |
| 4 | `ParseBoundary` 迁入 `semantics`，build 目录不再有该单元 | `semantics/ParseBoundary.h.ct` 存在；`build/ParseBoundary.h.ct` 不存在 | **通过** |
| 5 | S1–S6 红/绿父子与红证 | 父子 6/6；红树复跑 6/6 rc=1；绿树 6/6 rc=0 | **通过**（记录形式见 §5） |
| 6 | seed 重生成 | 120 `.c` + 122 `.h`，`MANIFEST.sha256` 242 行；两轮逐字节 | **通过** |
| 7 | 全量门禁 | `check-all` 10 道、`test/ref1` 150/0、IR 87/0、J-7 3/3 | **通过** |
| 8 | 无环 / 分层 / 反向 import | 123 单元、14 模块、56 边、0 环；layering 0/0；revdep 0/0/0/0 | **通过** |

### 0.3 完成度判定

| 可写 | 不可写 |
| --- | --- |
| **G1 交付**（D-040 D2 四项成立） | **重构完成**（方案 §2 全量 DoD 未全绿，见 §3/§4） |
| **R6-2c 完成**（S1–S6、deps 4、门禁绿） | **P5 交付 / 收口**（「全量 DoD」字面未成立，且 R6-2c 只是 P5 后续之一） |

> 「G1 交付」的判定沿用 [G1 REV](2026-12-06-ref1-g1-rev.md) 的 D-040 D2 四项口径；
> 本报告不撤销该判定，但明确指出 D-045 的叶子方法计数等 D3 尾项仍是 G1 后债，
> 不能把 G1 交付升格为重构完成。

## 1 R6-2c 结构复核

### 1.1 deps 与 Module 依赖边

```console
$ grep '^deps' selfhost/ct-ast/build/module.toml
deps = ["program", "semantics", "emit", "lir"]

$ grep -c '\bast::\|\bsource::\|\bdiag::\|\bsymbols::\|\blex::\|\bgrammar::\|\btir::' selfhost/ct-ast/build/Module.h.ct
0

$ grep -oE '^\s*import [a-z]+::' selfhost/ct-ast/build/Module.h.ct | sort -u
import build::
import program::
import semantics::
```

`Module.h.ct` 的限定引用只剩 `program::`（131 次）与 `semantics::`（129 次）；
`ast/source/diag/symbols/lex/grammar/tir/emit/lir` 九个 namespace 均为 0。emit/lir 的
入口经 `build/EmitBoundary.type.ct` 与 `build/LowerBoundary.type.ct` 收口，属 build 内部单元，
不是对 emit/lir 的直接边。

`build/` 全部单元的 import 集合（含同模块）：

```console
$ grep -rhoE '^\s*import [a-z]+::' selfhost/ct-ast/build/*.ct | sort -u
import build::
import emit::
import lir::
import program::
import semantics::
```

`check_build_deps.py` 的独立断言同时拒绝「只删 deps 行」的假绿：它逐个单元检查 import，
并要求 `build/ParseBoundary.h.ct` 不存在、`semantics/ParseBoundary.h.ct` 存在。

### 1.2 S1–S6 红/绿与父子

| 片 | 红提交 | 实现提交 | 夹具 | 红树复跑 | 绿树复跑 |
| --- | --- | --- | --- | --- | --- |
| S1 | `b9a2a04e9` | `fc4227fab` | `check_parse_entry.py` | rc=1（`ParseUnit`/`ParseBoundary` 缺失；`lex::` 107、`grammar::` 58、`symbols::` 315） | rc=0 |
| S2 | `282184745` | `218524f33` | `check_check_entry.py` | rc=1（`CheckEntry`/`CheckBoundary` 缺失；`semantics::` 19） | rc=0 |
| S3 | `9b71316ff` | `1b46fe982` | `check_emit_entry.py` | rc=1（`EmitEntry`/`EmitBoundary` 缺失；`emit::` 47、`lir::` 81、`symbols::` 233） | rc=0 |
| S4 | `bd4fad731` | `795d99dfe` | `check_emit_entry.py` | rc=1（`LowerEntry`/`LowerBoundary` 缺失；`lir::` 20） | rc=0 |
| S5 | `ddb7a34c2` | `ac6396161` | `check_program_core.py` | rc=1（BuildCtx/BuildApi/BuildChecks/DiagApi 缺失；ast 18、source 161、diag 49、symbols 81、tir 8） | rc=0 |
| S6 | `8469dd380` | `b2aa87f9f` | `check_build_deps.py` | rc=1（deps 11；Cache/CcCommand/ModuleBoundary/RuntimeAmalgam 仍 import source 等） | rc=0 |

六个实现提交的直接父提交都是对应红提交（`git rev-parse <impl>^` 逐一核对 6/6）。
每个红提交的路径集合只含 `test/ref1/**` 与 `test/ref1/run.sh`，没有实现代码混入；
实现提交才带源码、seed 与 `types.tsv`/`module.toml`。

### 1.3 seed 与结构计数

```console
$ find selfhost/ct-ast -name '*.ct' | wc -l
123
$ find selfhost/ct-ast -name '*.h.ct' | wc -l
122
$ find bootstrap/ct-ast -name '*.c' | wc -l
120
$ find bootstrap/ct-ast -name '*.h' | wc -l
122
$ wc -l < bootstrap/MANIFEST.sha256
242
```

`bootstrap/` 只由 `selfhost/gen-seed.sh` 重生成，没有手改；`check-seed` 的负例
（追加一行注释的 seed 副本被拒绝）在门禁内执行。

## 2 门禁复跑

全部命令在复核 HEAD `e00b8ba3f` 的代码树上执行；`rc` 为退出码。

| 门禁 | 命令 | 原始输出（摘要） | rc |
| --- | --- | --- | --- |
| 模块树 | `python3 tools/module_check.py --check --recursive` | `123 unit(s), 14 module declaration(s), 56 observed dep edge(s), 0 cycle(s)` | 0 |
| 模块树（tree） | `python3 tools/module_check.py --tree` | 无违规输出 | 0 |
| 类型清单 | `python3 tools/module_check.py --types` | `types.tsv: 324 row(s), all declared, no empty shell` | 0 |
| 类型上限 | `python3 tools/module_check.py --limits --fields 12 --methods 12` | rc=0；仅 `kind=row` 豁免行展示（`LModule` 48、`ct_lstmt` 42、`RunOptions` 32、`Var` 31、`Unit` 30） | 0 |
| 函数上限 | `python3 tools/fn_size.py --all --max 250` | `2339 function(s) measured, cap 250, baseline 2d444630f` | 0 |
| 四类直读 | `python3 tools/direct_read_check.py --check --expect 0` | 四类均 0；`total 0 (terminal expectation 0)` | 0 |
| 分层 | `python3 tools/layering_check.py --check` | `123 unit(s), 14 module(s), 0 forbidden edge(s), 0 whitelisted edge(s)` | 0 |
| 反向 import | `python3 test/ref1/check_revdep.py --expect 0 --no-whitelist` | `0 reverse import(s) observed ... 0 whitelisted, 0 unlisted, 0 stale` | 0 |
| REF-1 夹具 | `sh test/ref1/run.sh` | `test/ref1: 150 passed, 0 failed` | 0 |
| check-all | `bash selfhost/check-all.sh` | `check-all: OK (10 hard gates green)` | 0 |
| seed | `bash selfhost/check-seed.sh` | `check-seed: OK (120 .c + 122 .h, two rebuild rounds byte-identical, hand-edit negative red)` | 0 |
| check-ast | `bash selfhost/check-ast.sh`（gate 8） | `== summary: 1845 passed, 0 failed, 6 skipped ==` | 0 |
| goldens | `bash test/goldens/check-emit-goldens.sh <bin>` | `25/25 · 4/4` | 0 |
| pkg | `bash test/pkg/run.sh` | `summary: 166 passed, 0 failed` | 0 |
| security | `bash test/security/run.sh` | `10 PASS, 0 EXPECTED-FAIL` | 0 |
| IR | `bash test/ir/run.sh ./.temp/ref1-w2-ct-ast` | `ir: OK (87 corpus byte-identical, 4 TIR negatives, 6 LIR negatives, 9 LIR fixtures, 2 module builds, selfhost=1, 17 checks)` | 0 |
| J-7 | `sh test/ref1/j7_baseline.sh ./.temp/ref1-w2-ct-ast` | `j7_baseline: 3 passed, 0 failed`（342 诊断 / 58 types / 4 goldens） | 0 |
| docs | `python3 test/docs/check-docs.py` | `check-docs: OK (5663 relative links ..., v1.3.2, 10 hard gates ...)` | 0 |
| G0 | `bash tools/check.sh g0` | `g0: OK (block 1.18.0, session-map present)`；`sync-agents.sh` 不在场按规范 skip 块体逐字 | 0 |
| G1 | `bash tools/check.sh g1` | `g1: OK ... 78 card(s), 79 ledger row(s)`；12 active | 0 |
| G6 | `bash tools/check.sh g6` | `g6: OK (410 issues; ...)` | 0 |
| G8 | `bash tools/check.sh g8` | `g8: OK (PN-2 version coherence; 9 legacy offsets)` | 0 |
| G9 | `bash tools/check.sh g9` | `g9: OK (spec 1.18.0, sha256 27a6456db1b1…)` | 0 |
| `--exports` | `python3 tools/module_check.py --exports --max 3` | **rc=1**；12 个模块 `pub` 类型数 >3 | 1 |
| `--two-instance` | `python3 tools/module_check.py --two-instance` | **rc=2**；argparse 报 unknown option，命令未实现 | 2 |

> `--exports` 与 `--two-instance` 不在 E5-7 命令列；它们的红/未实现不改变 R6-2c
> 与 G1 判定，但阻止「重构完成」，见 §4。

## 3 REF-1 全量 DoD 对照

### 3.1 D-040 D1–D4

| 判据 | 实测 | 判定 |
| --- | --- | --- |
| D1 单元 108–109 | 123 个 `.ct`（122 `.h.ct` + `main.ct`） | **未达参考数**（D-040 D1.3 明确本阶段不设文件大小门禁，只记录） |
| D1 单单元 ≤800 | 35 个 >800；最大 `emit/EmitWriters.h.ct` 7,633 行 | **未达参考数**（同上） |
| D1 代码行 ≤86,422 | 92,375（声明口径；去空行/注释） | **未达参考数**（同上） |
| D2 14 个一级模块目录 | 14 个目录；根只 `main.ct`；`ct.pkg` 为普通文件 | **成立** |
| D2 每模块 `module.toml` | 14 份；`--tree` rc=0 | **成立** |
| D2 无反向 import | revdep 0/0/0/0；layering 0/0 | **成立** |
| D2 旧目录消失 | `frontend/backend/runtime/tool` 均不存在 | **成立** |
| D3 叶子字段可见性 | `--opaque --leaves Lexer,Arena,Symbols` rc=0；生成头只有 tag，无完整布局 | **成立** |
| D3 叶子方法计数 | `--opaque` 只判字段，不判方法；`--limits` 口径：`Lexer` 5/6、`Arena` **8/5（超）**、`Symbols` 9/10 | **部分未达** |
| D4 P2 合批范围 | 历史 W3 判据，R6-2c 不重开；未改用户语法/ABI/诊断码 | 不重判（记录） |

> D-045 把叶子方法计数写成「G1 前补齐并附负例」。截至本 HEAD，`module_check --opaque`
> 仍只判字段；`Arena` 的 `--limits` 方法数 8 超过 D3 的 5；按 D-045 的生成头外部函数口径，
> `Lexer.h` 43、`Arena.h` 16、`Symbols.h` 202 个函数声明，远高于 6/5/10。这是 G1 的
> D3 尾债，不能写成「D3 已满足」。

### 3.2 E5-7 与 D-048/D-050

| 判据 | 命令 | 实测 | 判定 |
| --- | --- | --- | --- |
| 真实类型清单、无空壳 | `--types` | 324 行，全声明，无空壳 | **通过**（D-050） |
| 行为类型 ≤12/12 | `--limits --fields 12 --methods 12` | rc=0 | **通过** |
| 函数 ≤250 | `fn_size --all --max 250` | 2,339 函数，0 超限 | **通过** |
| 四类直读 = 0 | `direct_read_check --expect 0` | total 0 | **通过** |
| 模块/无环/每模块 `module.toml` | `--check --recursive` | 123/14/56/0 | **通过** |
| 全量门禁 | `check-all` / `check-seed` | 10 道 / 120+122 两轮 | **通过** |
| 108 类型节点 | D-050 后的口径 | 108 只作 `.ct` 单元容量与设计估算；`types.tsv` 总数只记录 | **不作门禁** |
| 类型总数 284 只降不升 | D-050 取代 D-048 §4 B② | 324 行；真实拆分允许增行 | **不作门禁** |

## 4 未过项 / 未纳入 E5-7 的余项（如实登记）

以下项目**不在 E5-7 的命令列**，不改变 R6-2c 与 G1 判定；但按方案 §2 的「全量 DoD」
字面读仍未绿，不能写成「全量 DoD 全绿」或「重构完成」。

| # | 项 | 实测 | 处置 |
| --- | --- | --- | --- |
| 1 | `--exports --max 3`（方案 §2.4） | rc=1；12 个模块的 `pub` 类型数 >3（`grammar` 133、`lir` 56、`symbols` 50、`tir` 49…） | 工具按 `pub` **类型数**计，与 J-1 §2.3「facade 方法或窄 `pub` 函数族」语义不一致；列为口径债，另立 issue/decision，不在 R6-2c 判定内 |
| 2 | `--two-instance`（J-1 §2.3 的 W6/G1 目标） | rc=2；命令未实现 | 列为 G1 后债；W2 的双实例夹具只覆盖新增类型，整表命令缺失 |
| 3 | `--opaque` 方法计数（D-045） | `--opaque` rc=0 只判字段；`Lexer` 5/6、`Arena` **8/5**、`Symbols` 9/10；生成头外部函数 43/16/202 | D-045 要求在 G1 前补齐方法计数与负例；未补齐，属 G1 的 D3 尾债 |
| 4 | 单元数 108–109（D-040 D1） | 123 | 非本阶段门禁；只记录。若按全量 DoD 字面，未达 |
| 5 | 代码行 ≤86,422（D-040 D1） | 92,375 | 同上 |
| 6 | 单单元 ≤800（D-040 D1） | 35 个 >800，最大 7,633（`emit/EmitWriters.h.ct`） | 同上；文件大小门禁由 R6-5 之后另议 |
| 7 | T-7 记录形式（详见 §5） | S1/S4/S6 的 `baseline` 指向旧链/非直接父；S5 正文缺 `baseline` 行 | 实际父子 6/6、红树 6/6 rc=1；按 W3/W4/W5 先例接受映射，不改写历史；后续文档更正为实际链 sha |
| 8 | 108 设计级类型节点 | `types.tsv` 324 行（D-050 后总数不作门禁） | 记录；D-050 已裁定不用 108 约束声明行数 |

## 5 T-7 证据与记录形式偏差

`issue/ref1done` 由 `issue/r6s5` 重建（S1–S4 与三份记录提交沿用，S5/S6 重新落链）；
S1–S4 的提交正文又保留了各自开发分支的旧 `baseline`，所以与当前 HEAD 的父提交存在
三处错位、一处缺行。实际父子关系与红树复跑如下；按 W3/W4/W5 的 rebase 映射先例，
J-12 记录式接受该映射作为本批证据。

| 片 | 正文/记录 `baseline` | 当前链实际父提交 | 关系 |
| --- | --- | --- | --- |
| S1 | `f6c3c331f` | `8da435eb0` | 非直接父；`8da435eb0` 只改 `docs/roadmap.md` 与 LANG-54 条目，代码树同 `f6c3c331f` |
| S2 | `aa85098b5` | `aa85098b5` | 直接父（exact） |
| S3 | `489b336b8` | `489b336b8` | 直接父（exact） |
| S4 | `679bc23e7`（旧链） | `1b46fe982` | 旧链；两者 tree 相同 |
| S5 | 正文无；项目记录 `7e0a36c5e` | `7e0a36c5e` | 记录基线即直接父；缺提交正文行 |
| S6 | `0d3074136`（旧链） | `240c2a9a8` | 旧链；两者 tree 相同 |

复算命令与结果：

```console
$ for p in "b9a2a04e9 fc4227fab" "282184745 218524f33" "9b71316ff 1b46fe982" \
           "bd4fad731 795d99dfe" "ddb7a34c2 ac6396161" "8469dd380 b2aa87f9f"; do
      set -- $p
      printf '%s <- %s\n' "$2" "$(git rev-parse --short "$2^")"
  done
fc4227fab <- b9a2a04e9
218524f33 <- 282184745
1b46fe982 <- 9b71316ff
795d99dfe <- bd4fad731
ac6396161 <- ddb7a34c2
b2aa87f9f <- 8469dd380
```

- 父子 6/6：每个实现提交的直接父就是对应红提交。
- 红树 6/6：按实际父提交 `git archive` 后用该片夹具复跑，均 rc=1。
- 绿树 6/6：按实现提交 `git archive` 后复跑，均 rc=0。
- 旧链 sha `679bc23e7`/`0d3074136` 在当前 HEAD 不是祖先；其 tree 分别等于
  `1b46fe982`/`240c2a9a8`，所以「实现前树」的实质没有丢。该问题属记录形式，
  不是代码缺陷；不得据此改写提交历史。

## 6 治理签收与文档落点

本报告以同一证据记录以下签收（均为记录式，用户/自然人补签待）：

| 席位 | 记录 |
| --- | --- |
| VERIFY | 红/绿父子 6/6、红树 6/6 rc=1、绿树 6/6 rc=0；deps 4、seed 120/122、check-all 10、REF-1 150/0、IR 87/0、J-7 3/3 |
| EDITOR | 范围 = `selfhost/ct-ast/{build,semantics,program,emit,lir}`、`test/ref1`、`bootstrap`（仅 `gen-seed.sh` 生成）、`docs/planning`；未改用户语法/C ABI/诊断码；未 bump |
| REQ | 版本 **1.3.2 不变**；R6-2c 归 `v1-PH-3` 第三阶段维护工作流、不新增 phase；只签「G1 交付 + R6-2c 完成」，不签「P5 交付」「重构完成」 |
| REVIEW | 独立复跑 §2 全部门禁与 §1 结构断言；判定 R6-2c 完成、G1 交付成立、重构完成不成立 |

已更新：

- [REF-1 工作流](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md)（状态、S6 行、E5-7 收口口径、§5/§6/§9）
- [J-12 治理表](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-governance.md)（新增 R6-2c 行与 T-7 映射注）
- [W6 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-w6-report.md)（2026-12-07 后记）
- [R6-2c 立项方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-r6-2c-project.md)（§11 复核记录）
- [路线图](../roadmap.md)（REF-1 行与维护工作流注）

版本保持 **1.3.2**；未 bump、未 tag、未 push、未改 `CTC_VERSION`；本报告与上述文档
不涉及后续 feature phase。

## 7 残余风险与后续

1. `--exports` 的计数语义与 J-1 §2.3 不一致（按 `pub` 类型数而非 facade/函数族），
   建议另立 issue/decision 修正工具或改写判据；在修正前不得把它写成绿。
2. `--two-instance` 仍需实现（含每个 value/session/host 的 `test/ast/two_instance/<type>.ct`
   夹具与负例）；这是 J-1 的 W6/G1 目标，当前缺失。
3. `--opaque` 的方法计数与负例仍需按 D-045 补齐；`Arena` 8 方法 >5，生成头外部函数
   43/16/202 远高于 6/5/10；补齐前 D3 不能写「已满足」。
4. D-040 D1 的 108–109 / 800 / 86,422 是参考数而非本阶段门禁（D1.3）；若将来把它们
   入闸，需要先重钉基线并另立 decision，不能拿当前 123 / 35 / 92,375 直接判红或判绿。
5. T-7 的记录形式：后续若再做历史整理，应把 §5 的旧链 sha 映射补进记录，不改写提交；
   本次按 W3/W4/W5 先例接受映射。
6. 「G1 交付 + R6-2c 完成」不包含「P5 交付」；在 §4 的 1–3 项结清前，任何文档
   都不得写「重构完成」「全量 DoD 全绿」「REF-1 收口」。

## 8 2026-12-07 后记：R6-2d 尾项

> 追加记录，不修改上文 R6-2c 的时点结论。

R6-2d 在 `issue/ref1full`（基线 `62f83bd9a`）补齐三个可执行尾项：
`--opaque` 方法计数（`Lexer` 6/6、`Arena` 5/5、`Symbols` 9/10）、`--exports`
窄面（facade/`prefix_*`，14 份声明 ≤3）、`--two-instance`（25 份夹具）。
三命令 rc=0，check-all/seed/REF-1/J-7 绿；**仍不写「重构完成」**：D-045 的
生成头外部函数 43/16/202 与 singleton host 的真双实例构造仍是设计债。见
[R6-2d 报告](2026-12-07-ref1-full-rev.md)。
