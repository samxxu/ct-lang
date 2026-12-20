# R6-2c 独立立项方案：build 依赖收口到 program/semantics/emit/lir

> **状态：S1–S6 已交付（DEV，2026-12-07，版本 `1.3.2`）；`build/module.toml`
> deps == 4，check-all 10 道、seed 两轮、IR 87、J-7、sanitizer 与单批回滚
> 演练均通过。R6-2c 完成（REF-1 归 `v1-PH-3`；未 push、未 tag、版本未动）。**
> R6-2c 是 REF-1 W6 的剩余项之一；本文件给出可独立开工/验收/回滚的方案。
> S1 已把 parse 会话移入 `grammar/ParseUnit.h.ct`，`build/Module.h.ct` 不再
> 命名 `lex::`/`grammar::`；S2 把语义会话边移入 `semantics/CheckEntry.type.ct`
> 并经 `build/CheckBoundary.type.ct` 适配；S3 把 shell/map/model 规划与发射边
> 移入 `emit/EmitEntry.h.ct`（经 `build/EmitBoundary.type.ct`），`Module`
> 不再 import/命名 `emit::`；S4 把 lower 会话移入 `lir/LowerEntry.type.ct`
> （经 `build/LowerBoundary.type.ct`），`Module` 不再命名 `lir::`。
> S5 已把 Module 的 arena/symbol 协作者收进 `program`、把
> cycle/layout/`--lib` ABI/诊断体收进 `semantics`，`Module.h.ct` 不再
> 出现 ast/source/diag/symbols/tir 引用。
> 版本保持 **1.3.2**，REF-1 归 `v1-PH-3`，不涉及 1.4.0/1.5.0。

## 1 现状（基线 `18eef2940`）

| 项 | 实测 |
| --- | --- |
| `selfhost/ct-ast/build/module.toml` 的 `deps` | **11**：`ast diag emit grammar lex lir program semantics source symbols tir` |
| 目标 | **4**：`program semantics emit lir`（R6-2c 验收口径；S6 达成） |
| `build/Module.h.ct` | 6,581 行 |
| `Module` 对其它模块的限定引用 | `symbols` 300、`ast` 199、`source` 173、`lex` 106、`lir` 80、`grammar` 51、`diag` 49、`emit` 41、`semantics` 24、`tir` 5 |

`Module` 直接持有 `Lexer`/`Parser`/`Symbols`/`Arena`/`TypeCheck`/`Memory` 指针，
并驱动 unit 装载、解析、shell 计划与发射；这些不是死 import，删 `deps` 一行会
立刻让 `module_check --check --recursive` 红。

## 2 为什么不能“改 deps 一行”

- `module_check --check --recursive` 第 4 条要求每个 `import` 的模块都在 `deps` 里；
  把 `grammar` 从 deps 删掉，`Module.h.ct` 的 51 处 `grammar::` 引用先红。
- `Module` 的职责是编排，但今天它同时是**解析器宿主/符号表宿主/发射器宿主**；
  依赖倒置需要先把“宿主 + 阶段入口”抽出去，不能只改清单。
- W6e 已核过：`tir::TBuilder`/`tir::Verifier`/`lir::Lower`/`grammar::ParseSupport`
  是死 import，删它们不改变 deps（其余 10 个模块仍有活引用）。

## 3 建议的独立立项（REF-2，或 REF-1 W7）

**目标**：`build/module.toml` 的 `deps == ["program", "semantics", "emit", "lir"]`，
且 `Module.h.ct` 不再 `import` ast/diag/grammar/lex/source/symbols/tir。

**任务切片（每片一提交、可单独回滚、可独立验收）**

| 片 | 交付 | 验收 |
| --- | --- | --- |
| S1 | `grammar/ParseEntry.h.ct`：一个 `parse_unit(path, opts, out_program)` 入口，内部持有 Lexer/Parser/ParseSupport；`Module` 只拿 `program` 记录与诊断 | `Module.h.ct` 无 `lex::`/`grammar::`/`symbols::` 引用；check-ast 1845 |
| S2 | `semantics/CheckEntry.type.ct`：把一个 `program` 记录跑完 TypeCheck/Memory，返回检查点与诊断；`Module` 不持 `TypeCheck`/`Memory` | 无 `semantics::` 直接 import；check-semantics / J-7 |
| S3 | `emit/EmitEntry.h.ct`：输入 program/检查点，输出 C 树；`Module` 不持 Emitter | 无 `emit::` 直接 import；goldens 25/25+4/4 |
| S4 | `lir/LowerEntry.type.ct` 归位；`Module` 只调 lower 入口 | 无 `lir::` 直接 import；LIR 87/0 |
| S5 | `program` 类型吸收 `Module` 剩余编排字段（UnitTable/ImportTable/RunOptions）；删 `Module.h.ct` 中 ast/source/diag 引用 | `module_check --check --recursive` deps 4；无环；`--types` 棘轮 |
| S6 | 重新生成 seed + 全量门禁 + 滚动演练 | check-all 10 道、check-seed 两轮、`git revert` 单批回滚 |

**验收命令（终局）**

```console
$ python3 tools/module_check.py --check --recursive
$ python3 tools/module_check.py --tree
$ python3 tools/module_check.py --limits --fields 12 --methods 12
$ bash selfhost/check-all.sh
$ bash selfhost/check-seed.sh
```

**风险与边界**

- 这是 6.5k 行编排层的**依赖倒置**，不是 import 改名；S1–S5 任一未过不得进下一片。
- 入口必须返回纯数据（program/检查点/诊断），不能把 `Lexer`/`Parser` 指针漏回 build，
  否则 deps 会以“类型透传”的形式回来。
- 不改用户语法、C ABI、诊断码；不做完整 IR/优化器；不借机改类型上限。
- 回滚：每片一个提交，`git revert` 该片后 build 仍可构建、其余片不受影响。

## 4 本轮处置

W6f **不动 `build/module.toml` 与 `Module.h.ct`**：没有半成品、没有伪造 deps。
本方案交 REQ/ARCH 决定是否立项（REF-2 或 REF-1 W7），并补 D-040 的 phase 归属。

## 5 S1 交付记录（2026-12-06）

| 项 | 值 |
| --- | --- |
| 基线 | `f6c3c331f`（v1.3.2） |
| 红证提交 | `f99062763` `test(ref1): R6-2c S1 parse entry 红`（只加夹具；父提交 = 基线） |
| 实现提交 | `34080d786` `feat(grammar): R6-2c S1 parse 会话移入 ParseUnit` |
| 入口 | `grammar/ParseUnit.h.ct`：`parse_unit(path, opts, out_program)`；内部持有 Lexer/Parser/ParseSupport/Symbols/Arena |
| 适配层 | `build/ParseBoundary.h.ct`：Module 只拿 `program` 记录、诊断、I/O 注册表与 map/call 纯数据 |
| 结构夹具 | `test/ref1/check_parse_entry.py`（`sh test/ref1/run.sh R6-2c`） |
| 版本 | 1.3.2 不动；未 push、未 tag、未手改 bootstrap |

**S1 边界与偏差**

- 文件名用 `ParseUnit` 而非方案写的 `ParseEntry`：`semantics/ParseEntry.h.ct`
  已占用同一 basename，扁平发射目录的两个 `ParseEntry.c` 会互相覆盖
  （实测 cc 行重复）。入口语义不变，仍为纯数据 `parse_unit`。
- 可达性仍归 build 的 `UnitGraph`：入口接受 `reaches` 回调，
  `Module` 通过 `mod_visible_alias_reaches()` 调用 `unitgraph_reaches()`，
  b3 的 S10 委托判据保持绿。
- `Module` 仍持 `Symbols`/`Arena`/`TypeCheck`/`Memory`/`Cache`：shell/map/model
  规划、cycle 检查与 `br_*` 阶段在 S3/S5 才会整体外移；S1 没有用删 deps
  或假入口掩盖这段余量（结构夹具把 `symbols::` 钉在 ≤250，实测 226）。

**S1 验收（`34080d786` 树）**

```console
$ sh test/ref1/run.sh R6-2c
  ok    parse entry / Module edge fixture
test/ref1: 1 passed, 0 failed

$ grep -c 'lex::\|grammar::' selfhost/ct-ast/build/Module.h.ct
0
$ grep -c 'symbols::' selfhost/ct-ast/build/Module.h.ct
226
```

全量门禁：check-all 10 道、check-ast 1845、seed 两轮（110 `.c` + 112 `.h`）、
goldens 25/25 · 4/4、pkg 165、security 10、sanitizer 711、REF-1 143/0、
J-7 3/3、docs 全绿（2026-12-06 复跑）。

**未完成（按片停）**

- S2 `semantics/CheckEntry.type.ct`（`Module` 不持 `TypeCheck`/`Memory`）——
  **已于 §6 交付**；本清单保留 S1 时点的按片停状态；
- S3 `emit/EmitEntry.h.ct`（`Module` 不持 `Emitter`，剩余 `symbols::` 随
  shell/map/model 规划外移）；
- S4 `lir/LowerEntry.type.ct`；S5 `program` 吸收 UnitTable/ImportTable/RunOptions
  并删 ast/source/diag 引用；S6 deps 4 + 全量门禁/回滚演练。

## 6 S2 交付记录（2026-12-06）

| 项 | 值 |
| --- | --- |
| 基线 | `aa85098b5`（S1 交付，v1.3.2） |
| 红证提交 | `c9cf3fbd6` `test(ref1): R6-2c S2 check entry 红`（只加夹具；父提交 = 基线） |
| 实现提交 | `b10d3df0b` `feat(build): R6-2c S2 语义检查入口外移` |
| 入口 | `semantics/CheckEntry.type.ct`：持有 TypeCheck/Memory 会话（bind 一次），纯数据入口 `ct_check_entry_reset(opts, out)` / `set_path` / `in_builtin_layer` / `set_in_builtin_layer` / `iface_type_text` / `type_has_array_init` / `type_key_text`；reset 内跑 own/leak 台账 + Diag 复位并返回 `ct_CheckPoint`（units/级别/path/诊断计数） |
| 适配层 | `build/CheckBoundary.type.ct`：Module 唯一可见的语义边；checkpoint 留在边界内，只回 reset 的干净态 |
| 结构夹具 | `test/ref1/check_check_entry.py`（`sh test/ref1/run.sh R6-2c` 同时跑 S1+S2） |
| 版本 | 1.3.2 不动；未 push、未 tag、未手改 bootstrap（seed 用 `gen-seed.sh` 重新生成） |

**S2 边界与偏差**

- 本片移的是 **build 的语义会话边**，不是解析期检查本体：`ct check`/build 的
  逐单元写入摘要仍由 `grammar/ParseUnit.h.ct` 的 `mem2_finish_unit` 驱动
  （Module 经 `parse_boundary_mem2_finish` 调它，S3/S5 再收）。`CheckEntry`
  内确实 import 并调用 TypeCheck/Memory/TypeInfer/TypeInitRewrite/Diag，
  公开面只有 `Program`/opts/checkpoint/字符串/int，无会话指针外漏。
- `build/ModuleBoundary.type.ct` 另有两条从未使用的 `semantics::Memory` /
  `semantics::TypeCheck` import，同属 build→semantics 边，本片一并删除。
- `check_split.py` 的字段 pin 从 55 降到 53：Module 还余的 `ty`/`mem` 两个
  指针随本片移除（S1 已移走 lex/p）。
- 未删 `build` 的 `semantics` deps：`CheckBoundary` 仍活引用它；deps 4 是
  S5/S6 的终局判据，本片不造假。

**S2 交付数字（`b10d3df0b` 树）**

```console
$ python3 test/ref1/check_check_entry.py
check_check_entry: the check entry owns the semantics session; Module has no semantics/TypeCheck/Memory edge
$ sh test/ref1/run.sh R6-2c
  ok    parse entry / Module edge fixture
  ok    check entry / Module semantics edge fixture
test/ref1: 2 passed, 0 failed
$ grep -c 'semantics::' selfhost/ct-ast/build/Module.h.ct
0
$ python3 test/ref1/check_split.py
check_split: ok (Module/Program/UnitTable/ImportTable/RunOptions <= 40 fields each; 53 leaf fields preserved)
```

- `Module.h.ct` 6,396 → 6,398 行（删 3 个 import、2 个字段；复位改走入口，
  注释/形状净 +2）；`semantics::` 19 → 0，`TypeCheck` 3 → 0，`Memory` 3 → 0。
- 新增 `semantics/CheckEntry.type.ct` 140 行、`build/CheckBoundary.type.ct` 91 行；
  发射 C 145316 → 146533（+1,217：两个新单元 .c 783 行 + 全局 fwd 列表），
  seed 重新生成 112 `.c` + 114 `.h`（S1 的 110 + 112）。
- `types.tsv` 311 → 315 行（CheckEntry / ct_CheckOpts / ct_CheckPoint /
  CheckBoundary）；`module_check --check --recursive` 115 单元、0 环。

**S2 验收（`b10d3df0b` 树）**

```console
$ python3 tools/module_check.py --check --recursive
module_check: 115 unit(s), 14 module declaration(s), 62 observed dep edge(s), 0 cycle(s)
$ python3 tools/module_check.py --types
module_check: types.tsv: 315 row(s), all declared, no empty shell
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
$ bash selfhost/check-ast.sh
== summary: 1845 passed, 0 failed, 6 skipped ==
$ bash selfhost/check-seed.sh
check-seed: OK (112 .c + 114 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

全量门禁：check-all 10 道、check-ast 1845、seed 两轮、goldens 25/25 · 4/4、
pkg 166、security 10、sanitizer 711、J-7 3/3、check-semantics 24、docs
（5,642 链接 / v1.3.2 / 10 门禁）全绿（2026-12-06 复跑）。

**未完成（按片停）**

- S3 `emit/EmitEntry.h.ct`（`Module` 不持 `Emitter`，剩余 `symbols::` 随
  shell/map/model 规划外移）；
- S4 `lir/LowerEntry.type.ct`；S5 `program` 吸收 UnitTable/ImportTable/RunOptions
  并删 ast/source/diag 引用；S6 deps 4 + 全量门禁/回滚演练。

## 7 S3 交付记录（2026-12-06）

| 项 | 值 |
| --- | --- |
| 基线 | `489b336b8`（S2 交付，v1.3.2） |
| 红证提交 | `b8316cb42` `test(ref1): R6-2c S3 emit entry 红`（只加夹具；父提交 = 基线） |
| 实现提交 | `679bc23e7` `feat(build): R6-2c S3 发射规划移入 EmitEntry` |
| 入口 | `emit/EmitEntry.h.ct`（2,333 行）：计划上下文 `ct_EmitCtx`（program/sym/arena/层 unit/live/emit_layout/abi）+ 约 1,814 行 shell/map/model 规划体 + `ct_emit_entry_*` 发射面 |
| 适配层 | `build/EmitBoundary.type.ct`（209 行）：Module 唯一可见的 emit 边，绑定一次后只传纯数据 |
| 结构夹具 | `test/ref1/check_emit_entry.py`：默认 `emit:: <= 0`、`lir:: <= 20`（S4 再降 0）、`symbols:: <= 84` |
| 版本 | 1.3.2 不动；未 push、未 tag；seed 用 `gen-seed.sh` 重新生成 |

**S3 边界与偏差**

- 搬的是 **build 的 shell/map/model 规划**（`ct_shell_plan_add_*`、
  `ct_map_plan_*`、`ct_model_plan_*`、`ct_spell_plan_*`、层头/布局/ABI 判定），
  不是发射器本体：`ct_emit_*` 与 writer 仍留在 `emit/` 原单元，入口只把它们
  接起来。公开面只有 `Program` / `int` / `const char *`，没有 emit 会话指针。
- 入口经 `grammar::ParseUnit` 读 map/call/io/elem 表、经
  `semantics::ct_check_entry_*` 做类型查询，因此没有新增 `emit -> build` 边；
  `module_check --check --recursive` 仍是 117 单元、0 环。
- Module 仍需要的 7 个规划谓词（`unit_needs_layer`、`unit_dead_builtin`、
  `inst_layout_owner` 等）改为入口调用，避免把符号表/层状态留在 build。
- `symbols::` 233→81 次出现（226→77 行）：搬走的约 150 处随 shell/map/model
  规划进入 emit；剩余 77 行是 build 的 Box 直接环、forward tag、layout owner
  与 `--lib` ABI 扫描，属 S5 的 cache/cycle 面，未用删 deps 或空壳入口掩盖。
- `EmitEntry` 仍直接读 LModule plan：它是 emit 侧的 plan 消费者，不是 build 边；
  S4 只收 build 的 lower 会话，不把 emit 的 plan 读取算进 S4。
- `build/module.toml` 的 deps 仍是 11（未删行造假）；deps 4 是 S6 的终局判据。

**S3 验收（`679bc23e7` 树）**

```console
$ python3 test/ref1/check_emit_entry.py
check_emit_entry: the emit entry owns shell/map/model; Module has no emit edge and its lir/symbols tails are pinned

$ sh test/ref1/run.sh R6-2c
  ok    parse entry / Module edge fixture
  ok    check entry / Module semantics edge fixture
  ok    emit entry / Module edge fixture
test/ref1: 3 passed, 0 failed

$ grep -c 'symbols::' selfhost/ct-ast/build/Module.h.ct
77
$ grep -c 'lir::' selfhost/ct-ast/build/Module.h.ct
19
```

全量门禁：check-all 10 道、check-ast 1845、seed 两轮（114 `.c` + 116 `.h`）、
goldens 25/25 · 4/4、pkg 166、security 10、sanitizer 711、REF-1 145/0、
J-7 3/3、IR 87、check-semantics 24、docs 全绿（2026-12-06 复跑）。

## 8 S4 交付记录（2026-12-06）

| 项 | 值 |
| --- | --- |
| 基线 | `679bc23e7`（S3 交付，v1.3.2） |
| 红证提交 | `da2f6f60b` `test(ref1): R6-2c S4 lower entry 红`（只改夹具；父提交 = 基线；`lir::` 上限 20→0） |
| 实现提交 | `562449f17` `feat(build): R6-2c S4 lower 会话移入 LowerEntry` |
| 入口 | `lir/LowerEntry.type.ct`（102 行）：lower 开关、单单元 build+verify、report，以及 LModule plan 元数据（reset/live/builtin_headers/abi） |
| 适配层 | `build/LowerBoundary.type.ct`（90 行）：Module 唯一可见的 lower 边 |
| 结构夹具 | `test/ref1/check_emit_entry.py`：`lir:: <= 0`，并断言 LowerEntry/LowerBoundary 的存在与纯数据面 |
| 版本 | 1.3.2 不动；未 push、未 tag；seed 用 `gen-seed.sh` 重新生成 |

**S4 边界与偏差**

- Module 的 19 行 `lir::` 直连（`ct_lir_on`/`emit_on`/`build_unit`/
  `set_switch`/`report_printed`/`default_build`/`disable_bodies`、
  `lmod_plan_shell_reset`/`spell_reset`/`set_live`/`set_builtin_headers`/
  `set_abi`）全部改为 `lower_boundary_*`；`import lir::Lower` 删除。
- `LowerEntry` 公开面只有 `int` / `void *`（Unit 行）/ `const char **`（层头
  字符串），没有 lir 会话类型；`Module` 不再命名 `Lower` 或 `LModule`。
- 发射侧仍由 S3 的 `EmitEntry` 读 LModule plan；S4 不把这条 emit→lir 边
  算成 build 边，也不改 LIR 的打印/降级行为。
- `symbols::` 保持 77 行（S3 的 build 面），未借 S4 再动；S5 收。
- `build/module.toml` deps 仍 11；没有删 deps 造假。

**S4 验收（`562449f17` 树）**

```console
$ python3 test/ref1/check_emit_entry.py
check_emit_entry: the emit entry owns shell/map/model and the lower entry owns the lir session; Module has neither edge; its symbols:: tail is pinned

$ sh test/ref1/run.sh R6-2c
  ok    parse entry / Module edge fixture
  ok    check entry / Module semantics edge fixture
  ok    emit entry / Module edge fixture
test/ref1: 3 passed, 0 failed

$ python3 tools/module_check.py --check --recursive
module_check: 119 unit(s), 14 module declaration(s), 62 observed dep edge(s), 0 cycle(s)
$ python3 tools/module_check.py --types
module_check: types.tsv: 320 row(s), all declared, no empty shell
```

全量门禁：check-all 10 道、check-ast 1845、seed 两轮（116 `.c` + 118 `.h`）、
goldens 25/25 · 4/4、pkg 166、security 10、sanitizer 711、REF-1 145/0、
J-7 3/3、IR 87、check-semantics 24、docs 全绿（2026-12-06 复跑）。

**未完成（按片停）**：无。S6 已于 §10 交付，R6-2c 完成。

## 10 S6 交付记录（2026-12-07）

| 项 | 值 |
| --- | --- |
| 基线 | `0d3074136`（S5 交付记录，v1.3.2） |
| 红证提交 | `80b342750` `test(ref1): R6-2c S6 build deps 4 红`（只改夹具；父提交 = 基线） |
| 实现提交 | `92d3445b2` `feat(build): R6-2c S6 build deps 收口 4，ParseBoundary 迁 semantics，seed 重生成` |
| 终局 deps | `build/module.toml` = `["program", "semantics", "emit", "lir"]` |
| 迁移 | `build/ParseBoundary.h.ct` → `semantics/ParseBoundary.h.ct`；Cache/CcCommand/RuntimeAmalgam/ModuleBoundary 的 source 调用改走 `program/BuildApi` |
| seed | `gen-seed.sh` 重生成：120 `.c` + 122 `.h`，197,522 行 |
| 结构夹具 | `test/ref1/check_build_deps.py`（deps/import/迁移）；`check_parse_entry` 改指 semantics |
| 版本 | 1.3.2 不动；未 push、未 tag；bootstrap 只由 `gen-seed.sh` 重生成 |

**S6 边界与偏差**

- 只搬依赖边，不改行为：`ParseBoundary` 的 42 个入口保持同名（namespace
  改 semantics），Module 的调用点逐一限定；Cache/CcCommand/
  RuntimeAmalgam/ModuleBoundary 的 `source::` 调用经 BuildApi 同语义适配
  （scratch pool / text builder 的所有权不变）。
- `build/module.toml` 的 deps 4 是**移完代码后**才删行：`check_build_deps`
  逐个单元检查 import，另断言 build 目录不再有 ParseBoundary，防止“删
  deps 行”造假。
- `cap_path` 白盒夹具补链 `BuildApi.c`/`Intern.c`/`Pos.c`：Cache 的
  `ct_text_dup` 现在经 BuildApi 转发，链接集合必须同步；这是适配层，不是
  行为变化。
- dogfood_baseline 按域刷新（build 的 intern 1→0，代码归 semantics）；
  p88_metrics 发射 C 151261→151293（+32：跨模块调用与单元 banner 路径）。

**S6 验收（`92d3445b2` 树）**

```console
$ python3 test/ref1/check_build_deps.py
check_build_deps: build deps are exactly program/semantics/emit/lir; every build unit imports only those; ParseBoundary lives in semantics
$ sh test/ref1/run.sh
test/ref1: 150 passed, 0 failed
$ python3 tools/module_check.py --check --recursive
module_check: 123 unit(s), 14 module declaration(s), 56 observed dep edge(s), 0 cycle(s)
$ python3 tools/module_check.py --types
module_check: types.tsv: 324 row(s), all declared, no empty shell
$ python3 tools/layering_check.py --check
layering: 123 unit(s), 14 module(s), 0 forbidden edge(s), 0 whitelisted edge(s)
$ bash selfhost/check-seed.sh
check-seed: OK (120 .c + 122 .h, two rebuild rounds byte-identical, hand-edit negative red)
$ bash selfhost/check-all.sh
check-all: OK (10 hard gates green)
$ bash test/ir/run.sh ./.temp/tmp-r6s5/ct-s6
ir: OK (87 corpus byte-identical, 4 TIR negatives, 6 LIR negatives, 9 LIR fixtures, 2 module builds, selfhost=1, 17 checks)
$ sh test/ref1/j7_baseline.sh ./.temp/tmp-r6s5/ct-s6
j7_baseline: 3 passed, 0 failed
$ bash selfhost/check-sanitizers.sh
check-sanitizers: OK (711 checks, no sanitizer report)
```

**单批回滚演练（`92d3445b2` 的反向）**

在 `.temp/rollback-s6` 的本地 clone 里 `git revert 92d3445b2`：

```console
$ python3 tools/module_check.py --check --recursive
module_check: 123 unit(s), 14 module declaration(s), 62 observed dep edge(s), 0 cycle(s)
$ grep '^deps' selfhost/ct-ast/build/module.toml
deps = ["source", "ast", "diag", "emit", "grammar", "lex", "lir", "program", "semantics", "symbols", "tir"]
$ sh selfhost/seed-ct.sh build .temp/ct-reverted && ./.temp/ct-reverted -v
ct-ast v1.3.2
$ CT_C_BOUNDARY=allow ./.temp/ct-reverted build test/cases/01_trait_basic.ct
compile-smoke=ok
$ python3 test/ref1/check_program_core.py   → green
$ python3 test/ref1/check_split.py          → green
$ python3 test/ref1/check_check_entry.py    → green
$ python3 test/ref1/check_emit_entry.py     → green
```

回滚后 deps 回到 11、恢复的 seed 仍可构建并编译 fixture，S1–S5 判据不受
影响；S6 自己的两个夹具（`check_build_deps`、改指 semantics 的
`check_parse_entry`）随其实现一起回退，符合按片回滚的预期。

## 9 S5 交付记录（2026-12-07）

| 项 | 值 |
| --- | --- |
| 基线 | `7e0a36c5e`（S4 交付，v1.3.2） |
| 红证提交 | `99b1acb36` `test(ref1): R6-2c S5 program core 红`（只改夹具；父提交 = 基线） |
| 实现提交 | `4284945f8` `feat(build): R6-2c S5 Module 去 ast/source/diag/symbols，program 收协作者` |
| 入口 | `program/BuildCtx.type.ct`（arena/sym 不透明行）、`program/BuildApi.h.ct`（source 适配）、`semantics/BuildChecks.type.ct`（cycle/layout/`--lib` ABI/drop）、`semantics/DiagApi.type.ct` |
| 结构夹具 | `test/ref1/check_program_core.py`；`check_emit_entry` symbols 84→0、`check_parse_entry` 250→0、`check_split` 记 BuildCtx |
| 版本 | 1.3.2 不动；未 push、未 tag；seed 留待 S6 重新生成 |

**S5 边界与偏差**

- `program` 在模块图上只可 import `source`（`tools/layering_check.py`），
  所以 arena/symbol **不透明**地放在 BuildCtx；真正解引用符号表/AST/
  诊断的 cycle/layout/`--lib` ABI/drop 体放在 `semantics`（它本来就有
  ast/diag/source/symbols 依赖）。这不是把 `symbols::` 换成空壳：Module
  里 77 行 `symbols::` 与 18 行 `ast::`、48 行 `diag::`、161 行
  `source::` 全部有实际去处，`check_program_core` 逐一钉住。
- `Cache`/`BuiltinLayer` 留 build（模块图 §3：build = cache / cc / 内置
  层），Module 仍持这两个字段；RunOptions 所主迁到 `program`。
- `build/module.toml` deps 仍 11；没有删 deps 造假。deps==4 是 S6 判据。
- 为不破坏 R4-1 的 Pos 门禁，诊断适配器收 `struct Pos`（由
  `program::prog_pos` 构造），签名里不出现裸 `(int line, int col)`。

**S5 验收（`4284945f8` 树）**

```console
$ python3 test/ref1/check_program_core.py
check_program_core: program owns the build fields and the source-only adapters; semantics owns the symbol/AST/diag core; Module names no ast/source/diag/symbols/tir unit
$ sh test/ref1/run.sh
test/ref1: 149 passed, 0 failed
$ bash selfhost/check-ast.sh
== summary: 1845 passed, 0 failed, 6 skipped ==
$ python3 tools/module_check.py --check --recursive
module_check: 123 unit(s), 14 module declaration(s), 62 observed dep edge(s), 0 cycle(s)
$ python3 tools/module_check.py --types
module_check: types.tsv: 324 row(s), all declared, no empty shell
$ python3 tools/layering_check.py --check
layering: 123 unit(s), 14 module(s), 0 forbidden edge(s), 0 whitelisted edge(s)
```

全量门禁：check-warnings 732、check-semantics 24、goldens 25/25 · 4/4、
pkg 166、security 10、sanitizers 711、J-7 3/3、IR 87、docs 全绿
（2026-12-07 复跑）。`seed` 两轮与 deps 4 留 S6。

## 11 独立复核与 T-7 映射（2026-12-07）

本方案在 `issue/ref1done`（复核 HEAD `e00b8ba3f`）上由 REV/REVIEW 独立复跑：

| 项 | 实测 |
| --- | --- |
| deps | `["program", "semantics", "emit", "lir"]` |
| `Module` 七类直连 | ast/source/diag/symbols/lex/grammar/tir 限定引用均 0；import 只 `build/program/semantics` |
| S1–S6 | 红/绿父子 6/6；红树 6/6 rc=1；绿树 6/6 rc=0 |
| seed | 120 `.c` + 122 `.h`，两轮逐字节 |
| 门禁 | check-all 10、REF-1 150/0、IR 87/0、J-7 3/3、docs/g0/g1/g6/g8/g9 绿 |

T-7 记录形式：分支重建后，S1/S4/S6 正文的 `baseline` 指向旧链/非直接父，
S5 正文缺 `baseline` 行；实际父提交分别为 S1→`8da435eb0`、S4→`1b46fe982`、
S5→`7e0a36c5e`、S6→`240c2a9a8`，红/绿实质成立，按 W3/W4/W5 先例记录式接受映射，
不改写历史。详见 [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md) §5。

**判定：R6-2c 完成；REF-1 只写「G1 交付 + R6-2c 完成」，不写「重构完成」，
不签「P5 交付」**；未纳入项（`--exports`、`--two-instance`、叶子方法计数、
单元/代码行/单单元参考数）见 REV §4。版本保持 **1.3.2**，未 bump/tag/push。
