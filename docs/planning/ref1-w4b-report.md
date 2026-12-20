# REF-1 W4b（P3）状态报告：R4-1b 符号方法面（**W4「P3 交付」（记录式）**）

> 中文 · 性质：**W4b（R4-1b）的状态与证据**。按 J-12 §3.1.3 的单会话记录式
> 签收：三行由 DEV 按证据记录；用户 2026-12-05 随 W4 补签。本文件写
> **W4「P3 交付」（记录式）**，**不写「W4 收口」**。REF-1 归 `v1-PH-3`，
> 版本保持 **`1.3.1`**，本波**不 bump、不 tag、不 push**。
> 基线：`14836525a`（上一波端点）；红提交 `acb989e45`；绿提交 `d12ffb516`。
> 路线：[§3 W4](selfhost-refactor-roadmap.md)；上一波：[W4 报告](ref1-w4-report.md)；
> T-7 映射：[baseline 映射](ref1-w4-t7-baseline-map.tsv)。

## 0 结论（状态：R4-1b 交付，**W4「P3 交付」（记录式）**）

本轮只做 **R4-1b**（W4 报告 §4 的未开工片之一）：

- `trait SymbolOps`（87 方法）退场，拆成 9 个记录 trait，各 ≤10 方法；
- `struct Symbols` 只剩 9 个组合字段与 `use TypeAliasOps`（10 方法），达到
  W4「对外 ≤10 方法」；
- 每个记录新增 `struct Symbols *owner` 回指，方法体内跨表访问走 `owner`；
- 87 个 `sym_*` 入口的 body 改为路由到 `self-><table>.<method>(...)`。

**R4-2（`TModule` 53→6 字段）与 R4-4（`grammar` 3 类型）由 [W4c 报告](ref1-w4c-report.md)
交付**；本文件只覆盖 R4-1b。W4 六片已齐，状态为 W4「P3 交付」（记录式）。

| 任务 | 内容 | 状态 | 提交 |
| --- | --- | --- | --- |
| R4-1b | `Symbols` 方法面拆 9 个记录 trait | **完成（记录式签收）** | 红 `acb989e45` / 绿 `d12ffb516` |
| R4-2 | `TModule` ≤15 字段 | 已由 R4-2a/R4-2b 交付 | 见 [W4c](ref1-w4c-report.md) |
| R4-4 | 调用形/类型拼写落 `grammar` | 已交付 | 见 [W4c](ref1-w4c-report.md) |

## 1 红证（T-7，先红后绿）

复跑口径：`git archive 14836525a | tar -x -C /tmp/ref1w4b-red`，再把红提交的三个
夹具文件覆盖进去；命令与原始输出如下（实现前树）。`baseline: 14836525a`
是红提交 `acb989e45` 的实际父提交，也是 `HEAD` 祖先；映射见
[baseline 映射](ref1-w4-t7-baseline-map.tsv)。

```console
$ python3 test/ref1/check_symbols_methods.py
check_symbols_methods: FAIL: Symbols has 89 methods (cap 10)
check_symbols_methods: FAIL: trait SymbolOps still exists (the 87 methods were not split)
check_symbols_methods: FAIL: 0 traits are hosted by the nine records, expected 9
check_symbols_methods: FAIL: 87 baseline methods are gone: grow declare_var ...
$ python3 test/ref1/check_symbols_split.py
check_symbols_split: FAIL: 0 `owner` back-pointers, expected 9
$ python3 tools/module_check.py --limits --methods 10 --type Symbols
module_check: FAIL: frontend/sym/Symbols.h.ct:Symbols methods 89 > 10
```

三者退出码均为 1。红提交只含夹具与 `test/ref1/run.sh` 的 R4-1b 段，树仍红。

## 2 R4-1b 交付

**拆分**（[Symbols.h.ct](../../selfhost/ct-ast/symbols/Symbols.type.ct)）：

| trait | 宿主记录 | 方法数 | 内容 |
| --- | --- | ---: | --- |
| `ScopeCoreOps` | `Scope` | 10 | grow、容量、scope 栈、闭包、`var_at`/`scope_at`、`declare_var` |
| `DeclOps` | `ParseCtx` | 10 | 全局/常量/变量声明与 `var_*`、`find_var`、`find_qualified_global` |
| `TypeOps` | `TypeTable` | 10 | 类型表与索引、typedef 目标、`ensure_ginst_capacity` |
| `NameOps` | `BareTable` | 10 | 裸名/别名表、`resolve_type`、`ns_decl_*` |
| `TraitOps` | `AliasTable` | 8 | trait 表、`trait_inst`、`impl_use_concrete`、`ensure_tmpl_field_capacity` |
| `MethOps` | `ImportAliasTable` | 9 | 方法注解与 trait 派发（`method_trait*`） |
| `StructOps` | `AdtTable` | 10 | struct 表、索引、字段块、实例行 |
| `FnOps` | `FnRegistry` | 10 | 函数表、参数列、泛型实例容量 |
| `CNameOps` | `CNameTable` | 10 | `cname_*`、`reserved_name`、`unit_name`、`fail`/`last_error` |

合计 87。`Symbols` 的对外面改为 `use TypeAliasOps`（10 方法）。

**`owner` 回指**：9 个记录各加 `struct Symbols *owner`；`symbols_get()` 首次调用
时一次性设置。方法体里 `self->owner-><table>.<field>` 读跨表字段，
`self->owner-><table>.<method>(...)` 调跨记录方法。为让命名空间内的
`struct Symbols *owner` 解析到本单元 tag，新增前置声明 `struct Symbols;`。

**入口**：87 个 `sym_*` 入口 body 统一改为 `return self-><table>.<method>(...)`；
`sym_alias_*` 入口不动（`TypeAliasOps` 仍在 `Symbols` 上）。

**关于宿主分配（必须记录的口径）**：本轮按「9 个记录各 ≤10 方法」的硬上限
机械分配，因此有两个 trait 的宿主不是它读得最多的表（`TraitOps`→`AliasTable`、
`MethOps`→`ImportAliasTable`），另有 `DeclOps`→`ParseCtx`、`CNameOps` 兼管
错误态。这不是新的内聚边界：拆分契约是**表面**（`Symbols` ≤10 方法、9 个
≤10 方法 trait），方法靠 `owner` 回到自己的表。若 REQ/EDITOR 要按表内聚分配，
Scope 与 AdtTable 的自然方法数是 25–30，单记录 ≤10 的上限不可能同时成立，
需要另立一片重划上限，不能在本片内「两全」。

## 3 门禁与度量（本报告提交时）

| 门禁/度量 | 命令 | 结果 |
| --- | --- | --- |
| REF-1 全套 | `sh test/ref1/run.sh` | **90 passed / 0 failed** |
| R4-1b 夹具 | `python3 test/ref1/check_symbols_methods.py` | 绿（9 traits、87 方法、owner） |
| R4-1 夹具 | `python3 test/ref1/check_symbols_split.py` | 绿（9 字段、9 表 ≤15 字段、owner=9） |
| 方法上限 | `python3 tools/module_check.py --limits --methods 10 --type Symbols --type Scope …` | 绿（`Symbols` 9、各记录 ≤10；多行头部按模块扫描口径计 9） |
| 字段上限 | `python3 tools/module_check.py --limits --fields 15 …` | 绿（`Scope` 14、`AdtTable` 13） |
| 不透明 | `python3 tools/module_check.py --opaque --leaves Symbols` | 绿 |
| 入口路由 | `python3 tools/sym_layout_check.py --check` | 绿（4 组、0 直呼） |
| 入口负例 | `python3 tools/sym_layout_check.py --selftest` | **20 负例全红、干净副本绿** |
| J-7 | `bash test/ref1/j7_baseline.sh <新编译器>` | **3/3**（342 诊断逐字、`--types` 58、goldens 4/4） |
| seed | `bash selfhost/check-seed.sh` | 两轮逐字节 + 手改负例红 |
| p88 度量 | `bash test/ast/p88_metrics.sh <新编译器>` | 9/9（emitted C 133,960 → 134,110） |
| sanitizer | `bash selfhost/check-sanitizers.sh` | 711 checks，无报告 |
| 全量 | `bash selfhost/check-all.sh`（`TMPDIR` 在仓库外） | **OK（10 硬门禁全绿）** |

## 4 行为等价

- 342 条诊断逐字（J-7 第 1 项）；`--types` 58 例；emit goldens 4/4。
- seed 两轮逐字节：新编译器编译自身两次结果与 `bootstrap/` 完全相同。
- REF-1 90/0；`bootstrap/` 由 `selfhost/gen-seed.sh` 重新生成，未手改。

## 5 交付后的遗留（W4 范围外）

| # | 项 | 现状 | 去向 |
| --- | --- | --- | --- |
| 1 | `TModule` 字段 | 已由 R4-2a/R4-2b 拆到 6 字段 | 已完成 |
| 2 | `TBuilder` 方法面 ≤20/≤300 | 14 字段、0 方法、48 函数最大 292 | 已达标（REVIEW 复算） |
| 3 | 调用形/类型拼写落 `grammar` | 已由 R4-4 交付 | 已完成 |
| 4 | R4-5 签收 | 记录式三行已落；用户 2026-12-05 补签 | — |

> R4-2 的口径更正（1,342 → 最终夹具 635 = 23 + 612）见
> [W4c §2](ref1-w4c-report.md) 与 [W4 报告 §4](ref1-w4-report.md)。1,342 是字段名
> 裸计数，不能机械替换。

## 6 未覆盖声明

- 本片不声称 W4 收口；W4 只写「P3 交付」（记录式）。
- 宿主分配的表面口径见 §2 末段；这是硬上限下的取舍，不是内聚结论。
- 红证由 VERIFY 独立复跑认定；本仓单会话按 J-12 记录式处理，不冒充自然人签名。
