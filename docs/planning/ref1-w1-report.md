# REF-1 W1（P0）交付报告：程序模型与门禁基础设施

> 中文 · 性质：**W1 交付证据 + REV 阻断项闭环**（DEV 起草；VERIFY 认定红证、EDITOR 签范围、REVIEW 独立复核）。
> 基线 `aaa99bbe0`（发布代码侧 `2d444630f`，v1.3.1）；本波**不 bump 版本、不 tag、不 push**。
> 卡：[REF-1](ref1-workstream.md)；规格：[J-1](ref1-j1-spec.md)；治理：[J-8/J-11/J-12](ref1-governance.md)；
> 偏差：[D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)（Boundary）、[D-042](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-042.md)（seed 重钉）。
>
> **本版（REV 复核轮，2026-12-04）**：修正首版的 sha 链、红证 baseline、p88 pin 与门禁复跑口径；
> 补齐 `types.tsv` 与 W1 方法上限；Boundary 与 seed 偏差落成决定草案。**W1 仍不宣称「P0 交付」签收**：
> 按 J-12，DEV 只填实现/提交列；红证由 VERIFY 认定、范围由 EDITOR 签、独立复核由 REVIEW 做。
>
> **本版（REVIEW 复核轮，2026-12-05）**：REVIEW 判 W1「P0 交付」通过；§3/§8 的 rebase 前
> 旧 sha 已按本分支实际链更正（映射见 §10.3），§10 附复核命令、原始结果与未决签字。
> VERIFY/EDITOR/REQ 三行与用户补签仍待，故**不得写「W1 已收口」**。

## 0 结论

W1 P0 的代码与门禁交付已完成：`program/` 与 `build/` 落位，`emit` 不再 import
`frontend::module`，19 份 `module.toml` 把 14 个目标模块声明在今天的目录切片上，
三套 J-1 脚本可跑且基线在案，`Module` 由 56 字段拆为
`Program`/`UnitTable`/`ImportTable`/`RunOptions`（最大 31 字段），**方法数 58 → 50**
（W1 上限 50），`types.tsv` 以 **218** 行实际清单落位（108 是 W6/G1 目标分解）。

**未闭环（不得写成已签）**：J-12 的 VERIFY/EDITOR/REQ 三行、D-042 的 EDITOR 范围、
REF-1 不 bump，无 V-1 偏离；1.4.0 保留（W6 前确认）。D-041 的 EDITOR 范围/证据与 D-042 的
REV 逐文件认定已由 REVIEW 复核轮按证据登记（§10）；VERIFY 的独立认定仍未做。本报告 §9 逐条列出。

## 1 REV 阻断项闭环（逐条）

| # | 阻断项 | 处置 | 状态 | 证据 |
| --- | --- | --- | --- | --- |
| 1 | `Module` 方法 58 > W1 上限 50 | 8 个助手从 `ModuleOps` 移为同单元自由函数（`mod_*`），方法 50；行为与生成 C 不变（用户语料） | **闭环** | §4.7；`test/ref1/run.sh R1-1` 红 4/1 → 绿 5/0 |
| 2 | `types.tsv` 缺失 | 新增 `selfhost/types.tsv`（218 行，`module/type/kind`），`--types` 改为以文件为事实并校验 module.toml 互含 | **闭环**（口径重钉，见 §5.7） | §4.6；`--types --expect 218` 绿；`--expect 108` 如实红 |
| 3 | 报告/证据不可信 | 全部 sha 改为本分支实际链；红证改按**真实父提交**归档复跑；p88 pin 改实际值（`127758` → R1-1 方法拆分后 `127742`）；门禁逐条实跑；R1-5 计数按重放 | **闭环** | §3、§7、§8；REVIEW 轮更正 §3/§8 的 rebase 前旧 sha（§10.3） |
| 4 | `Boundary` 留 `build/` | 写 [D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)，同步方案/路线/模块图，明确 `program/` 不含 Boundary | **闭环**（EDITOR 范围/证据 2026-12-05；用户补签待） | §5.1；D-041 §6；`grep -rn 'Boundary' docs/...` 不再把 Boundary 写入 program 交付物 |
| 5 | seed 重钉越 D-022 | 写 [D-042](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-042.md)；登记 W1 每次重钉、理由、逐文件摘要；`check-seed` 保持绿 | **闭环**（REV 逐文件 2026-12-05；EDITOR 范围待签） | §5.5；D-042 §5；`ref1-w1-seed-pins.tsv`；`check-seed` 两轮绿 |
| 6 | T-4 回滚不可执行 | 每任务给命令；不可单独 revert 的改为「批次回滚边界 + 补偿 revert」，演练留原始输出 | **闭环（如实登记）** | §6 |
| 7 | 用户语义/ABI/版本 | 不改用户语法、C ABI、诊断码；不改 `CTC_VERSION`（1.3.1）；手不碰 `bootstrap/`（只由 `gen-seed.sh` 重发） | **闭环** | §4.8、§8；`#define CTC_VERSION "1.3.1"` 在 `aaa99bbe0` 与 HEAD 逐字相同（`git diff … | grep '^[-+].*CTC_VERSION ='` 为空） |

## 2 R1-1…R1-6 状态

| ID | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R1-1 | 先拆 `Module`（56 字段）为 `Program`/`UnitTable`/`ImportTable`/`RunOptions`；方法 ≤50 | **完成** | `test/ref1/check_split.py`；`module_check --limits --methods 50 --type Module` |
| R1-2 | 抽出 `program/`（`Unit`/`MapTable`/`MapBind`/`Call`）；import 重写 | **完成**（`Boundary` 留 `build/`，见 D-041） | `test/ref1/run.sh R1-2` |
| R1-3 | `emit` 去 `frontend::module`；反向依赖门禁 | **完成** | `layering_check.py --reverse-deps`；`test/ref1/run.sh R1-3` |
| R1-4 | `module.toml` + `module_check --check --recursive` | **完成**（19 声明/14 模块；`--tree` 属 G1，见 §5.4） | `module_check.py --check --recursive --baseline …` |
| R1-5 | 递归 `unit-name-lint` + `fn_size` 前缀 + `direct_read_check` + `--types` | **完成** | 三脚本 `--selftest`；四份基线/清单 |
| R1-6 | P0 证据、回滚、签收 | **证据包完成；签收待三家** | 本文件 |

## 3 红证（T-7，真实父提交 + 复跑）

**复跑口径**：`git archive <baseline> | tar -x -C /tmp/ref1-base/<task>`，再把该片**红色提交**的
`test/ref1/` 夹具覆盖上去（红证夹具本身由红色提交引入，baseline 里没有；不覆盖则复跑的是旧夹具，
不构成该片红证），`mkdir -p .temp` 后跑 `sh test/ref1/run.sh <task>`。`baseline` 是红色提交的
**真实父提交**，`git merge-base --is-ancestor <baseline> HEAD` 为真。**不使用工作树当前产物**。

| 任务 | 红提交（test） | baseline（真实父） | 命令 | 复跑计数 | rc |
| --- | --- | --- | --- | --- | --- |
| R1-5 | `08a3cfaea` | `aaa99bbe0` | `sh test/ref1/run.sh R1-5` | **2 passed, 7 failed**（原报告写 3/6，错） | 1 |
| R1-1 | `8be1b9734` | `fb320107f` | `sh test/ref1/run.sh R1-1` | **1 passed, 3 failed** | 1 |
| R1-2 | `684e43f60` | `6138f00e9` | `sh test/ref1/run.sh R1-2` | **0 passed, 6 failed** | 1 |
| R1-3 | `0031792e3` | `f0ff6579e` | `sh test/ref1/run.sh R1-3` | **2 passed, 1 failed** | 1 |
| R1-4 | `f7b78bf49` | `9f331440d` | `sh test/ref1/run.sh R1-4` | **0 passed, 2 failed** | 1 |
| R1-1 方法上限 | `5bdd34407` | `b2a6e3497` | `sh test/ref1/run.sh R1-1` | **4 passed, 1 failed** | 1 |
| types.tsv | `00d26b9b6` | `5321d9ac3` | `sh test/ref1/run.sh R1-5` | **10 passed, 1 failed**（仅 `types.tsv present`） | 1 |

实现提交（红提交的子提交）：R1-5 `184467da1`（+ 工具修正 `fb320107f`）、R1-1 `6138f00e9`、
R1-2 `f0ff6579e`、R1-3 `9f331440d`、R1-4 `dc1985398`；R1-1 方法上限 `5321d9ac3`、
types.tsv `6c53c52a7`。上表两行的旧 sha（`194997288`/`9d71cfa7c`）属 rebase 前旧链，
已按本分支实际链更正；等价树映射与复跑见 §10.3。

**原始输出（复跑，摘录）**：

```console
# R1-5 @ aaa99bbe0 + test/ref1/run.sh
  FAIL  direct_read_check selftest: ... tools/direct_read_check.py: No such file or directory
  ok    fn_size selftest
  FAIL  module_check selftest: ... tools/module_check.py: No such file or directory
  FAIL  fn_size all <=600 (baseline-pinned): ... unrecognized arguments: --all --max 600
  FAIL  fn_size new prefixes <=200: ... unrecognized arguments: --prefix ref1_,prog_ --max 200
  FAIL  unit-name-lint recursive (104 units, ...): every .h.ct unit has one main type
test/ref1: 2 passed, 7 failed        # rc=1
```

```console
# R1-1 @ fb320107f + test/ref1/run.sh
  FAIL  Module split preserves every field: check_split: FAIL: Program is not declared ...
  FAIL  Module <=40 fields after split:
        module_check: Module  fields  56 methods  58  frontend/module/Module.h.ct
        module_check: FAIL: Module fields 56 > 40
  FAIL  Program/UnitTable/RunOptions <=40 fields:
        module_check: FAIL: --type ImportTable: no such type declared in the tree
test/ref1: 1 passed, 3 failed        # rc=1
```

```console
# R1-2 @ 6138f00e9 + test/ref1/run.sh
  FAIL  program/Unit.type.ct exists: missing
  FAIL  program/MapTable.type.ct exists: missing
  FAIL  frontend/module program units moved out
  FAIL  no old program imports: .../frontend/module/ModuleBoundary.h.ct ...
  FAIL  no frontend::module namespace: the old namespace is still declared
  FAIL  program/MapTable carries MapBind and Call: missing
test/ref1: 0 passed, 6 failed        # rc=1
```

```console
# R1-3 @ f0ff6579e + test/ref1/run.sh
  ok    emit -> frontend::module import count = 0
  ok    layering_check green
  FAIL  reverse-dependency gate (emit !-> build):
        layering_check.py: error: unrecognized arguments: --reverse-deps
test/ref1: 2 passed, 1 failed        # rc=1
# R1-4 @ 9f331440d + test/ref1/run.sh
  FAIL  14 target modules declared: 0 files, 0 distinct modules
  FAIL  module_check --check --recursive (baseline-pinned): Traceback ...
test/ref1: 0 passed, 2 failed        # rc=1
```

> **R1-2 红提交的构成（如实登记）**：`684e43f60` 除 `test/ref1/run.sh` 外还含 10 个**纯重命名**
> （`frontend/module → build|program`，0 行内容变化）。所以直接在该红色提交树上跑同一断言是
> **4 passed, 4 failed**（`program/*.h.ct` 已在、namespace 未改）；上表的 **0/6** 是按 T-7
> 的 baseline 口径（实现落地前的 `6138f00e9` + 夹具）复跑。两处输出都保留，不混用。

## 4 交付细节

### 4.1 R1-1 类型拆分（字段 ≤40）

| 类型 | 字段 | 内容 |
| --- | ---: | --- |
| `UnitTable` | 3 | `units` / `nunits` / `unitcap` |
| `ImportTable` | 4 | `incdirs` / `ninc` / `inccap` / `nsroot` |
| `Program` | 11 | 上述两表 + `build_mode` / `tgraph_*` / `outdir` / map/model 路径 |
| `RunOptions` | 31 | line / diag / check / emit / lib / abi / cc / flags |
| `Module` | 11 | 7 个协作者 + `path` + `builtins` + 一个 `Program` + 一个 `RunOptions` |

- 56 个叶子字段全部保留，只新增 4 个组合链接（`program`、`opts`、`unit_table`、
  `imports`）；`test/ref1/check_split.py` 用「5 类型字段和 − 4 链接 = 56」机械判定。
- 四个拆出的类型各占一个单元：`program/Program.type.ct`、`program/UnitTable.type.ct`、
  `program/ImportTable.type.ct`、`build/RunOptions.h.ct`；`builtins` 留在 `Module`
  （构建期状态，不是 emit/parse 读的程序模型），避免 `program -> build` 反边。
- 访问路径重写为归属对象（`self->program.unit_table.units`、`self->opts.emit_c`、
  `g_module.opts.cflags`），`Module.h.ct` / `Driver.h.ct` / `main.ct` 共 850 处。

### 4.2 R1-2 目录落位

| 目标模块 | 目录切片 |
| --- | --- |
| `program` | `program/`（`Unit`、`MapTable`+`MapBind`+`Call`、`UnitTable`、`ImportTable`、`Program`）**不含 Boundary**（D-041） |
| `build` | `build/`（`Module`/`BuildRun`、`RunOptions`、`ModuleBoundary`、`BuiltinLayer`、`CcCommand`、`RuntimeAmalgam`、`UnitGraph`）+ `tool/cache` |
| `source` | `runtime/text` + `tool/sh`；`ast` = `runtime/arena` |
| `grammar`/`symbols`/`lex` | `frontend/parse` / `frontend/sym` / `frontend/lex` |
| `semantics` | `frontend/type` + `backend/mem` + `backend/verify` |
| `tir`/`lir`/`emit` | `backend/*` |
| `diag`/`pkg`/`cli` | `tool/diag` / `tool/pkg` / `main.ct` + `tool/driver` |

`frontend/module` 目录消失；`namespace frontend::module` 零处；43 条 import 与
`ct_module_bind` / `module_get` / `ct_append_flags` / `ct_amalgam_trim_compile` 全部重写。

### 4.3 R1-3 反向依赖

`layering_check.py --reverse-deps`：`backend/emit` 不得 import `frontend::module` 或
`build::*`；`backend/lir`、`frontend/parse` 不得 import `build::*`。实测 1,020 条下层
import 行、0 违规；selftest 覆盖 `emit -> program` 绿、`emit -> frontend::module` 与
`emit -> build::Module` 红。

### 4.4 R1-4 module.toml

19 份声明覆盖 14 个目标模块（`module` / `owns` / `types` / `exports` / `deps`）。
`--check --recursive`：99 单元、19 声明、64 条实际依赖边、1 个环组
（`grammar`/`lir`/`semantics`/`tir`，W3 拆语义边界时消除）。环的 8 条边钉在
`tools/ref1-module-baseline.tsv`；新增环边即红。14 目录/旧目录消失是 `--tree`（G1，P5 末）。
判绿命令必须带 `--baseline tools/ref1-module-baseline.tsv`；裸 `--check --recursive` 会把这 8 条
W3 债环边判红（见 §10.4），W1 不以裸命令判 E5-2。

### 4.5 R1-5 脚本与基线

| 脚本 | 能力 | 基线 |
| --- | --- | --- |
| `tools/direct_read_check.py` | 四类直读，行口径，`--max`/`--expect`/`--json`/`--selftest` | 8,746 行（`2d444630f`） |
| `tools/fn_size.py` | `--all --max`、`--prefix a,b --max`、`--json`、`--baseline` | 1,803 函数；5 个 >600（W3/W5/W6 债） |
| `tools/module_check.py` | `--check`/`--tree`/`--types`/`--limits`/`--opaque`/`--exports`/`--selftest` | 10 个类型超字段/方法上限（Module 已移出） |
| `selfhost/unit-name-lint.sh` | `--recursive`、`--baseline`；默认行为不变 | 108 单元、28 个多主类型单元 |

基线语义是棘轮：已有的超限对象按当前值钉住，**增长或新增超限仍红**。

### 4.6 `types.tsv`（W1 重钉：218）

- 文件：`selfhost/types.tsv`，列 `module<TAB>type<TAB>kind`，`kind ∈ value|session|host|row`。
- **口径**：一行 = 14 个模块切片里一个 `struct/union/enum` 声明；(module,type) 集合与
  `module.toml` 的 `types` **严格互含**（`--types` 双侧比对）。`kind=row` = 该类无方法
  （无行为，纯数据）；有行为类型按字段/方法规模记 `value`（≤5/≤5）、`session`（≤10/≤12）、
  `host`（其余有状态/facade 对象）。
- **W1 实测 218 行**；`python3 tools/module_check.py --types --expect 218` 绿，
  `--expect 108` 红（`types.tsv has 218 rows, expected 108`）。
- **为什么不是 108**：108 = 方案 §2.2 的目标分解（14 主类型 + 94 附属类型）；设计文档自述
  「今天已存在约 89 个，需新建/改名约 19 个」。W1 不得为凑数预造空壳类型（D-040 D1 的反面），
  所以 W1 钉**实际清单**，108 保留为 W6/G1 的 E5-7 判据（[J-1 §2.3 重钉注](ref1-j1-spec.md)）。
- 负例：`module_check --selftest` 覆盖缺文件、坏 kind、types.tsv 多行/少行（module.toml 互含）。
- **与 `--limits` 的边界**：`--limits` 的 `kind=row` 字段豁免目前仍由 `module.toml` 的 `rows`
  驱动（W1 只把 enum 自动视作 row）；`types.tsv` 的 `kind` 是清单分类，`--types` 校验它合法，
  但 W1 **不**因清单分类放宽字段棘轮。两个集合在 G1（E5-7）对齐：types.tsv 收敛到 108 时，
  `module.toml` 的 `rows` 与表内 `kind=row` 一并重钉。W1 的 R1-1 家族（Program/UnitTable/
  ImportTable/RunOptions）在 `--limits --type` 下仍按行为类型受 40 字段上限约束。

### 4.7 W1 方法上限：`Module` 58 → 50

8 个助手从 `ModuleOps` trait 与 impl 移为**同单元自由函数**（`static`，首参 `struct Module *`）：

| 原方法 | 自由函数 | 调用点（本单元） |
| --- | --- | ---: |
| `ensure_unit_capacity` | `mod_ensure_unit_capacity` | 1 |
| `ensure_incdir_capacity` | `mod_ensure_incdir_capacity` | 1 |
| `ensure_unit_dep_capacity` | `mod_ensure_unit_dep_capacity` | 1 |
| `io_header_mask` | `mod_io_header_mask` | 5 |
| `builtin_slot` | `mod_builtin_slot` | 14 |
| `builtin_live_for` | `mod_builtin_live_for` | 2 |
| `write_unit_header` | `mod_write_unit_header` | 2 |
| `emit_unit` | `mod_emit_unit` | 2 |

- 方法体逐行搬移，仅把隐式 `self` 改为显式 `m`；`ModuleOps` 只剩 50 个用例方法。
- 为什么选这 8 个：它们只在本单元被调用（不跨单元），是表增长/内置层槽查询/单元写出
  三类助手，不是 `Module` 的对外用例；其余 42 个方法被 `Driver` 等跨单元调用，不能下移。
- 行为：`test/ref1/run.sh R1-1` 由 4 passed/1 failed 转 5 passed/0 failed；
  `module_check --limits --methods 50 --type Module` 由
  `Module methods 58 > 50`（rc=1）转 `methods 50`（rc=0）。用户语料生成 C 由 goldens 25/25
  复核；编译器自身 seed 变化见 §5.5。

### 4.8 不改什么

- `selfhost/ct-ast/main.ct` 的 `CTC_VERSION` 仍 `1.3.1`；无 bump、无 tag、无 push。
- 用户语法、C ABI、诊断码、`--lib` 的 `nm` 面均未改；`test/cases/01_trait_basic` 的发射 C
  与改造前逐字节相同。
- `bootstrap/` 不手改：每次只由 `bash selfhost/gen-seed.sh` 重新发射（D-042）。

## 5 偏差与未完成（EDITOR/VERIFY/REV 裁定项）

### 5.1 `Boundary` 留在 `build/` → [D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)（EDITOR 已签）

路线 R1-2 / 方案 §4 P0 / 模块图 §4 原先把 `Boundary` 列进 `program/`。实际
`ModuleBoundary.h.ct` import `Emitter`/`Memory`/`Lexer`/`Parser`/`Symbols`/`TypeCheck`/
`Arena`/`Cache`/`Diag`/`Sh`，是构建工具面；迁 `program/` 会造 `program -> emit/grammar/
semantics/build` 四条反边，直接违反 R1-3。本波把它留在 `build/`，**`program/` 不含 Boundary**，
三处文字已按 D-041 同步。D-041 状态 `accepted`：EDITOR 范围/证据通过（2026-12-05），用户补签待。

### 5.2 `Module` 方法上限已达成（58 → 50）

原 §5.2 把它登记为 W3 债；REV 指出 W1 路线 §2.2 的方法上限就是 50。本版已在 W1 拆到 50，
不再把它推到 W3。W3 的 25 方法上限仍需在拆 `Expr`/`Parser`/`Stmt` 时达成。

### 5.3 函数 ≤600 只对「本波触及对象」

`fn_size --all --max 600` 仍有 5 个存量函数超限（`lw_expr_body` 909、`run` 866、
`em_expr_mcall` 660、`lw_pw_expr` 647、`parse_type` 612）。按路线 §2.2「阈值是本波触及对象的
上限；未触及存量只许不变或下降」，它们分属 W5/W6/W3；本波没有新增 >600 函数，
5 个超限值已按当前值钉在 `tools/ref1-fn-baseline.tsv`，只减不增。

### 5.4 14 目录判定在 G1，不在 W1

`module_check --check --recursive` 校验声明/namespace/owns/import 与环；
「一级目录恰为 14、旧目录消失」是 `--tree`，按 D-040 D2 在 P5 末（W6）判定。
W1 的 19 份声明把 14 个目标模块先声明在今天的 21 个目录切片上。

### 5.5 seed 重钉越 D-022 → [D-042](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-042.md)（REV 已签）

R1-1/R1-2 改变 `.ct` 的 namespace、路径与类型单元，编译器自身发射的 C 必然变化；D-022 的
「只发版重钉」前提（生成 C 逐字节不变）在本波不成立。W1 的重钉全部由 `gen-seed.sh` 完成，
版本仍 `1.3.1`，用户语料/`test/cases` 的发射 C 逐字节不变，`check-seed` 两轮绿：

| # | 提交 | 触发 | 规模（.c + .h / 文件数 / +−） |
| --- | --- | --- | --- |
| 1 | `ebb96ad7c` | R1-1/R1-2 namespace/路径 | 95 + 97 / 190 文件 / +6231 −5463 |
| 2 | `7c9d2405b` | 类型各占一单元（99 + 101） | 99 + 101 / 198 文件 / +3026 −1193 |
| 3 | `efba962f3` | R1-1 方法 58→50（自由函数） | 99 + 101 / 3 文件 / +335 −359（155590 行） |

逐文件（含 sha256 前后值、+/− 行数）见 `docs/planning/ref1-w1-seed-pins.tsv`。
D-042 的规则：W1–W6 每波允许一次按需重钉、必须 `gen-seed.sh`、必须附逐文件摘要与两轮
`check-seed`、必须由 REV 签收、版本不动；不签则 seed 与触发它的源提交同批回滚。

> 备注：`7c9d2405b` 的提交正文写「前一次重钉（314772e5b）」，该 sha 属于 rebase 前的旧链，
> 在本分支的实际前一次是 `ebb96ad7c`；历史提交不改写，按本表为准。第 3 次重钉的
> `fd0043631` 同样是 rebase 前同树标签，本分支实际是 `efba962f3`（D-042 §2/§4 同步改正；
> `ref1-w1-seed-pins.tsv` 的 3 行旧标签由 D-042 注说明，哈希本身 391/391 行已复核）。

### 5.6 `p88_metrics` live pin 实际值

`docs/history/p88_metrics.md` 头部的 `emitted_after`：首版报告写 **126854**（错，那是中间提交
`ed5c1fee0` 的值）；在 `b2a6e3497` 实际是 **127758**（`cd6f177a9` 因类型各占一单元更新）；
R1-1 方法 58→50 后实际是 **127742**（−16：8 个 vtable 槽/方法原型减少，仅编译器自身源码，
`p88_metrics.sh` 9 passed, 0 failed）。`emitter_after` 1655、切片清单 76 不变。

### 5.7 `types.tsv` 108 与 218 的口径

见 §4.6。W1 钉 218；`--expect 108` 是 W6/G1（E5-7）判据。W1 的 `--types --expect 218`
是「当前清单 + module.toml 互含」的机械判据，不是把 108 目标改成 218 的**永久**口径。

## 6 回滚（T-4）

### 6.1 原则

W1 的提交是**依赖链**，不是 5 个互不相干的补丁：R1-2 依赖 R1-1 的字段拆分，R1-3/R1-4 依赖
R1-2 的路径，seed 与 p88 pin 依赖全部源码形状。因此 **T-4 的「单独 revert 任一任务」在链尾不成立**；
本版如实登记为「**批次回滚边界 + 补偿 revert**」，不伪造单提交回滚。

### 6.2 每任务的可执行结论

| 任务 | 能单独 revert？ | 可执行策略 | 实测 |
| --- | --- | --- | --- |
| R1-5 三脚本 | **否**（R1-1/R1-4 的验收命令会调用 `module_check`） | 批次边界 α（`aaa99bbe0`） | 边界 revert 干净；补偿移除 **CONFLICT**（`modify/delete: tools/module_check.py`），证明确是前置 |
| R1-1 字段拆分 | **否**（R1-2、类型各占一单元 `62506c033`、seed 依赖） | 批次边界 β（`fb320107f`） | 边界 revert 干净；补偿移除干净，但回放后继冲突 |
| R1-2 目录抽取 | **否**（R1-3/R1-4 的路径、seed 依赖） | 批次边界 γ（`6138f00e9`） | 边界 revert 干净；补偿移除干净，回放后继冲突 |
| R1-3 反向门禁 | **是（补偿）** | 边界 δ（`f0ff6579e`）+ `git revert 9f331440d 0031792e3` | 补偿移除 **CLEAN**；回放 R1-4 时 `run.sh`/seed 冲突（说明不能只退 R1-3 而保 R1-4 的完整交付物） |
| R1-4 module.toml | **否**（`62506c033` 改了 `build/program` 的 `module.toml`） | 批次边界 ε（`9f331440d`） | 边界 revert 干净；补偿移除干净 |
| seed 重钉 | **否**（必须与源提交配对，单退即 `check-seed` 红） | 边界 ζ（`dc1985398`）或与源提交同批 | 见 §6.3 注 |
| D-041 / D-042 / 本报告 | **是** | `git revert <docs-sha>` | 纯文档，无后继依赖 |

### 6.3 批次回滚边界（suffix revert，可执行）

每个边界 `B` 的回滚 = 把 `B..HEAD` 的全部提交一次性反向应用（反向拓扑序，
`git revert --no-commit $(git rev-list --reverse B..HEAD)`），演练时对照 `git archive B` 的树。
**这是 T-4 在本链上的最小可执行单位**：回滚到边界后，边界之前的门禁保持绿。

| 边界 | sha | 覆盖 | 回滚后状态 |
| --- | --- | --- | --- |
| α（W0 后） | `aaa99bbe0` | 整波 W1 | 回到 v1.3.1 发布代码侧；seed/goldens/check-all 绿 |
| β（R1-5 后） | `fb320107f` | R1-1…R1-6 + 本版 | 三脚本与基线保留，源码回 56 字段/旧目录 |
| γ（R1-1 后） | `6138f00e9` | R1-2… + 本版 | 字段拆分保留，目录回 `frontend/module` |
| δ（R1-2 后） | `f0ff6579e` | R1-3/R1-4 + 本版 | `program/`/`build/` 保留，反向门禁/module.toml 回退 |
| ε（R1-3 后） | `9f331440d` | R1-4 + 本版 | 反向门禁保留，module.toml 回退 |
| ζ（R1-4 后） | `dc1985398` | seed/p88/类型单元/本版 | module.toml 保留，seed 回到 W1 第一次重钉前 |

> **注意**：回滚到 ζ 之后（即撤销 `ebb96ad7c` 及以后）会同时撤销 seed 重钉与源形状；
> 只回滚 seed 提交会让 `check-seed` 红（seed 与源码不同源），所以 seed 必须与触发它的源批次同批回滚。

### 6.4 中间任务的补偿 revert

要只移除 R1-x 而保留后继（例如只退 R1-3、保留 R1-4），执行「补偿 revert」：

```console
# 1) 先把 R1-x 之下的后继整体反向应用到 R1-x 的父提交（suffix revert）
git revert --no-commit $(git rev-list --reverse <R1-x-parent>..HEAD)
# 2) 此时 R1-x 的提交可以干净反向应用
git revert --no-commit <R1-x-test> <R1-x-impl>
# 3) 提交这个补偿批次
git commit -m 'revert(ref1): 移除 R1-x（补偿 revert，保留后继）'
# 4) 再把后继回放（必要时手工解冲突；冲突即说明该后继依赖 R1-x，不能单独移除）
git cherry-pick <后继提交...>
```

**判据**：第 4 步冲突非空 ⇒ 该任务与后继不可分割，登记为同一批次边界，不得声称单独回滚。
本链的实测结论：R1-3 之后的任务都能回放到 R1-2 的父提交（`6138f00e9`），但 R1-1 与 R1-2 之间
因类型单元（`62506c033`）与 seed 互相依赖，不可单独移除，归入边界 γ 之前的批次。

### 6.5 演练证据（`/tmp/ref1-rollback` 克隆，不推远端）

```console
$ git clone --no-hardlinks . /tmp/ref1-rollback && cd /tmp/ref1-rollback
# newest-first; `git rev-list B..HEAD` (NOT --reverse)
$ git revert --no-commit $(git rev-list <B>..HEAD)
$ git diff --quiet <B> && git diff --cached --quiet <B>

aaa99bbe0 REVERT-OK tree==aaa99bbe0
fb320107f REVERT-OK tree==fb320107f
6138f00e9 REVERT-OK tree==6138f00e9
f0ff6579e REVERT-OK tree==f0ff6579e
9f331440d REVERT-OK tree==9f331440d
dc1985398 REVERT-OK tree==dc1985398
```

- 反向顺序必须是 **newest-first**：用 `--reverse` 会从最旧提交开始反向应用，
  在文件重命名/测试段落上立刻冲突（实测 6/6 CONFLICT）。
- 补偿移除（先 suffix revert 到任务父提交，再 revert 任务提交）：
  R1-1/R1-2/R1-3/R1-4 的**移除步骤**都 CLEAN；R1-5 CONFLICT（它是前置）。
- 回放后继：`git cherry-pick` 会在 `test/ref1/run.sh` 段与 seed 提交上冲突；
  因此**中间任务不能声称“单独回滚后其他任务门禁不受影响”**，T-4 按批次边界执行，
  这正是本表“能单独 revert？”列如实写“否”的原因。

### 6.6 回滚后必须重跑的门禁

批次回滚提交上至少重跑：`bash tools/check.sh g0`、`g4`、`g8`、
`python3 tools/module_check.py --check --recursive`、`bash selfhost/check-seed.sh`
（若边界在 seed 之后）。`check-all` 只在整波回滚（α）后作为窗口外验证。

## 7 门禁（逐条实跑）

> **首版错误**：报告写 `bash tools/check.sh g0 g1 g4 g5 g6 g8 g9` 一次跑多门，但该脚本只取
> `$1`，后面的参数被忽略——等于只跑了 g0。本版**逐条**跑并记录每条退出码。
> `TMPDIR` 必须在仓库外（`/tmp/ref1-w1fix-tmp`），否则 `test/c-boundary-wrap.sh` 把临时夹具
> 当成仓库语料。

| 门禁 | 命令 | 结果（原始输出末行） |
| --- | --- | --- |
| g0 | `bash tools/check.sh g0` | `g0: OK (block 1.18.0, session-map present)` rc=0 |
| g1 | `bash tools/check.sh g1` | `g1: OK (12 active phase cards …)` rc=0 |
| g2 | `bash tools/check.sh g2` | `g2: OK (9 interface doc(s), 25 ACC row(s))` rc=0 |
| g4 | `bash tools/check.sh g4` | `check-docs: OK (576 files, 1060 Markdown…)`；`matrix: OK` rc=0 |
| g5 | `bash tools/check.sh g5` | `g5: OK (91 criteria …)` rc=0 |
| g6 | `bash tools/check.sh g6` | `g6: OK (408 issues; verified=385 …)` rc=0 |
| g7 | `bash tools/check.sh g7` | `g7: OK (secret scan 0 hits; check-warnings green)` rc=0 |
| g8 | `bash tools/check.sh g8` | `g8: OK (PN-2 version coherence; 9 legacy offsets)` rc=0 |
| g9 | `bash tools/check.sh g9` | `g9: OK (spec 1.18.0, sha256 27a6456db1b1…)` rc=0 |
| check-all（10 道） | `bash selfhost/check-all.sh` | **`check-all: OK (10 hard gates green)` rc=0** |
| check-ast | `bash selfhost/check-ast.sh` | **`== summary: 1845 passed, 0 failed, 6 skipped ==`** rc=0 |
| warnings | gate 9（含在 check-all） | `check-warnings: 715 ok, 0 failed` |
| goldens | gate 12 + `check-emit-goldens` | `check-goldens-ast: 25/25`；`check-emit-goldens: 4/4` rc=0（经 `test/make-ct-ast-wrapper.sh`，允许 registry 内的 5 个 `test/cases` C-interop 行） |
| seed | `bash selfhost/check-seed.sh` | `check-seed: OK (99 .c + 101 .h, two rebuild rounds byte-identical, hand-edit negative red)` rc=0 |
| pkg | gate 7 `bash test/pkg/run.sh` | `pkg33: OK (long store, lock, index and lock-root paths)`；`pkg: OK`（check-all gate 7） |
| security | gate 14 `bash test/security/run.sh` | `security probes: 10 PASS, 0 EXPECTED-FAIL`；`security probes: OK` |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `check-sanitizers: OK (711 checks, no sanitizer report)` rc=0 |
| REF-1 任务集 | `sh test/ref1/run.sh` | `test/ref1: 32 passed, 0 failed` rc=0（R1-1 5、R1-2 8、R1-3 3、R1-4 2、R1-5 11） |
| rollback rehearsal | suffix revert α..ζ in `/tmp` clone | **6/6 `REVERT-OK tree==<边界>`**（newest-first；`--reverse` 6/6 CONFLICT，见 §6.5） |

## 8 提交清单（本分支实际链）

```text
(本提交)   docs(ref1): W1 复核签收（REV/REVIEW 证据 + sha 更正）
8e5c32ee1  docs(ref1): R1-6 W1 报告修正（真实 sha/红证/p88 127742/门禁逐条/回滚）
e2889ff77  docs(ref1): D-042 W1 seed 重钉偏差（REV 已签）+ 逐文件摘要
f3831b966  docs(ref1): D-041 Boundary 留 build/（EDITOR 已签）+ 模块图/路线同步
efba962f3  chore(seed): R1-1 方法 58→50 后重钉 bootstrap/ct-ast
6c53c52a7  feat(tools): R1-5 types.tsv（218 行）+ --types 以文件为事实
00d26b9b6  test(ref1): R1-5 types.tsv 218 行清单 红
5321d9ac3  refactor(program): R1-1 Module 方法 58→50（8 助手转自由函数）
5bdd34407  test(ref1): R1-1 方法上限 50 红
b2a6e3497 docs(ref1): R1-6 W1 交付报告（红证/门禁/回滚/未完成）   ← 首版（本版修正）
cd6f177a9 docs(ref1): p88_metrics live pin 126854 -> 127758
7c9d2405b chore(seed): R1-1/R1-2 类型单元落位后重钉 bootstrap/ct-ast
62506c033 refactor(program): R1-1/R1-2 让拆分后的类型各占一个单元
ed5c1fee0 docs(ref1): p88_metrics live pin 126474 -> 126854
f7d3ef691 docs(ref1): 更新 frontend/module 引用为 build/ 与 program/
ebb96ad7c chore(seed): REF-1 W1 重钉 bootstrap/ct-ast（版本仍 1.3.1）
b0cd51758 fix(tools): R1-2 同步 dogfood 域基线（frontend/module → build + program）
dc1985398 feat(modules): R1-4 19 份 module.toml + 递归 module_check 绿
f7b78bf49 test(ref1): R1-4 红
9f331440d feat(layering): R1-3 反向依赖门禁 --reverse-deps
0031792e3 test(ref1): R1-3 红
f0ff6579e feat(program): R1-2 抽出 program/，构建编排落 build/
684e43f60 test(ref1): R1-2 红
6138f00e9 feat(module): R1-1 拆分 Module 为 Program/UnitTable/ImportTable/RunOptions
8be1b9734 test(ref1): R1-1 红
fb320107f fix(tools): R1-5 --type 缺类型必须报红
184467da1 feat(tools): R1-5 三套 J-1 门禁脚本与基线
08a3cfaea test(ref1): R1-5 红
aaa99bbe0 docs(ref1): W0 收口（VERIFY/EDITOR/REQ 签收 + 口径修正）
```

`git log --oneline aaa99bbe0..HEAD`（截至 `8e5c32ee1`）= 19 个既有提交 + REV 轮 8 个提交
（共 27）；本复核另加 1 个文档提交（列表首行，共 28）。版本仍 `1.3.1`。
首版报告的 sha（`82ffda5aa`/`ae5bf6784`/`dde571088`/`6f13ea513`/`7d898a9ca` 等）属于
rebase 前的旧链；本版按本分支实际链替换。§3/§8 修订前的另一组旧值
（`a044ac805`/`5f307bf19`/`fd0043631`/`94ee9776f`/`9d71cfa7c`/`46aac5ded`/`194997288`）同样是
rebase 前同树提交，映射见 §10.3。

## 9 未闭环 / 待签（不得写成已签）

| # | 项 | 谁 | 现状 |
| --- | --- | --- | --- |
| 1 | W1 红证认定（本报告 §3） | VERIFY | 待签（REVIEW 已复跑，见 §10；VERIFY 独立认定未做） |
| 2 | W1 范围与证据 | EDITOR | 待签（D-041 已由 EDITOR 复核；W1 整批范围未签） |
| 3 | W1 独立复核 | REVIEW | **通过（2026-12-05，§10；self-review，用户补签待）** |
| 4 | D-041 Boundary 偏差 | EDITOR | **范围/证据通过（2026-12-05；用户补签待）** |
| 5 | D-042 seed 重钉规则 | REV（+EDITOR 范围） | **REV 逐文件认定通过（2026-12-05）；EDITOR 范围待签** |
| 6 | REF-1 版本口径（不 bump、1.4.0 保留） | REQ | 已改（2026-12-05） |
| 7 | G1/E5-7 的 108 类型、14 目录 | W2–W6 | 未到判定时点 |

## 10 REV/REVIEW 复核（2026-12-05）

> 席位：REV（D-042 逐文件认定、红证与 sha 复核）兼 REVIEW（W1 独立复核）。
> 本仓单会话；按 J-12 3.1.3 标 `self-review`，不冒充自然人独立签名，用户补签待。

### 10.1 结论

**W1「P0 交付」：REVIEW 判通过（复核代码树 `8e5c32ee1`；签收提交仅改治理/报告文本）。** 实质交付、红证、门禁与回滚均复现；
无未过的实质交付项。按 J-12，本批仍缺 VERIFY/EDITOR/REQ 三行与用户补签，D-042 的 EDITOR
范围亦待签，故**不得写「W1 已收口」或「四方签收完成」**。

### 10.2 复核命令与结果

| 项 | 命令 | 结果 |
| --- | --- | --- |
| Module 方法 ≤50 | `python3 tools/module_check.py --limits --methods 50 --type Module` | `Module fields 11 methods 50  build/Module.h.ct` rc=0 |
| `types.tsv` 218 | `python3 tools/module_check.py --types --expect 218` | `types.tsv: 218 row(s)` rc=0；文件 229 行 = 218 数据行 + 11 注释行 |
| 108 未达标如实红 | `python3 tools/module_check.py --types --expect 108` | rc=1：`types.tsv has 218 rows, expected 108` |
| R1-1 方法红证 | `git archive b2a6e3497` + `5bdd34407:test/ref1/run.sh`，`sh test/ref1/run.sh R1-1` | 4 passed, 1 failed（`Module methods 58 > 50`），rc=1 |
| types.tsv 红证 | `git archive 5321d9ac3` + `00d26b9b6:test/ref1/run.sh`，`sh test/ref1/run.sh R1-5` | 10 passed, 1 failed（仅 `types.tsv present`），rc=1 |
| 其余红证（§3） | 按 §3 的 baseline + 夹具复跑（先 `mkdir -p .temp`） | R1-5 **2/7**、R1-1 **1/3**、R1-2 **0/6**、R1-3 **2/1**、R1-4 **0/2**，均与 §3 一致，rc=1 |
| REF-1 全量 | `sh test/ref1/run.sh` | `32 passed, 0 failed` rc=0 |
| D-041 import 面 | `grep -n '^import' selfhost/ct-ast/build/ModuleBoundary.type.ct` | 12 条，含 `program::Unit`，含 emit/grammar/semantics/build 依赖 |
| D-041 零反边 | `python3 tools/layering_check.py --reverse-deps` | `1020 lower-layer import line(s) checked`；`OK (no lower layer imports build/)` rc=0 |
| D-041 模块归属 | `python3 tools/module_check.py --check --recursive --baseline tools/ref1-module-baseline.tsv` | `99 unit(s), 19 declaration(s), 64 edge(s), 1 cycle(s)` rc=0；`program/module.toml` `deps = []`、不含 `ModuleBoundary` |
| D-042 逐文件 | 按 TSV 391 行逐行复算 `sha256_before/after` 与 `git diff --numstat` | 190（`ebb96ad7c`）+ 198（`7c9d2405b`）+ 3（`efba962f3`）= 391/391，0 失败 |
| D-042 两轮 | `bash selfhost/check-seed.sh` | `OK (99 .c + 101 .h, two rebuild rounds byte-identical, hand-edit negative red)` rc=0 |
| T-4 回滚 | `/tmp` clone，`git revert --no-commit $(git rev-list <B>..HEAD)`，`git diff --quiet <B>` + `git diff --cached --quiet <B>` | `aaa99bbe0`/`fb320107f`/`6138f00e9`/`f0ff6579e`/`9f331440d`/`dc1985398` 六边界 **6/6 REVERT-OK tree==边界** |
| check-all 10 | `bash selfhost/check-all.sh` | `check-all: OK (10 hard gates green)` rc=0 |
| check-ast | `bash selfhost/check-ast.sh` | `summary: 1845 passed, 0 failed, 6 skipped` rc=0 |
| check-docs | `python3 test/docs/check-docs.py` | `check-docs: OK`（5,270 links / 1,060 Markdown / 32 signoff(s)）rc=0 |
| 治理门禁 | `bash tools/check.sh` g0、g1、g4、g6、g8、g9（逐条） | 均 rc=0（g0 因规范来源不在场按规范 skip 块体逐字，非红） |
| 版本/发布面 | `grep CTC_VERSION selfhost/ct-ast/main.ct`；`git tag --points-at HEAD`、`git tag --points-at efba962f3` | `1.3.1`；无 tag；`git diff aaa99bbe0..HEAD -- docs/version-log.txt` 为空 |

### 10.3 sha 更正（rebase 前后同树映射）

本分支在报告写完后被 rebase，旧 sha 仍可 `git cat-file`，但不在 `HEAD` 祖先链上。
两两树相同，故证据可按旧树或新树复跑；报告正文已改用实际链。

| 报告旧值（rebase 前） | 本分支实际 | 树 |
| --- | --- | --- |
| `a044ac805`（D-042） | `e2889ff77` | `0fd3cb3723` |
| `5f307bf19`（D-041） | `f3831b966` | `0235c26ab2` |
| `fd0043631`（第 3 次 seed） | `efba962f3` | `002715eaa3` |
| `94ee9776f`（types.tsv feat） | `6c53c52a7` | `dcfdea617a` |
| `9d71cfa7c`（types.tsv 红） | `00d26b9b6` | `961b0a0c4b` |
| `46aac5ded`（方法 58→50） | `5321d9ac3` | `7ee6949949` |
| `194997288`（方法红） | `5bdd34407` | `a929766e95` |

T-7 门槛按实际链检查：方法红证的 baseline `b2a6e3497` 是 `5bdd34407` 的父提交；
types.tsv 红证的 baseline `5321d9ac3` 是 `00d26b9b6` 的父提交；两者都是 `HEAD` 祖先。

### 10.4 口径注：`module_check` 的环基线

裸 `python3 tools/module_check.py --check --recursive` 在本树仍 rc=1，报 8 条 pinned 环边
（`grammar/lir/semantics/tir` 组，W3 语义边界拆除）。W1 的 R1-4、`test/ref1/run.sh` 与
本复核用的是 `--baseline tools/ref1-module-baseline.tsv`（rc=0）。该环是 W0 既有债，
不是 W1 新增；但 J-1 §2.2-3 写「依赖图无环」，卡面 E5-2 与方案 §4 P0 写裸命令，
**目前没有一条 decision 登记这个 baseline 口径**。本复核不据此否决 P0 实质交付，
但把它列为未决口径：建议 EDITOR/REQ 在 W1 范围签收中明确 baseline-pinned 口径，
或在 W2 前补一条 decision；否则 E5-2 按字面不算全绿。

### 10.5 未决签字

| # | 项 | 谁 | 状态 |
| --- | --- | --- | --- |
| 1 | J-12 W1 VERIFY 行 | VERIFY | 待签（本复核只复跑红证，不冒充 VERIFY） |
| 2 | J-12 W1 EDITOR 行（整批范围） | EDITOR | 待签（D-041 单条已签） |
| 3 | J-12 W1 REQ 行 | REQ | —（W1 不动版本；若按 J-11 需行签字，未见独立记录） |
| 4 | D-042 EDITOR 范围 | EDITOR | 待签（未签前规则不用于 W2 之后） |
| 5 | D-041/D-042 与 J-12 签名的用户补签 | USER | 待补（single-session `self-review`） |
| 6 | REF-1 版本口径（不 bump、1.4.0 保留） | REQ | 已改（2026-12-05） |
| 7 | `module_check` 环 baseline 口径 | EDITOR/REQ | 未决（§10.4） |
| 8 | 工作流状态已更新为 W2 | REQ | 已完成 |
