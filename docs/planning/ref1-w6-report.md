# REF-1 W6（P5）状态报告：R6-2 收口两片、直读归零，G1 交付未达成

> **2026-12-06 终局判定后记**：本报告是 W6 开工片的时点记录。W6 后续经
> W6b–W8 收口后，独立复核按 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) D2 判定
> **「G1 交付」成立（记录式）**；**R6-2c 不属 G1 必要条件、转 P5 后续**，
> 未做，故不签「P5 交付」。见 [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md) 与
> [W8 报告](ref1-w8-report.md)。本报告正文保留当轮结论，不改写历史。

> **本报告不写「重构完成」，也不写「W5 收口」。** W6 的收口判据是
> [工作流 §3 E5-7](ref1-workstream.md)：14 模块 / 108 类型 / 类型 ≤12/12 /
> 函数 ≤250 / 直读 = 0 / 全量 DoD 绿。实测仍有三项未成立，因此 R6-4 的结论是
> **「G1 交付」未达成**；本轮交付 R6-2（两片）、R6-DOD（直读归零）、
> `emit_impls` 函数 cap 与探针适配。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6b`，分支 `issue/ref1w6b` |
| 基线 | `15b14d33d`（本轮开工前的 W6 HEAD） |
| 版本 | **1.3.1 不动**；不 push、不 tag、不改 `CTC_VERSION`、不手改 `bootstrap/` |
| 时点 | 2026-12-06 |
| 席位 | DEV（实现与红证）；VERIFY/EDITOR/REQ 记录式待签 |
| 依据 | [REF-1 卡](ref1-workstream.md) · [路线 §3 W6](selfhost-refactor-roadmap.md) · [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-2a | `load_unit` 448→171、`br_options` 367→122；拆出 4+3 个阶段函数，全部 ≤250 | **交付** | §2.1；`test/ref1/run.sh R6-2` |
| R6-2b | `Module` 方法 50→12；38 个阶段/查询方法外移为顶层 `module_*`；9 个窄入口给 Driver | **交付** | §2.2；`check_r6_2_methods.py` |
| R6-DOD | `->sup->` 直读 2,261→0；62 个 `ps_*` 入口；distinct-call 容量 2048→4096 | **交付** | §3；`direct_read_check --expect 0` |
| W6-fn1 | `emit_impls` 532→193（+207/149 两个阶段） | **交付** | §4；`test/ref1/run.sh R6-2` |
| R6-3 | `pkg` co-change 证据，结论不新增子模块 | 证据交付 | [pkg 证据](ref1-w6-pkg-cochange.md) |
| R6-5 | 文件大小评估（不作门禁） | 评估交付 | [文件大小评估](ref1-w6-file-size.md) |
| R6-1 | `Driver::run` 866 → 54 行；`Command` + 子命令 | 交付（前一轮） | 父提交链 |
| R6-4a | return-place 单一决策 + AST/LIR 适配器 | 交付（前一轮） | 父提交链 |
| R6-2c | `build` 只做编排（依赖只到 program/semantics/emit/lir） | **未达成** | 模块 deps 仍 11 个（§5） |
| R6-2/pkg | `pkg_index_refresh` 450→≤250 | **未开工** | §7 |
| R6-4 | 全量 DoD 复跑与 G1 判定 | **判定完成：G1 交付未达成** | §5 |

## 1 T-7 映射（先红后绿）

| 任务 | 红提交 | 实现提交 | 红证（原始输出） |
| --- | --- | --- | --- |
| R6-2a | `12488329d` `test(ref1): R6-2 红` | `1e2d3975c` | `br_options is 367 lines (cap 250)`；`load_unit is 448 lines (cap 250)`；两个 helper 前缀缺失；`0 passed, 1 failed`（rc=1） |
| R6-2b | `9dbe74aec` `test(ref1): R6-2 方法上限红` | `241fc210a` | `Module methods 50 > 12`；`1 passed, 1 failed`（rc=1） |
| R6-DOD | `cdbbe5d73` `test(ref1): R6-DOD 直读红` | `892584ad2` | `->sup-> lines 2261 occurrences 2261 files 21`；`total 2261 > 0`；`0 passed, 1 failed`（rc=1） |
| W6-fn1 | `e567744cd` `test(ref1): R6-2/emit_impls 红` | `87bbeb056` | `emit_impls is 532 lines (cap 250)`；`emit_impls_` 前缀缺失；`1 passed, 1 failed`（rc=1） |

- 每个实现提交的**直接父提交**就是它的红提交；红证 `baseline` 是红提交的父提交
  （`git merge-base --is-ancestor <baseline> HEAD` 为真）。
- `ec47fa268` 是表示迁移后的探针适配（io cap 4096、`module_br_*`、`ps_*`
  facade），不是行为实现；`check-all` 首轮 3 个假红由它转绿（§6）。
- R6-DOD 的实现提交用**两级自举**：容量先落 stage-1 seed，再用它作
  `CT_BOOTSTRAP_CT` 生成最终 seed；提交内两轮可复现。

## 2 R6-2：build 收口

### 2.1 `load_unit` / `br_options`（R6-2a）

| 函数 | 行数 | 拆出的阶段 |
| --- | ---: | --- |
| `load_unit` | 171 | `mod_lu_register` 106、`mod_lu_dep_exports` 134、`mod_lu_parse` 28、`mod_lu_shadow_warn` 36 |
| `module_br_options` | 122 | `br_opt_switch` 87、`br_opt_arg` 167、`br_opt_one` 12 |
| `build_main` | 32 | 只派发 7 个 `br_*` 阶段 |

返回协议：`br_opt_one` 1 = 位置输入、0 = 已消费、-1 = 停机（rc 已置），与原
`continue` / `return 1` 语义逐字对应。

### 2.2 `Module` 方法 50 → 12（R6-2b）

保留的 12 个 facade：`fail` / `fail_emit` / `read_file` / `load_unit` /
`find_builtin` / `is_builtin_unit` / `setup_builtin_live` / `build_main` /
`emit_program` / `write_header` / `write_map` / `write_model`。

- 38 个方法移为顶层 `module_*`（`struct Module *self` 显式第一参数）；
  其中 9 个是 Driver 需要的 `pub` 窄入口（`path_dir`、`c_boundary_for`、
  `leaks_for`、`cycle_check`、`io_header_mask_tail`、`io_first_line`、
  `io_call_count`、`io_first_name`、`scan_forward_type_aliases`），
  `Driver.h.ct` 的 9 处调用改为 `build::module_*`。
- `build/module.toml` 的 `deps` 一行未改；夹具断言无新增反向依赖。
- `Module` 字段 11、方法 12（`module_check --limits --fields 12 --methods 12`）。

## 3 R6-DOD：`->sup->` 2,261 → 0

- `ParseSupport.h.ct` 新增 62 个 `pub` 窄入口：51 个方法一个
  `ps_<method>(struct ParseSupport *self, ...)`（单行委托）+ 7 个字段 getter
  + 4 个 setter；存储仍私有。
- 21 个消费单元改写（解析器 20 个单元裸调用；`build/Module.h.ct` 6 处
  `frontend::parse::ps_*` + 新增 `import frontend::parse::ParseSupport`，
  仍属 grammar 模块，未新增模块依赖）。
- `CallSite` 的 distinct-call 容量 2048 → 4096：62 个新 callee 使自举超限；
  这是容量而非语义（数组 ~320 KiB → ~640 KiB BSS），`p88_metrics` 的
  `io_cap` 同步重钉。
- `unit-name-lint.sh` 修一个假阳性（返回 `struct X *` 的函数行曾被算作第二个
  主类型），新增 `--selftest` 三个负例并接入 R1-5 段。

```console
$ python3 tools/direct_read_check.py --check --expect 0
direct_read_check: ->sup->              lines     0  occurrences     0  files   0
direct_read_check: total 0 (terminal expectation 0)
$ sh test/ref1/run.sh R6-DOD
  ok    direct_read_check --expect 0
```

## 4 W6 函数 cap：`emit_impls`

| 函数 | 行数 | 职责 |
| --- | ---: | --- |
| `emit_impls` | 193 | aux 3（全默认 trait 采用）与 `use Drop` glue |
| `emit_impls_trait_rows` | 207 | aux 1：trait impl 行、默认方法、vtable 槽 |
| `emit_impls_inherent_rows` | 149 | aux 2：inherent/ADT impl 行 |

## 5 R6-4：全量 DoD 复跑（G1 判定）

### 5.1 判据与实测

| E5-7 判据 | 命令 | 实测 | 结论 |
| --- | --- | --- | --- |
| 14 模块 + 每模块 `module.toml` + 无反向 import | `python3 tools/module_check.py --check --recursive` | **19** 个 module 声明、1 个 cycle（8 条 `grammar↔lir↔semantics↔tir` 反向边）；旧 `frontend/backend/runtime/tool` 仍在 | **红** |
| 108 类型 | `python3 tools/module_check.py --types --expect 108` | **284** 行 | **红** |
| 类型 ≤12 字段 / ≤12 方法 | `--limits --fields 12 --methods 12` | **49** 项超限（`LModule` 48 字段、`Symbols` 60 字段等） | **红** |
| 函数 ≤250 | `python3 tools/fn_size.py --all --max 250` | **21** 个 >250（`pkg_index_refresh` 450、`parse_enum_def` 399、`parse_impl` 397 等） | **红** |
| 四类直读 = 0 | `python3 tools/direct_read_check.py --check --expect 0` | **0**（四类均零） | **绿** |
| 命名只写「G1 交付」 | 文档扫描 | 本报告写「G1 交付未达成」；未写「重构完成」「W5 收口」 | 合规 |

> 结论：**R6-4 判定「G1 交付」未达成**。E5-7 六项中直读已绿，模块/类型/
> 类型上限/函数四项仍红；门禁绿不等于 G1 绿，不得写「G1 交付」。

### 5.2 与本轮开工前的对比

| 项 | `15b14d33d` | 本轮 HEAD | 变化 |
| --- | ---: | ---: | --- |
| 四类直读 | 2,261 | **0** | −2,261 |
| 函数 >250 | 24 | **21** | −3（`load_unit`/`br_options`/`emit_impls`） |
| `Module` 方法 | 50 | **12** | −38 |
| 类型超限 | 50 | **49** | −1（`Module` 出列） |
| types.tsv 行 | 284 | 284 | 无 |
| 模块声明 / cycle | 19 / 1 | 19 / 1 | 无 |

## 6 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | **OK（10 hard gates green）** |
| check-ast | `bash selfhost/check-ast.sh` | **OK**（gate 8：1845 passed, 0 failed, 6 skipped） |
| seed 两轮 | `bash selfhost/check-seed.sh` | **OK**（105 .c + 107 .h，两轮逐字节，手改负例红） |
| goldens | `bash test/goldens/check-emit-goldens.sh <bin>` | **4/4**；check-goldens-ast **25/25** |
| pkg | `bash test/pkg/run.sh` | **165 passed, 0 failed**（rc=0） |
| security | `bash test/security/run.sh` | **10 PASS, 0 EXPECTED-FAIL**（rc=0） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | **OK（711 checks, no sanitizer report）**（rc=0） |
| REF-1 | `sh test/ref1/run.sh` | **107 passed, 0 failed**（rc=0） |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | **3/3**（342 诊断 / 58 types / 4 goldens） |
| DoD | 本表 | G1 交付未达成 |

> `check-all` 首轮在 `ec47fa268` 之前红在两个探针假阳性与一个容量边界
> （`cap io_names` 仍按 2048、`b4_layout` 仍找 `br_*` 方法、`sym_layout`
> 仍找 `sup->` facade）；`ec47fa268` 只改探针，复跑后 **OK（10 hard gates
> green）**。红日志与修复提交都在案，不是把红说成绿。

## 7 未完成 / 按片停

- **R6-2c（`build` 只做编排，依赖只到 program/semantics/emit/lir）**：
  `build/module.toml` 仍有 11 个 deps（ast/diag/grammar/lex/source/symbols/
  tir）。`Module` 仍直接驱动 `Parser`/`TBuilder`/`Verifier`/`Lexer`；把
  unit 装载下沉到 `program`、TIR 构建下沉到 `tir` 是整片结构改造，按片停。
- **`pkg_index_refresh` 450 行**：需要把一次 `index refresh` 的 20+ 局部量
  收成运行上下文（`BuildRun` 式的 `IndexRefresh`），会新增类型节点并牵动
  `types.tsv`/`module.toml`/pkg 165 测试；本轮未开工，不做半成品。
- **14 个一级模块目录**：物理迁移（`frontend/parse`→`grammar`、
  `backend/emit`→`emit` 等）要求重写 1,250 条 import 与 108 条 namespace，
  并同步 seed 路径；属 W3/P3 遗留的整片迁移，本轮未做。
- **module cycle 1→0**：`grammar↔lir↔semantics↔tir` 的 8 条反向边是 W3
  「semantics 不依赖 lir/tir」的遗留；要断环需把 parser/semantics/IR 的
  调用改为接口或回调，非本轮可独立回滚的小片。
- **types.tsv 284→108**：需按 14 模块的 108 节点重新归并 176 个类型；
  与上面的目录迁移同批，未做。
- **类型 ≤12/12**：49 项超限中最大的是 `Symbols`（60 字段）、`LModule`
  （48 字段）、`TModule`/`TBuilder` 等 host；需要多轮拆分，未宣称完成。
- **函数 ≤250**：21 个存量（`pkg_index_refresh`、`parse_*`、`tc_maybe_box`
  等）；本轮只结清 `load_unit`/`br_options`/`emit_impls`。

## 8 回滚

- R6-2a：`git revert 1e2d3975c`（`Module.h.ct` 的阶段函数、`bootstrap`、
  `p88_metrics` 的 pin）。
- R6-2b：`git revert 241fc210a`（`Module.h.ct` 的 38 个 `module_*`、`Driver`
  的 9 处调用、`check_r6_2_fn.py` 的目标名、`bootstrap`、p88 pin）。
- R6-DOD：`git revert 892584ad2`（`ps_*` 入口、21 个消费单元的改写、
  `CallSite` 容量、`unit-name-lint.sh` 与 selftest、`check-ast.sh`/p88 的
  容量断言、`bootstrap`）。回滚后直读回到 2,261，R6-DOD 仍红。
- `emit_impls`：`git revert 87bbeb056`。
- 探针适配：`git revert ec47fa268`（只回退探针；此时 check-all 会因旧探针
  红，属预期）。
- 各片均一提交一交付物，回滚单个提交不影响其他片。

## 9 版本与边界

- 版本 **1.3.1** 不动；未 push、未 tag、未改 `CTC_VERSION`。
- 未手改 `bootstrap/`：全部由 `gen-seed.sh` 重生成；R6-DOD 用两级自举
  （stage-1 只提容量，stage-2 用 `CT_BOOTSTRAP_CT` 生成最终 seed）。
- REF-1 归 `v1-PH-3`；不涉及已撤销的 phase 号。

## 10 2026-12-07 后记：R6-2c 收口

> 本节是**追加记录**，不修改上文 2026-12-06 的时点结论；§0 表里「R6-2c 未达成」
> 是本报告开工时的状态，已由本节取代。

- 工作树 `wt-ref1done`（分支 `issue/ref1done`，复核 HEAD `e00b8ba3f`）；
  版本 **1.3.2 不动**，未 push、未 tag、未改 `CTC_VERSION`。
- **S1–S6 全部交付**：`build/module.toml` deps 11→4
  （`program/semantics/emit/lir`）；`build/Module.h.ct` 不再 import 或限定引用
  ast/source/diag/symbols/lex/grammar/tir；`ParseBoundary` 迁入 `semantics`。
- **红/绿证据**：S1–S6 红/绿父子 6/6；按实际父提交 `git archive` 复跑红树
  6/6 rc=1，实现树 6/6 rc=0。记录里的旧链 `baseline` 映射见
  [R6-2c REV §5](../reviews/2026-12-07-ref1-completion-rev.md)。
- **门禁**：seed 120 `.c` + 122 `.h` 两轮逐字节、check-all 10 道、REF-1 150/0、
  IR 87/0、J-7 3/3、`module_check` 123 单元/14 模块/56 边/0 环、layering 0/0、
  revdep 0/0/0/0、docs 绿。
- **判定**：**R6-2c 完成**；REF-1 只写 **「G1 交付 + R6-2c 完成」**。
  **不写「重构完成」、不签「P5 交付」、不声称收口**：方案 §2.4 的 `--exports`
  （rc=1）、§2.2 的 `--two-instance`（未实现）、D-045 的叶子方法计数、
  D-040 D1 的单元/代码行/单单元参考数（123 / 92,375 / 35 个 >800）仍未纳入或未达参考。
  见 [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)。

## 11 2026-12-07 后记：R6-2d full DoD 尾项

> 追加记录，不修改上文时点结论；§10 的 `--exports`（rc=1）与 `--two-instance`
> （未实现）已由本节取代。

- 工作树 `wt-ref1full`（分支 `issue/ref1full`，基线 `62f83bd9a`）；版本 **1.3.2 不动**。
- **S1–S3 三片先红后绿**：`678db8874`→`fe341e6de`（opaque 方法计数 + ArenaOps 8→5）、
  `2e4351dae`→`e5e521864`（`--exports` facade 口径 + 14 份 module.toml 收窄 +
  Module 12→10）、`044919b00`→`d9fec7a2b`（`--two-instance` + 25 份夹具）。
- **三命令**：`--opaque` 6/6·5/5·9/10、`--exports` rc=0、`--two-instance` 25/25，均 rc=0。
- **判定**：R6-2d 完成；**仍不写「重构完成」**——D-045 的生成头外部函数
  （43/16/202）与 singleton host 的真双实例构造仍是设计债；D1 参考数按 D1.3 只记录。
  见 [R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md)。
