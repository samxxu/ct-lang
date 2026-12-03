# SH-126 B3 · Symbols 四组窄入口设计与调用面盘点

> 2026-12-03 · DEV · 基线 `89cec10e`（branch `issue/sh126sym`）· `CTC_VERSION` 1.2.4
> 归属：[SH-126 B3](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)；
> 口径：[OO/设计模式分析](2026-11-30-selfhost-oo-refactor-analysis.md) §3.1 / §5.2（私有角色 trait +
> 每角色窄 `pub` 入口）、[dogfooding 分析](2026-11-30-selfhost-dogfooding-analysis.md) §6.2（S10）。
> 本文是开工前的设计记录，不是完成报告；组状态见 §8，随提交更新。

## 1 范围与结论

`Symbols` 是“一个翻译单元的符号表”：函数/变量/作用域/类型/结构体/trait/ADT 与命名空间前缀、
解析器的 impl/return 上下文都放在同一状态对象里。表太大（4276 行、21 MB `__DATA` 曾是其理由），
**状态对象不拆**；B3 只收窄它跨单元的入口面：

- 现状：`pub trait SymbolOps`（实测 **87** 个方法）+ `pub trait TypeAliasOps`（10 个方法）暴露给
  30+ 单元，调用点直接写 `sym->method(...)`；trait 是事实上的“第二命名空间”。
- 目标：`SymbolOps` 的 87 个方法按职责分到四组，跨单元只走四族 `pub` 函数：
  `sym_type_*` / `sym_fn_*` / `sym_scope_*` / `sym_adt_*`；trait 留给单元内实现，最终（四组全部
  收窄后）去掉 `pub` 并删除 `use SymbolOps`，消费者只依赖窄入口。
- 本批不改语言、ABI、诊断文本与用户可见行为；不改 `CTC_VERSION`；不手改 `bootstrap/`。

> 卡片写“54 方法”，实测 `SymbolOps` **87** 方法（SH-123 等后续片追加了 cap grower 与
> 方法注解入口）。本设计覆盖全部 87 个，不按 54 缩减范围；差异在此登记，供 REV 对照。

## 2 职责边界

四组按“状态种类 + 变化原因”切分；一组的入口只回答该组的问题：

| 组 | 前缀 | 职责 | 不负责 |
| --- | --- | --- | --- |
| 类型 | `sym_type_*` | 类型名表（`types`/`tindex`）、typedef target、import alias、exported bare type、命名空间拼写与类型名解析 | 结构体/trait 行（ADT 组）、函数签名 |
| 函数 | `sym_fn_*` | 函数行（`ftab`/`funcs`）、参数列、参数注解、函数名解析、泛型实例容量 | 变量/作用域、trait 方法派发 |
| 作用域 | `sym_scope_*` | 变量表与作用域栈、闭包行、单元名/保留名、cname 注册表、会话生命周期（`grow`）与错误（`fail`/`last_error`） | 类型表、ADT 表 |
| ADT | `sym_adt_*` | 结构体/联合/ADT 行与字段、struct 索引、trait 表、trait 实例、trait 方法派发、inherent 方法注解 | 类型名解析、变量作用域 |

边界判据（可机械核对）：

1. 每个 `SymbolOps` 方法只出现在一组（工具校验集合相等，87/87）；
2. 入口名一律 `sym_<组>_<语义>`，定义只在 `Symbols.h.ct`；
3. 入口只做转发，不复制实现；方法体仍是唯一实现；
4. 组间不新增强依赖：入口都取 `struct Symbols *`，不新增 import；
5. `TypeAliasOps` 的 10 个方法是既有的独立角色 trait，**B3 不动**（调用点仍走
   `sym->find_type_alias(...)` 等）；若后续要求一并私有化，另开切片，不在本批偷偷扩围。

## 3 调用面盘点（基线实测）

统计口径：`selfhost/ct-ast/**/*.ct` 中形如 `sym->method(` 的直接调用，**不含**字段直读
（`sym->ntype` 等仍按结构体字段使用）；`self->sym->m(`、`sup->sym->m(` 计入。`ParseSupport`
的 facade（`SupportOps` 里对同名 Symbols 方法的包装）单列，因为它的调用点写的是
`sup->m(...)`，不是 `sym->m(...)`。

| 组 | 方法数 | 直接调用点 | 涉及单元 |
| --- | ---: | ---: | ---: |
| `sym_type_*` | 19 | 62 | 15 |
| `sym_fn_*` | 11 | 200 | 21 |
| `sym_scope_*` | 30 | 500 | 25 |
| `sym_adt_*` | 27 | 687 | 33 |
| **合计** | **87** | **1,449** | **41** |

`ParseSupport` 另有 26 个 facade 方法在单元内转发到 `sym->m(...)`（`declare_var`、`find_var`、
`var_at`、`find_func`、`fn_at`、`struct_at`、`add_type`、`resolve_type` 等）。这些是
“parse 层到符号表”的唯一桥；本批只把 facade 体内的直接调用改成窄入口，**保留 facade 本身**
（`sup->m(...)` 的调用点不动），避免把 1,449 个直接调用扩散成 2,000+ 个跨层改动。

### 3.1 `sym_type_*` 入口表（本组先做）

| 方法 | 窄入口 | 直接调用点 | 单元数 |
| --- | --- | ---: | ---: |
| `find_type` | `sym_type_find` | 21 | 9 |
| `tindex_build` | `sym_type_index_build` | 0（内部） | 0 |
| `tindex_put` | `sym_type_index_put` | 0（内部） | 0 |
| `tindex_drop` | `sym_type_index_drop` | 2 | 2 |
| `add_type` | `sym_type_add` | 1 | 1 |
| `set_type_target` | `sym_type_set_target` | 2 | 1 |
| `type_target_of` | `sym_type_target_of` | 0 | 0 |
| `type_target_text` | `sym_type_target_text` | 2 | 2 |
| `add_bare_type` | `sym_type_add_bare` | 3 | 1 |
| `ensure_type_capacity` | `sym_type_ensure_capacity` | 0（内部） | 0 |
| `ensure_bare_capacity` | `sym_type_ensure_bare_capacity` | 0（内部） | 0 |
| `ensure_alias_capacity` | `sym_type_ensure_alias_capacity` | 0（内部） | 0 |
| `ensure_type_alias_capacity` | `sym_type_ensure_type_alias_capacity` | 0（内部） | 0 |
| `ensure_global_type_alias_capacity` | `sym_type_ensure_global_alias_capacity` | 0（内部） | 0 |
| `add_alias` | `sym_type_add_alias` | 1 | 1 |
| `ns_decl_name` | `sym_type_ns_decl_name` | 1 | 1 |
| `ns_decl_text` | `sym_type_ns_decl_text` | 1 | 1 |
| `resolve_type` | `sym_type_resolve` | 1 | 1 |
| `resolve_type_text` | `sym_type_resolve_text` | 27 | 10 |

其余三组的“方法 → 入口”精确签名（返回类型、参数、转发实参）由
`tools/sym_layout_check.py` 的表钉住，随各组的红提交落地；本文不重复 87 行签名，避免两份真相。

### 3.2 调用点示例（类型组，改写前后）

```ct
/* 改前 */
ti = self->sym->find_type(core);
if (self->sym->add_bare_type(bare, full) != 0) return -1;

/* 改后 */
ti = frontend::sym::sym_type_find(self->sym, core);
if (frontend::sym::sym_type_add_bare(self->sym, bare, full) != 0) return -1;
```

`ParseSupport` facade 内同形改写（`self->sym->resolve_type(name, out, cap)` →
`frontend::sym::sym_type_resolve(self->sym, name, out, cap)`），facade 的调用点 `self->sup->resolve_type(...)`
不变。

## 4 落点与依赖方向

| 项 | 落点 | 理由 |
| --- | --- | --- |
| 入口原型 | `Symbols.h.ct`，`symbols_get()` 原型之后 | 跨单元消费者已 import 该单元；不新增单元/import |
| 入口定义 | `Symbols.h.ct` 末尾（`impl` 之后） | 方法体仍是唯一实现；入口只转发 |
| 实现 | 仍留在 `impl SymbolOps for Symbols` | 本批不搬函数体，J1 只改调用拼写 |
| parse 层 facade | `ParseSupport.h.ct` 的 `impl SupportOps` | 保留现有跨层边界，只换内部转发 |
| `TypeAliasOps` | 不动 | 见 §2 第 5 条 |

依赖方向不变：`parse → sym` 单向；`backend → frontend` 的 178 条 import 预算不变；
`parse → Memory` 的 26 单元预算不变。入口不反向 import 任何消费者。

## 5 分片与提交计划

每组两段；每段独立红/绿/seed/p88，可单独回退。顺序：**type → fn → scope → adt**
（由小到大：62 → 200 → 500 → 687 个直接调用点）。

| 段 | 内容 | 红提交 | 绿提交 | 同批 |
| --- | --- | --- | --- | --- |
| ① 窄入口搬移 | 加 entry 原型/定义；改写本组直接调用点与 facade 转发；trait/实现不动 | `test(sym): SH-126 B3 红 — Symbols <组> 窄入口棘轮` | `refactor(sym): SH-126 B3 段① — Symbols <组> 窄入口` | seed（J3）+ p88 live pin（J5） |
| ② S10 范式 | 把本组仍以 C 形态存在的重复实现收成一条机制（见 §6.2） | `test(sym): SH-126 B3 段②红 — Symbols <组> S10` | `refactor(sym): SH-126 B3 段② — Symbols <组> S10` | seed（J3）+ p88 live pin（J5） |

每段绿提交前必须出现：① 工具 `--check` 绿 + `--selftest` 负例红；② 1,254 个用户语料
（`test/cases + test/ast + examples + lib`）用基线编译器与新编译器逐文件比退出码、stderr、
`-o` 生成 C 全同；③ `check-goldens-ast` 25/25；④ `--fixpoint-only` 两轮；⑤ seed 两轮逐字节；
⑥ p88 pin 同批回填。门禁清单见 §7。

## 6 验收判据

### 6.1 每段通用（J1–J8）

| # | 判据 | 命令 |
| --- | --- | --- |
| J1 | 用户语料生成 C 逐字节；被改函数体按“入口归一”后哈希不变 | 语料对比脚本；`tools/sh94_split_check.py`（需要时加归一说明） |
| J2 | 上限镜像零漂移 | `python3 tools/limits_sync.py --check` |
| J3 | seed 两轮逐字节 + hand-edit 负例红 | `bash selfhost/check-seed.sh` |
| J4 | `check-all` 9 硬门、`check-ast` 0 failed + fixpoint、goldens 25/25、warnings 0 | `bash selfhost/check-all.sh` 等 |
| J5 | p88 `emitted_after` live pin 同批回填；用户语料/切片 pin 不变 | `bash test/ast/p88_metrics.sh <ct>` |
| J6 | `unit-name-lint`、`layering_check`、`check-docs`、`g1`/`g6`/`g8` | 见任务报告 |
| J7 | 入口只在 `Symbols.h.ct`；无 import 环；`MAX_METHODS` 未顶格 | `tools/sym_layout_check.py`；layering |
| J8 | 每段记录行数、提交、回滚点；不改版本/tag | issue 处置段 |

### 6.2 S10：类型组第②段的选择

类型组有五个 `ensure_*_capacity`（`types` / `bares` / `aliases` / `taliases` / `gtaliases`）：
它们只差行类型与初始容量，增长/清零/上限判定逐行重复。第②段抽一个
`static int sym_rows_ensure(void **rows, int *cap, int need, int size, int initial)`，
五处只保留“调用 + OOM 消息”。同形实现在 `TModule.h.ct` 的 `tir_reserve` 已有先例
（行块增长、`CAP_LIMIT`/`NODE_LIMIT` 上限、零初始化）；这是“一个机制替代五份拷贝”的 S10，
不是搬文件。

曾考虑把 `ns_decl_name`/`resolve_type`/`type_target_of` 的缓冲区版本合并到池文本版本，
但 `resolve_type_text` 对“ambiguous bare export”返回裸名、而 `resolve_type` 失败并给
`that type is exported by more than one namespace...` 诊断；两者不等价，合并会改诊断。
按“S10 必须先证行为等价”的口径，不在本组做这一对，保留双形态并在此写明理由。

保留 C 形态并写理由的：`add_alias`/`add_bare_type` 的线性去重循环保留（表小、顺序敏感，
换成哈希会改变“先到先得”的判定顺序，超出行为等价的可证范围）；`tindex` 的开放寻址保留
（它是类型组的查询加速结构，不是重复的分派链）。

### 6.3 棘轮

`tools/sym_layout_check.py`（挂 `check-ast.sh` B3 段之后）：

- 87 个 `SymbolOps` 方法必须恰好分组一次；入口名必须以组前缀开头；
- 已启用组：入口原型/定义各一处、定义只在 `Symbols.h.ct`、入口体必须
  `return self-><method>(...)`（void 为 `self-><method>(...)`）；
- 消费者不得再写 `sym-><method>(`/`csym-><method>(`/`symbols_get()-><method>(`；facade
  （`sup->...`）只允许 §3 列出的 15 个方法（四组各 4/5/3/3），且 facade 体必须走入口；
- `fail` / `last_error` 与 `ParseSupport` / `Memory` 同名，只认符号表接收者；
- `--selftest` 20 个负例：删入口、错路由、重复入口、直接调用回插、删原型、
  入口复制到别的单元、各组入口缺失/直接调用回插、各段 S10 helper 缺失/内联、
  trait 私有化后仍 re-export；
- 全集启用后额外要求 `SymbolOps` 不带 `pub`（单元内 trait）。

未启用组只打印 pending，不判红；四组全部落地后把 `ENABLED` 改为全集，并把
`pub trait SymbolOps` 降为单元内 trait、删除消费者的 `use SymbolOps`（B3 的收尾片）。

## 7 门禁与回退

- 终验：`check-all 9`、`check-ast`、goldens 25/25、`check-seed` 两轮、`check-warnings` 0、
  `check-docs`、`g1`/`g6`/`g8`、`limits_sync`、`unit-name-lint`、`layering_check`
  （178/178）、`check-dist-install`（本机按设计 skip，exit 77）。
- 每段回退点：`git revert <绿 sha>` 回段①前；seed/p88 提交各自独立可退；段②的回退点单独记录。
- 中途停下时必须是完整可编译片：入口与该组调用点同时落地，不出现“入口已加、调用点半改”。

## 8 组状态（滚动）

| 组 | 段① | 段② | 说明 |
| --- | --- | --- | --- |
| `sym_type_*` | **完成** `2446869f` | **完成** `a75a8f4a` | 红 `4ac64495` / `4ec89122`；seed `ed25baca` / `232583cc`；p88 `5b41ef47` / `7c3c0e43` |
| `sym_fn_*` | **完成** `1e25d7c4` | **完成** `9a7e3a60` | 红 `58763200` / `7d3b8f45`；seed/p88 两段合并：`e5aa6bb6` / `6d9f14a4` |
| `sym_scope_*` | **完成** `f9961a60` | **完成** `1bb6580a` | 红 `5e9efc86` / `68ae9d2a`；seed `75a4c9dc` / `c4d99f42`；p88 `40d6be02` / `9343f2cb` |
| `sym_adt_*` | **完成** `c840f509` | **完成** `a1899919` | 红 `d30cb4b5` / `47a57e79`；seed `417bd66e` / `fe252b45`；p88 `5cbd343b` / `c5c48e2b` |
| 收尾（trait 私有化） | **完成** `680fcfe1` | — | 红 `89097b57`；seed `474cf536`；p88 `212560b2` |

类型组终验（HEAD `7c3c0e43`，本机 macOS arm64，`TMPDIR=/tmp/ct-sh126sym`）：
`check-all: OK (9 hard gates green)`；`check-ast` 1,828 passed / 0 failed / 6 skipped；
`check-warnings` 649 ok / 0 failed；goldens 25/25；`check-seed` 89 .c + 91 .h 两轮
逐字节；`p88_metrics` 9/0（emitted_after 110276）；`sym_layout --check` 1 组绿 +
`--selftest` 9 负例红；`layering_check` 178/178。`Symbols.h.ct` 4,276 → 4,368 行。
详见 [issue §11](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)。

函数组（HEAD `e5aa6bb6`）终验：同一套门禁全绿；`check-ast` 1,828 / 0 / 6；
`check-warnings` 649 ok；seed 89 .c + 91 .h；`p88_metrics` 9/0
（emitted_after 110314）；`sym_layout --check` type+fn 两组绿、`--selftest`
11 负例红；`Symbols.h.ct` 4,441 行。seed/p88 两段合并，口径见 issue §12。

scope / adt / 收尾（HEAD `212560b2`）终验：`check-all: OK (9 hard gates green)`；
`check-ast` 1,828 passed / 0 failed / 6 skipped；`check-warnings` 649 ok / 0 failed；
goldens 25/25；seed 89 .c + 91 .h 两轮逐字节；`p88_metrics` 9/0
（emitted_after 110615）；`sym_layout --check` 四组绿、`--selftest` 20 负例红；
`layering_check` 178/178；`limits_sync` 52/120/0；`Symbols.h.ct` 4,798 行。
四组共 87 方法 / 1,449 调用点 / 41 单元全部收窄，详见 issue §13–§15。
