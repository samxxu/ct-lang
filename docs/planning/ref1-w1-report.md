# REF-1 W1（P0）交付报告：程序模型与门禁基础设施

> 中文 · 性质：**W1 交付证据**（DEV 起草；VERIFY 认定红证、EDITOR 签范围、REVIEW 独立复核）。
> 基线 `aaa99bbe0`（发布代码侧 `2d444630f`，v1.3.1）；本波**不 bump 版本、不 tag、不 push**。
> 卡：[v1-PH-5](../phases/v1-PH-5/card.md)；规格：[J-1](ref1-j1-spec.md)；治理：[J-8/J-11/J-12](ref1-governance.md)。

## 0 结论

W1 P0 的代码与门禁交付已完成：`program/` 与 `build/` 落位，`emit` 不再 import
`frontend::module`，19 份 `module.toml` 把 14 个目标模块声明在今天的目录切片上，
三套 J-1 脚本可跑且基线在案，`Module` 由 56 字段拆为 `Program`/`UnitTable`/
`ImportTable`/`RunOptions`（最大 31 字段）。

**W1 不宣称「P0 交付」签收**：按 J-12，DEV 只填实现/提交列；红证由 VERIFY 认定、
范围由 EDITOR 签、独立复核由 REVIEW 做。本报告是提交给三方的证据包。

## 1 R1-1…R1-6 状态

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R1-1 | 先拆 `Module`（56 字段）为 `Program`/`UnitTable`/`ImportTable`/`RunOptions` | **完成**（字段口径） | `test/ref1/check_split.py`；`module_check --limits` |
| R1-2 | 抽出 `program/`（`Unit`/`MapTable`/`MapBind`/`Call`）；import 重写 | **完成**（`Boundary` 留在 `build/`，见 §5.1） | `test/ref1/run.sh R1-2`；`git log fd9d48f9a` |
| R1-3 | `emit` 去 `frontend::module`；反向依赖门禁 | **完成** | `layering_check.py --reverse-deps`；`test/ref1/run.sh R1-3` |
| R1-4 | `module.toml` + `module_check --check --recursive` | **完成**（19 声明/14 模块；`--tree` 属 G1，见 §5.4） | `module_check.py --check --recursive --baseline …` |
| R1-5 | 递归 `unit-name-lint` + `fn_size` 前缀 + `direct_read_check` | **完成** | 三脚本 `--selftest`；三份基线文件 |
| R1-6 | P0 证据、回滚、签收 | **证据包完成；签收待三家** | 本文件 §2/§4/§6 |

## 2 红证（T-7）

每片都是「`test(ref1): R<n>-<k> 红` → 实现」两个相邻提交；红证在**父提交的归档树**上复跑，
`baseline` 是父提交 sha（`git merge-base --is-ancestor <baseline> HEAD` 为真）。

| 任务 | 红提交 | baseline | 命令 | 原始输出（摘要） | rc |
| --- | --- | --- | --- | --- | --- |
| R1-5 | `82ffda5aa` | `aaa99bbe0` | `sh test/ref1/run.sh R1-5` | `3 passed, 6 failed`；`direct_read_check.py` / `module_check.py` 不存在；`fn_size.py: unrecognized arguments --all --prefix` | 1 |
| R1-1 | `ae5bf6784` | `b254806a5` | `sh test/ref1/run.sh R1-1` | `1 passed, 3 failed`；`Module has 56 fields (cap 40)`；`Program/UnitTable/ImportTable/RunOptions` 未声明 | 1 |
| R1-2 | `dde571088` | `4f01b4441` | `sh test/ref1/run.sh R1-2` | `0 passed, 6 failed`；`program/Unit.h.ct`/`MapTable.h.ct` 不存在；旧 namespace/import 仍在 | 1 |
| R1-3 | `6f13ea513` | `fd9d48f9a` | `sh test/ref1/run.sh R1-3` | `2 passed, 1 failed`；`layering_check.py: unrecognized arguments: --reverse-deps` | 1 |
| R1-4 | `7d898a9ca` | `a5c775312` | `sh test/ref1/run.sh R1-4` | `0 passed, 2 failed`；`0 files, 0 distinct modules`；无 `module.toml`/基线 | 1 |

实现提交（红提交的子提交）：R1-5 `b254806a5`、R1-1 `b0163d0b6`、R1-2 `fd9d48f9a`、
R1-3 `a5c775312`、R1-4 `796c366e9`。R1-5 另有一个工具修正 `1ef0accff`（`--type` 缺类型必须红）。

## 3 交付细节

### 3.1 R1-1 类型拆分（字段 ≤40）

| 类型 | 字段 | 内容 |
| --- | ---: | --- |
| `UnitTable` | 3 | `units` / `nunits` / `unitcap` |
| `ImportTable` | 4 | `incdirs` / `ninc` / `inccap` / `nsroot` |
| `Program` | 11 | 上述两表 + `build_mode` / `tgraph_*` / `outdir` / map/model 路径 |
| `RunOptions` | 31 | line / diag / check / emit / lib / abi / cc / flags |
| `Module` | 11 | 7 个协作者 + `path` + `builtins` + 一个 `Program` + 一个 `RunOptions` |

- 56 个叶子字段全部保留，只新增 4 个组合链接（`program`、`opts`、`unit_table`、
  `imports`）；`test/ref1/check_split.py` 用「5 类型字段和 − 4 链接 = 56」机械判定。
- 四个拆出的类型各占一个单元：`program/Program.h.ct`、`program/UnitTable.h.ct`、
  `program/ImportTable.h.ct`、`build/RunOptions.h.ct`；`builtins` 留在 `Module`
  （构建期状态，不是 emit/parse 读的程序模型），避免 `program -> build` 反边。
- 访问路径重写为归属对象（`self->program.unit_table.units`、`self->opts.emit_c`、
  `g_module.opts.cflags`），`Module.h.ct` / `Driver.h.ct` / `main.ct` 共 850 处。

### 3.2 R1-2 目录落位

| 目标模块 | 目录切片 |
| --- | --- |
| `program` | `program/`（`Unit`、`MapTable`+`MapBind`+`Call`、`UnitTable`、`ImportTable`、`Program`） |
| `build` | `build/`（`Module`/`BuildRun`、`RunOptions`、`ModuleBoundary`、`BuiltinLayer`、`CcCommand`、`RuntimeAmalgam`、`UnitGraph`）+ `tool/cache` |
| `source` | `runtime/text` + `tool/sh`；`ast` = `runtime/arena` |
| `grammar`/`symbols`/`lex` | `frontend/parse` / `frontend/sym` / `frontend/lex` |
| `semantics` | `frontend/type` + `backend/mem` + `backend/verify` |
| `tir`/`lir`/`emit` | `backend/*` |
| `diag`/`pkg`/`cli` | `tool/diag` / `tool/pkg` / `main.ct` + `tool/driver` |

`frontend/module` 目录消失；`namespace frontend::module` 零处；43 条 import 与
`ct_module_bind` / `module_get` / `ct_append_flags` / `ct_amalgam_trim_compile` 全部重写。

### 3.3 R1-3 反向依赖

`layering_check.py --reverse-deps`：`backend/emit` 不得 import `frontend::module` 或
`build::*`；`backend/lir`、`frontend/parse` 不得 import `build::*`。实测 1,020 条下层
import 行、0 违规；selftest 覆盖 `emit -> program` 绿、`emit -> frontend::module` 与
`emit -> build::Module` 红。

### 3.4 R1-4 module.toml

19 份声明覆盖 14 个目标模块（`module` / `owns` / `types` / `exports` / `deps`）。
`--check --recursive`：99 单元、19 声明、64 条实际依赖边、1 个环组
（`grammar`/`lir`/`semantics`/`tir`，W3 拆语义边界时消除）。环的 8 条边钉在
`tools/ref1-module-baseline.tsv`；新增环边即红。14 目录/旧目录消失是 `--tree`（G1，P5 末）。

### 3.5 R1-5 脚本与基线

| 脚本 | 能力 | 基线 |
| --- | --- | --- |
| `tools/direct_read_check.py` | 四类直读，行口径，`--max`/`--expect`/`--json`/`--selftest` | 8,746 行（`2d444630f`） |
| `tools/fn_size.py` | `--all --max`、`--prefix a,b --max`、`--json`、`--baseline` | 1,803 函数；5 个 >600（W3/W5/W6 债） |
| `tools/module_check.py` | `--check`/`--tree`/`--types`/`--limits`/`--opaque`/`--exports`/`--selftest` | 10 个类型超字段/方法上限 |
| `selfhost/unit-name-lint.sh` | `--recursive`、`--baseline`；默认行为不变 | 108 单元、28 个多主类型单元 |

基线语义是棘轮：已有的超限对象按当前值钉住，**增长或新增超限仍红**。

## 4 门禁结果

> 完整原始输出由 VERIFY 复跑；本节记录 DEV 本轮命令与退出码（TMPDIR 必须在仓库外，
> 否则 `c-boundary-wrap.sh` 把临时夹具当成仓库语料）。

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all（10 道） | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | `bash selfhost/check-ast.sh` | **1845 passed, 0 failed, 6 skipped** |
| warnings | gate 9（含在 check-all） | 绿（generated C `-Wall -Wextra`） |
| goldens | gate 12 + `check-emit-goldens` | **25/25**；emit goldens 4/4 |
| seed | `bash selfhost/check-seed.sh` | **OK**（99 .c + 101 .h；两轮逐字节；手改负例红） |
| pkg | gate 7 `bash test/pkg/run.sh` | **165 passed, 0 failed** |
| security | gate 14 `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL** |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks, no sanitizer report）** |
| 治理 | `bash tools/check.sh g0 g1 g4 g5 g6 g8 g9` | **全绿**：g0 1.18.0 / g1 12 卡 / g4 matrix / g5 91 判据 / g6 408 issues / g8 PN-2 / g9 1.18.0 |
| REF-1 任务集 | `sh test/ref1/run.sh` | **R1-1…R1-5 全绿**（4/11/3/2/9 passed, 0 failed） |

> `TMPDIR` 必须在仓库外（本轮用 `/tmp/ref1-tmp`）：`test/c-boundary-wrap.sh`
> 把仓库内的临时夹具当作语料，跳过 allow 注册表，导致 41 个假红。

## 5 偏差与未完成（必须由 EDITOR/VERIFY 裁定）

### 5.1 `Boundary` 留在 `build/`（R1-2 与路线文字不同）

路线 R1-2 括号里列了 `Boundary`；`ModuleBoundary.h.ct` 实际 import `Emitter`、
`Memory`、`Parser`、`Cache`，是构建工具面，不是程序模型。若随 `program/` 走，
`program` 会反向依赖 `emit`/`grammar`/`build`，与「program 只依赖 source」的目标层
和 R1-3 的零反向 import 冲突。本波把它留在 `build/`，W1 报告据此登记；
若 EDITOR 要求严格照路线，需要先拆该单元（P1/P2 的 source/build 边界）。

### 5.2 `Module` 仍有 58 个方法（W1 方法上限 50）

R1-1 只做字段拆分；方法仍挂在 `Module`（58 > 50）。任务与路线的 W1 硬判据是
**类型 ≤40 字段**；方法上限 50 在路线 §2.2 同表列出，未在本轮达成，登记为 W3
（`Expr`/`Parser`/`Stmt` 拆分时同一批处理）的债。

### 5.3 函数 ≤600 只对「本波触及对象」

`fn_size --all --max 600` 仍有 5 个存量函数超限（`lw_expr_body` 909、
`run` 866、`em_expr_mcall` 660、`lw_pw_expr` 647、`parse_type` 612）。按路线 §2.2
「阈值是本波触及对象的上限；未触及存量只许不变或下降」，它们分属 W5/W6/W3；
本波没有新增 >600 函数，5 个超限值已按当前值钉在 `tools/ref1-fn-baseline.tsv`，
只减不增。

### 5.4 14 目录判定在 G1，不在 W1

`module_check --check --recursive` 校验声明/namespace/owns/import 与环；
「一级目录恰为 14、旧目录消失」是 `--tree`，按 D-040 D2 在 P5 末（W6）判定。
W1 的 19 份声明把 14 个目标模块先声明在今天的 21 个目录切片上。

### 5.5 seed 重钉（必须由 REV 签）

R1-1/R1-2 改变了 `.ct` 的 namespace 与文件路径，编译器自身发射的 C 必然变化
（`#line "program/Unit.h.ct"`、`frontend_module_Unit` → `program_Unit`）。
「不重钉 seed」的前提是生成 C 逐字节不变，本波不成立。因此：
- 用户语料/`test/cases` 的发射 C 与改造前逐字节相同（`01_trait_basic` 已对照）；
- 编译器自举产物按 D-038 的允许范围重钉（`bash selfhost/gen-seed.sh`），版本仍 1.3.1；
  最终 seed 为 99 .c + 101 .h，`check-seed` 两轮逐字节一致；
- 重钉提交单列，附 `check-seed` 两轮一致与逐条差异摘要，归 REV 签。

### 5.6 `p88_metrics` live pin 更新

`docs/history/p88_metrics.md` 的 `emitted_after` 由 126474 更新为 126854（+380：
拆分类型声明、字段归属注释与 namespace 前缀）；`emitter_after` 1655 不变，
切片清单仍 76。该 pin 的维护规则写在文件内（「随每次 emitter 变更同步」）。

## 6 回滚

一任务一提交，单批回滚：

| 回滚 | 命令 | 影响 |
| --- | --- | --- |
| R1-4 | `git revert 796c366e9 7d898a9ca` | 删 19 份 module.toml 与环基线；代码不变 |
| R1-3 | `git revert a5c775312 6f13ea513` | 删反向依赖门禁；R1-2 的 import 面保留 |
| R1-2 | `git revert fd9d48f9a dde571088` | `program/`、`build/` 回 `frontend/module`；import 复原 |
| R1-1 | `git revert b0163d0b6 ae5bf6784` | 字段回 `Module` 56；行为不变 |
| R1-5 | `git revert b254806a5 1ef0accff 82ffda5aa` | 删三脚本与基线；`unit-name-lint` 回单层 |
| seed | `git revert <seed-sha>` | 回到 v1.3.1 的冻结 seed；此时 gate 13 会红（源码已变），仅作历史对照 |

回滚 R1-2 后必须同时回滚 R1-3/R1-4（它们依赖新路径）；回滚 R1-1 不影响 R1-2 的目录。

## 7 提交清单

```
796c366e9 feat(modules): R1-4 19 份 module.toml + 递归 module_check 绿
7d898a9ca test(ref1): R1-4 红
a5c775312 feat(layering): R1-3 反向依赖门禁 --reverse-deps
6f13ea513 test(ref1): R1-3 红
fd9d48f9a feat(program): R1-2 抽出 program/，构建编排落 build/
dde571088 test(ref1): R1-2 红
b0163d0b6 feat(module): R1-1 拆分 Module 为 Program/UnitTable/ImportTable/RunOptions
ae5bf6784 test(ref1): R1-1 红
1ef0accff fix(tools): R1-5 --type 缺类型必须报红
b254806a5 feat(tools): R1-5 三套 J-1 门禁脚本与基线
82ffda5aa test(ref1): R1-5 红
```

其后（同一波内）另有：`26d308fa9` 类型各占一单元、`aa634ec70` dogfood 域基线、
`09c2c89d5` 文档路径迁移、`9bcf5e6b4` p88 live pin、`bb014f3f3`/`314772e5b` seed 重钉，
以及本报告提交。

`git log --oneline aaa99bbe0..HEAD` 应再含 seed 重钉与本报告两个提交；版本仍 `1.3.1`。
