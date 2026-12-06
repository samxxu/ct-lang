# R6-2c 独立立项方案：build 依赖收口到 program/semantics/emit/lir

> **状态：proposed（DEV 起草，2026-12-06）。不是已批准任务，不改 deps、不改代码。**
> R6-2c 是 REF-1 W6 的剩余项之一；本文件给出可独立开工/验收/回滚的方案，
> 避免在 W6f 内做半成品依赖倒置。版本仍 **1.3.1**，REF-1 归 `v1-PH-3`。

## 1 现状（基线 `18eef2940`）

| 项 | 实测 |
| --- | --- |
| `selfhost/ct-ast/build/module.toml` 的 `deps` | **11**：`ast diag emit grammar lex lir program semantics source symbols tir` |
| 目标 | **4**：`program semantics emit lir`（R6-2c 验收口径） |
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
| S2 | `semantics/CheckEntry.h.ct`：把一个 `program` 记录跑完 TypeCheck/Memory，返回检查点与诊断；`Module` 不持 `TypeCheck`/`Memory` | 无 `semantics::` 直接 import；check-semantics / J-7 |
| S3 | `emit/EmitEntry.h.ct`：输入 program/检查点，输出 C 树；`Module` 不持 Emitter | 无 `emit::` 直接 import；goldens 25/25+4/4 |
| S4 | `lir/LowerEntry.h.ct` 归位；`Module` 只调 lower 入口 | 无 `lir::` 直接 import；LIR 87/0 |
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
