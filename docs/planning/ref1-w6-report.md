# REF-1 W6（P5）状态报告：R6-1 / R6-4a 交付，G1 交付未达成

> **本报告不写「重构完成」，也不写「W5 收口」。** W6 的收口判据是
> [工作流 §3 E5-7](ref1-workstream.md)：14 模块 / 108 类型 / 类型 ≤12/12 /
> 函数 ≤250 / 直读 = 0 / 全量 DoD 绿。实测未全部成立，因此 R6-4 的结论是
> **「G1 交付」未达成**，只交付 R6-1、R6-4a、R6-3 证据与 R6-5 评估。

| 项 | 值 |
| --- | --- |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-ref1w6`，分支 `issue/ref1w6` |
| 基线 | `2e7a5ace7`（W5 P4 交付） |
| 版本 | **1.3.1 不动**；不 push、不 tag、不改 `CTC_VERSION`、不手改 `bootstrap/` |
| 时点 | 2026-12-05 |
| 席位 | DEV（实现与红证）；VERIFY/EDITOR/REQ 记录式待签 |
| 依据 | [REF-1 卡](ref1-workstream.md) · [路线 §3 W6](selfhost-refactor-roadmap.md) · [D-047](../decisions/D-047.md) |

## 0 一片一状态

| 片 | 交付 | 状态 | 证据 |
| --- | --- | --- | --- |
| R6-1 | `Driver::run` 866 → 54 行；`Command` + 7 个子命令；每子命令 ≤239 | **交付** | §2；`test/ref1/run.sh R6-1` |
| R6-4a | return-place 单一决策表 `own_ret_place_decide` + AST/LIR 两个适配器 | **交付** | §3；A1–A6；`check_r6_4a.py`、`r6_4a_mutation.sh` |
| R6-3 | `pkg` co-change 证据，结论不新增子模块 | **证据交付** | [pkg 证据](ref1-w6-pkg-cochange.md) |
| R6-5 | 文件大小评估（不作门禁） | **评估交付** | [文件大小评估](ref1-w6-file-size.md) |
| R6-2 | `build` 只做编排、`Module` 收口 | **未开工（按片停）** | 见 §5：`Module` 50 方法、`load_unit` 448、`br_options` 367，属整片重构，非本轮可独立回滚的小片 |
| R6-4 | 全量 DoD 复跑与 G1 判定 | **判定完成：G1 交付未达成** | §4 |

## 1 T-7 映射（先红后绿）

| 任务 | 红提交 | 实现提交 | 红证（原始输出） |
| --- | --- | --- | --- |
| R6-1 | `39f142d53` `test(ref1): R6-1 红` | `7781616cd` `refactor(cli): R6-1 ...` | `check_r6_1: FAIL: Driver::run is 866 lines (cap 250)`；`no struct Command`；`0 cmd_*`；`test/ref1: 0 passed, 1 failed`（rc=1） |
| R6-4a | `b49f26581` `test(ref1): R6-4a 红` | `<R6-4A-GREEN>` | `check_r6_4a: FAIL: semantics has no pub enum OwnPlaceKind`；`no own_ret_place_decide`；`sb_ret_place_unsafe does not route through ...`；rc=1 |

- 夹具修正（仍在实现提交之前）：`2f71ded60` 允许 4 空格方法缩进取函数体；
  `c24a4248a` / `f5381bf05` 修正 A4 的 `own_decide(` 声明/定义/消费计数。
- A5 变异探针独立提交：`d6d6168a6`。
- 红证 `baseline` 均为 `2e7a5ace7`，且是红提交的父提交（`git merge-base
  --is-ancestor 2e7a5ace7 HEAD` 为真）。

## 2 R6-1：`Driver::run` 拆分

**设计**：`tool/driver/Driver.h.ct` 增加 `struct Command`（`in` / `out` /
`prog` / `io_from`，行类型）与 7 个静态子命令：

| 函数 | 行数 | 职责 |
| --- | ---: | --- |
| `run` | 54 | 模式预检、build/check/compile 派发、调用链 |
| `cmd_precheck` | 39 | `--types` / `--check-level` / `--lib` 前置校验 |
| `cmd_build` | 83 | `ct build`：lock roots + `-I` + `build_main` |
| `cmd_check` | 40 | `ct check`：有 import 走 build 图，否则回落到 compile |
| `cmd_parse_head` | 192 | 编译参数循环（模式/诊断/发射/LIR/分配器/类型） |
| `cmd_parse_tail_arg` | 141 | 逐参数：输出、CC、行号、map/model、输入 |
| `cmd_resolve_input` | 38 | 输入/输出路径、`.m.ct` 与 `--show-c-boundary` |
| `cmd_compile_unit` | 235 | 解析输入 + 内建层 + 语义收尾（`ct check` 出口） |
| `cmd_emit` | 136 | LIR/TIR、C 落盘、banner、trim、header/map/model |

**行为不变证据**：

```console
$ sh test/ref1/run.sh R6-1
  ok    W6 driver split fixture
test/ref1: 1 passed, 0 failed

$ 79 files (test/cases/*.ct + examples/*/*.ct), old vs new compiler
smoke compared=79 fail=0     # emitted C byte-identical
```

## 3 R6-4a：单一 return-place 决策 + 两个适配器（D-047 目标 A）

**结构**：

- `semantics/OwnershipPlanner.h.ct`：`pub enum OwnPlaceKind`（8 个类别）+
  `own_ret_place_decide(kind, a, b)` 是唯一决策表（CAST→a；TERN→a‖b；
  COMMA→a；NAME_MOVE/UNTRACKED→0；NAME_UNSAFE/PLACE→1；OTHER→0）。
- AST 适配器 `sb_ret_place_unsafe`：只把 `N_*` 局部/符号行/位置 kind 分类成
  `OwnPlaceKind`，所有 return 都走决策表。
- LIR 适配器 `lw_ret_unsafe_place`：只把 `TK_*` / `ct_tvar` 分类成
  `OwnPlaceKind`，所有 return 都走决策表。
- `own_decide` 仍是 1 个定义 + 1 个消费点（`EmitWriters.h.ct:5597`），未新增。

**A1–A6**：

| # | 判据 | 证据 |
| --- | --- | --- |
| A1 | 决策分支只在一处；两适配器只分类 | `check_r6_4a.py`：共享表存在、两适配器无字面 `return 0/1`、全部 return 走共享表 |
| A2 | 两适配器产出同一决策 | A5 变异：同一 arm 改动使两侧同时变；`test/ir/run.sh` 87 语料字节一致 |
| A3 | 行为不变量 | `test/ref1/j7_baseline.sh`：342 诊断逐字、`--types` 58/0、goldens 4/4；`CT_IR_SELFHOST=0 bash test/ir/run.sh`：87/0 字节差、**1,477/1,511** body |
| A4 | 无第二消费点 | `grep own_decide(` = 1 定义 + 1 调用 |
| A5 | 变异两侧同红 | `r6_4a_mutation.sh`：clean `--ir=off/on` 都拒绝；把 `OWN_PK_PLACE` 1→0 重建后两侧都接受（4/4 ok） |
| A6 | 门禁 | 见 §4.2：`check-all`、`check-ast`、`check-seed` 结果 |

> A3 的 1,477/1,511 是 D-047 §3.4 的 LIR body 数，不是新目标。

## 4 R6-4：全量 DoD 复跑（G1 判定）

### 4.1 判据与实测

| E5-7 判据 | 命令 | 实测 | 结论 |
| --- | --- | --- | --- |
| 14 模块 + 每模块 `module.toml` + 无反向 import | `python3 tools/module_check.py --check --recursive` | **19** 个 module 声明、108 unit、1 个 cycle；旧 `frontend/backend/runtime/tool` 仍在 | **红** |
| 108 类型 | `python3 tools/module_check.py --types --expect 108` | **284** 行（基线 282，本轮 +Command +OwnPlaceKind） | **红** |
| 类型 ≤12 字段 / ≤12 方法 | `--limits --fields 12 --methods 12` | **50** 项超限（如 `LModule` 48 字段、`Module` 50 方法、`Expr` 22/18） | **红** |
| 函数 ≤250 | `python3 tools/fn_size.py --all --max 250` | **24** 个 >250（`emit_impls` 532、`load_unit` 448、`pkg_index_refresh` 450、`Driver::run` 已从 866 降到 54） | **红** |
| 四类直读 = 0 | `python3 tools/direct_read_check.py --check --expect 0` | **2,261**（全部 `->sup->`，21 文件；其余三类 0） | **红** |
| 命名只写「G1 交付」 | 文档扫描 | 本报告写「G1 交付未达成」；未写「重构完成」「W5 收口」 | 合规 |

> 结论：**R6-4 判定「G1 交付」未达成**。这不是「G1 完成/验收通过」，也不是
> 「重构完成」；E5-7 的六项里五项红，不得写「G1 交付」。

### 4.2 门禁复跑

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| check-all 10 道 | `bash selfhost/check-all.sh` | `<CHECK-ALL>` |
| check-ast | `bash selfhost/check-ast.sh` | `<CHECK-AST>` |
| seed 两轮 | `bash selfhost/check-seed.sh` | `<CHECK-SEED>` |
| goldens | `bash test/goldens/check-emit-goldens.sh <bin>` | `<GOLDENS>` |
| pkg | `bash test/pkg/run.sh` | `<PKG>` |
| security | `bash test/security/run.sh` | `<SECURITY>` |
| sanitizer | `bash selfhost/check-sanitizers.sh` | `<SANITIZER>` |
| REF-1 | `sh test/ref1/run.sh` | `<REF1>` |
| J-7 | `sh test/ref1/j7_baseline.sh <bin>` | 3/3（342 诊断 / 58 types / 4 goldens） |
| DoD | 本表 | G1 交付未达成 |

## 5 未开工/按片停

- **R6-2**（`build` 只做编排、`Module` 收口）：`build/Module.h.ct` 6,471 行、
  `Module` 50 方法、`load_unit` 448、`br_options` 367。它是整片结构改造，
  不能在一轮内独立验收/回滚；按“做不完按片停”停在这里，未做任何半成品。
- **R6-4** 的剩余红项（19→14 模块、284→108 类型、50 项类型超限、
  24 个函数、2,261 行直读）需要多轮任务，本轮不宣称完成。
- 未改 `bootstrap/`；未 bump 版本；未 push/tag。

## 6 回滚

- R6-1：`git revert 7781616cd`（`Driver.h.ct`、`driver/module.toml`、
  `types.tsv` 的 `Command` 行、`run.sh` 计数）。
- R6-4a：按 D-047 §7.2 成组回滚 `git revert -n <green> <red>`；回滚后 R5-4
  的债重新打开，R6-4 仍不得写「G1 交付」。
- A5 探针与两个夹具修正可单独 revert，不影响实现。
