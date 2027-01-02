# REF-3c O7.0 裁定：类型上限口径、落点与出口

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c-O70-RULINGS-1`（O7.0 前置裁定；只写文档，不改源码、不改批次目标、不提交） |
| 状态 | 裁定（2026-12-10）：B1–B4、B6–B12 由 ARCH/REQ/EDITOR 落计划；**B5 所有者 D-045 2026-12-10 改判为方法化 + AST receiver 规则扩展**（规则细节见 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)）；O7.6 冻结至 LANG-61 落地 |
| 基线 | `8d6a56490`（`v1.6.0` 线；审计基线 `64873bb76`；`ct-free-baseline.tsv` 头 `d31b11ef9`） |
| 性质 | 只读设计：`selfhost/**`、`test/**` 一行未改；本文件只新增裁定与证据 |
| 依据 | [阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) · [REF-3c 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) · [REF-3b](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md) · [需求池](../planning/requirements-pool.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) · [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) · [D-050](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-050.md) · [D-067](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-067.md) · [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) · [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md) |
| HEAD 事实 | `free_fn_check` 98 单元 / 1,425 未标 / 65 tagged；`type_level_check` 79 / 0 / 0；`check_type_caps` 红（`Stmt methods 15 > 12`）；`module_check --limits 12/12` **22** 条 |
| 复现 | §8 |

> 本文件回答 [REF-3c 计划](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) §2.4 的 9 项 O7.0 前置。结论按“可直接写进决策”的粒度给出；每项都指向可复现的 `file:line` 或命令。

## 0. 结论（每项一句）

1. **B1**：`check_type_caps` 的方法数改为 p85 口径的**真实方法数 + only-down 基线**；既有 22 条 `--limits` 违规与 8 个 pin 超限全部进基线，只降不升；“12”只对**新增/增长面**是硬目标，31 个既有超限类型整体转入单独的 cap 收敛工作流。
2. **B2**：49 条 `ps_*` 落 **grammar 同单元的 5 个静态 companion + `ct_PsSem` 增 9 个方法**，`ParseSupport` 的 84 个方法一个不加；调用点只做 `ps_x(` → `ct_Ps*::x(` 的机械重命名，`put_json_parse` 保留 `callback`。
3. **B3**：本轮**不改 `types.tsv` 既有行的 kind**；`LModule`（49 字段）与 `TModule`（47 条自由函数、42 条计划实例方法）作为“不升级”的硬证据；升级前置写死 4 条，任何一条不成立就不升。
4. **B4**：`Emitter` 的 29 条落 `ct_EmitBind`（7）/`ct_EmitCfg`（12）/`ct_EmitRun`（10）；`EntryWriter` 的 16 条（10 pure + 6 未标）落 `ct_EntryText`（6）/`ct_EntryMap`（10）；`EmitBoundary` 的 28 条落 `ct_EmitBoundaryCfg`（10）/`Plan`（9）/`Run`（9），27 个 fixture 名与第 28 条 `emit_boundary_abi_source` 同 commit 更新。
5. **B5（所有者 D-045，2026-12-10 改判）**：**不走 facade，`Symbols` 改类型方法化**——9 条 `sym_*` 成为 `Symbols` 实例方法（`s->scope()`），`symbols_new` 删除、调用点改 `Symbols::new()`；14 条表行 helper 内联；6 条 static helper 收进私有 `ct_SymRows`；`Symbols` 公开方法 10（9 accessor + `new`）≤ cap 10；`type-level-exceptions.tsv` 的 10 条 facade 例外删除；`ct-free: facade` 不新增；**1,058 处链式调用不改**，依赖新的语言卡 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md)。
6. **B6**：O7.11 承接 23 条 `pure`（`AmalgamWriter` 16 / `Module` 3 / `EmitWriters` 4），三单元不在 1,425 内；出口 `pure=0` 只由 O7.5（10 条）+ O7.11（23 条）共同达成，且不得给三个已超限类型加方法。
7. **B7**：`test/**` 的**语义期望**不动，4 个结构 fixture 允许随单元形状**同 commit** 更新，并在提交信息里逐条写明旧/新形状。
8. **B8**：递归统一规则——同单元互递归挂 `use` trait 拿 proto，纯自递归改显式栈；12 个活跃单元逐个在 unit 卡点名走哪条，goldens/seed 逐字不变。
9. **B10**：A2 的行为类型数按**实测记录**，不再写死 79/81；`0 pinned / 0 new` 是唯一断言。**B11**：seed 重钉与 unit 必须同 commit。**B12**：`REQ-FREE-FN-ZERO-1` 已恢复（`requirements-pool.md:814-828`），本项关闭。

## 1. B1 · 类型上限口径

### 1.1 失真到什么程度（HEAD 实测）

`check_type_caps.py:22` 定义 `CAP = 12`，`:25-34` pin 八个类型，`:74-77` 用 `module_check.collect_types` 的 `fields/methods` 判分。后者的方法数来自 `module_check.py:335-343` 的 `method_count`，而 `impl_methods`（`module_check.py:277-299`）只认「`impl T {` 内、4 空格缩进、签名单行、开括号在下一行」一种写法：

- `impl SupportOps for ParseSupport`（`grammar/ParseSupport.h.ct:1699`）一概不计；
- `struct ParseSupport { ... } use SupportOps;`（`ParseSupport.h.ct:214-218`）的 `use` 在收尾 `}` 同一行，`proto` 也读不到；
- 于是 84 个真实方法只进账 2 个。

八个 pin 类型的真实数字（方法数用 p85 的 `functions[]`/`kind=method`/`owner` 计数，字段数用 `module_check.collect_types`）：

| pin 类型 | kind | 字段 | gate 方法 | **真实方法** | 差 |
| --- | --- | ---: | ---: | ---: | ---: |
| `TokenStream` | session | 5 | 0 | **53** | 53 |
| `Lexer` | host | 5 | 5 | **17** | 12 |
| `Emitter` | host | 12 | 11 | **44** | 33 |
| `Memory` | host | 7 | 12 | **43** | 31 |
| `Expr` | host | 5 | 11 | **71** | 60 |
| `Stmt` | host | 4 | 15 | **34** | 19 |
| `Parser` | host | 6 | 12 | **14** | 2 |
| `ParseSupport` | host | 3 | 2 | **84** | 82 |

按同一口径，HEAD 上**非 `row` 且字段或方法超 12 的类型有 31 个**，而 `module_check --limits` 只报 22 条，因为它漏掉 `TokenStream`（53）、`ShellWriter`（50）、`Diag`（31）、`AdtReg`（13）等 gate 读不到的类型。另有 **35 个 `row` 类型声明了方法**（`DeclWriter` 49、`LModulePlan` 21、`PkgInstall` 15…）；`row` 目前是 `--limits` 的豁免口，这与 `types.tsv:5-7` 的 “row = 不用方法” 不一致，但属既有结构债，不在 REF-3c 的改造范围（见 §1.3）。

> 计数勘误：审计正文 §0/§8 写 21 条，但审计 §1.4 的清单和 HEAD 实测都是 **22 条**；`test/ref1/run.sh:805` 的注释仍写 “The 13 violations at the W6f baseline”，也是陈旧数字。三处都按 22 记。

### 1.2 裁定

**B1-1（计数机制，ARCH 签）**：新增 `tools/type_cap_report.py`，统一“真实字段/方法”口径，并让两个调用方都消费它：

- 字段：`module_check.collect_types`（`module_check.py:636-661`），字段计数已准确；
- 方法：`p85_inventory --root . scan --json` 的 `functions[]` 中 `kind == "method"` 按 `owner` 分组计数；这条口径同时覆盖固有 impl、`impl Trait for T` 与 static 方法，且不依赖缩进/换行形态；
- `test/ref1/check_type_caps.py` 不再直接调 `mc.method_count`，改为读该报告；`test/ref1/run.sh:802-803` 与 `:807-808` 两条都改为消费 `python3 tools/type_cap_report.py --check`（后者原来直接跑 `module_check --limits 12/12`）；
- `module_check --limits` 保留为**清单/记录**命令，不再承担 REF-3c 的判分（否则它仍用失真的 `method_count`，基线文件里的诚实数字与它对不上）；
- `module_check.py` 的 `method_count` 本身不改（`check_symbols_methods.py:180` 等仍在用），避免一次改动同时改变多个 fixture 的含义。

**B1-2（only-down 基线，ARCH 签）**：新增 `tools/gates/type-cap-baseline.tsv`，O7.0 一次性钉住 O7.0 时点的全部超限行：

```text
# baseline: <O7.0 unit commit sha>
# module<TAB>type<TAB>fields<TAB>methods
grammar	ParseSupport	3	84
grammar	Expr	5	71
emit	EntryWriter	14	69
lex	TokenStream	5	53
emit	Emitter	12	44
...
```

判分规则（二值）：

1. 基线行：`current.fields <= pinned.fields && current.methods <= pinned.methods`；任一涨即为红；
2. 基线外的新 `(module,type)`：`fields <= 12 && methods <= 12`，否则红（“新增红”）；
3. 基线行在树里消失：允许（只降不升的删除方向），报告记录即可；
4. **新声明的类型不得用 `row` 承载方法**：`row + methods > 0` 只对已登记的 35 个存量类型豁免，新增即红（堵住 `row` 再当逃生口）。

**B1-3（既有 22 条的处理，ARCH+REQ 签）**：22 条不修、不豁免、也不当作 REF-3c 的出口；它们全部进 B1-2 的基线，因此 HEAD 在 O7.0 之后是“基线绿、增长红”。`check_type_caps` 的语义从 “8 类型 ≤12” 改为 “8 类型 ≤ pinned 真实值、只降不升”；`Stmt 15>12` 由“既有红”变为“基线行 `grammar Stmt 4 34`”。

**B1-4（每批复核命令，ARCH 签）**：每个 unit 卡开工前/收尾各跑一次：

```console
$ python3 tools/type_cap_report.py --root . --check
$ python3 tools/type_cap_report.py --root . --type ParseSupport --type Emitter --type EntryWriter
```

输出形如 `ParseSupport fields=3 methods=84 baseline=84 delta=0`；`delta > 0` 即停批。底层可独立复算：

```console
$ python3 tools/p85_inventory.py --root . scan --json > /tmp/p85.json
$ python3 - <<'PY'
import json
from collections import Counter
d = json.load(open('/tmp/p85.json'))
m = Counter(f['owner'] for u in d['units'] for f in u['functions']
            if f['kind'] == 'method' and f.get('owner'))
for t in ('TokenStream','Lexer','Emitter','Memory','Expr','Stmt','Parser','ParseSupport'):
    print(t, m[t])
PY
# 53 17 44 43 71 34 14 84
```

**B1-5（8 类型表，ARCH 签）**：要列。把 §1.1 的表原样写进计划 §2.4 B1，标注“recorded, not gated”；此后计划里任何“某类型还有 N 个方法余量”的句子都必须引用这张表，不得引用 `check_type_caps` 的 gate 数字。

**B1-6（12 的定位，ARCH+REQ 签）**：拆成两层，不再含糊：

- **对新增/增长面，12 仍是硬目标**：REF-3c 每批新建的 companion、被某批触碰而增长的类型，收尾必须 ≤12 字段/≤12 方法（B1-2 规则 2）；本次裁定的所有落点（§2、§4）都按 ≤12 设计。
- **对既有 31 个超限类型，12 转成单独的 cap 收敛工作流**：另立 `REQ-CAP-CONV-1`，范围是 `ParseSupport 84 / Expr 71 / EntryWriter 69 / TokenStream 53 / ShellWriter 50 / Emitter 44 / Memory 43 / Stmt 34 / Diag 31 / Module 22 / ct_TbState 14 字段…` 的拆分与字段瘦身，以及 35 个 `row`+方法类型的 kind 归位。该工作流不是 REF-3c 的出口，也不阻塞 O7.1–O7.11。

### 1.3 A9 在 HEAD 的判分结论

- 现状：`check_type_caps` 红（`Stmt`）；`module_check --limits` 22 条；两者都不是 REF-3c 引入的。
- O7.0 之后：A9 = “B1-2 基线不涨 + 新增面 ≤12”；HEAD 的记录是“8 个 pin 全在基线内、22 条 `--limits` 全在基线内”，与 `0 legacy` 的出口口径解耦。
- 不把 A9 降级为“仅记录”：否则 `--write-baseline` 之外的任何增长都不会被发现；B1-1 的诚实计数正是为了让 A9 重新具备判分能力。

## 2. B2 · `ParseSupport` 落点

### 2.1 选什么

**选“新建 companion 族”，不选并入 `ct_PsSem` 主体，也不选 `ParseEntry`。** 理由：

- `ct_PsSem` 是 grammar 的 ABI 表宿主（`grammar/ParseSupport.h.ct:142`，5 个 hook 指针），49 条全塞进去会把 1 个方法变成 50 个；
- `ParseEntry` 在 `semantics`（`types.tsv:180` 为 `row`），grammar 调用它会新增 `grammar → semantics` 的编译边，而 `semantics` 已经 `import grammar::ParseSupport`（`semantics/ParseEntry.h.ct:22`），双向边会成环；
- companion 放在 `grammar/ParseSupport.h.ct` 同单元，零新依赖。

对象状态：**0 字段、static-only、无状态 namespace**。它们操作的状态仍是 `ct_PsSem` 的五个 hook 表，经模块私有 `g_sem`（`ParseSupport.h.ct:255`，由 `ct_PsSem::bind` 在 `:1387-1394` 绑定）到达；不复制字段、不新增 `g_*`。`ct_PsSem` 只吸收 `extra` 一组的 9 条（1→10，≤12）。

方法分组（49 条一条不漏）：

| 宿主 | kind | 方法数 | 成员（去掉 `ps_*` 前缀） |
| --- | --- | ---: | --- |
| `ct_PsSem`（既有） | host | 1 → **10** | `maybe_box` `last_error` `inst_method_ret_text` `rewrite_init_text` `clear_error` `overload_count` `overload_pos` `overload_key_text` `trait_slot_suffix` |
| `ct_PsOwnNs`（新） | host | **12** | `nowner` `set_nowner` `own_decl` `set_own_decl` `own_kind` `set_own_kind` `own_var` `set_own_var` `own_base` `set_own_base` `own_reserve` `mark_owned` |
| `ct_PsLeakNs`（新） | host | **9** | `leak_active` `set_leak_active` `leak_frame` `set_leak_frame` `set_leak_impl` `ret_owned` `set_ret_owned` `leak_return` `leak_delete` |
| `ct_PsProbeNs`（新） | host | **6** | `in_builtin_layer` `in_layer_file` `fail` `last_error` `expr_mentions` `expr_returns` |
| `ct_PsTyNs`（新） | host | **8** | `expr_type` `expr_type_text` `expr_ctype` `expr_ctype_text` `is_iface_type` `is_iface_type_text` `iface_ref_type` `iface_ref_type_text` |
| `ct_PsUtilNs`（新） | value | **4** | `path` `set_path` `name_c_reserved` `opaque_type_base` |
| 保留自由函数 | — | **1** | `put_json_parse`（`FILE *` sink，标 `ct-free: callback`） |

合计 9 + 12 + 9 + 6 + 8 + 4 + 1 = **49**。`ParseSupport` 保持 3 字段 / 84 方法不动（`ParseSupport.h.ct:214-218`、`:262` 起）。

### 2.2 调用点迁移形态

全部调用点只做“前缀换成宿主”的机械重命名，receiver 不变，因此不会出现 method-on-temporary：

| 旧 | 新 |
| --- | --- |
| `ps_mem_own_decl(i)` | `ct_PsOwnNs::own_decl(i)` |
| `ps_mem_leak_frame()` | `ct_PsLeakNs::leak_frame()` |
| `ps_mem_in_layer_file(b)` | `ct_PsProbeNs::in_layer_file(b)` |
| `ps_tc_expr_type(n, o, c)` | `ct_PsTyNs::expr_type(n, o, c)` |
| `ps_tc_maybe_box(n, t, a)` | `ct_PsSem::maybe_box(n, t, a)` |
| `ps_path()` / `ps_set_path(p)` | `ct_PsUtilNs::path()` / `ct_PsUtilNs::set_path(p)` |
| `name_c_reserved(s)` | `ct_PsUtilNs::name_c_reserved(s)` |
| `put_json_parse(f, s)` | 不变（`callback`） |

证据：`ps_*` 的调用点共 3,027 处（含声明/定义），全部在 `grammar` 的 24 个单元内，无跨模块调用；同模块的跨单元静态调用已有先例（`grammar/ParseUnit.h.ct:103` 的 `Parser::get()`），跨模块静态调用也有先例（`semantics/ParseEntry.h.ct:362` 的 `ct_PsSem::bind(...)`），所以 `Type::method(...)` 形态可用。

### 2.3 `types.tsv` / `module.toml`

- `selfhost/types.tsv`：`ct_PsSem` 行不变（`:112`，仍 host）；新增 `ct_PsOwnNs` `ct_PsLeakNs` `ct_PsProbeNs` `ct_PsTyNs`（host）与 `ct_PsUtilNs`（value）五行。
- `selfhost/ct-ast/grammar/module.toml:4` 的 `types = [...]` 同步加这五个名字（`module_check --types` 要求树、`types.tsv`、`module.toml` 三向相等）。
- 既有 `ct_Ps*` 行的 kind 一律不动（与 B3 一致）。

### 2.4 fixture 同 commit 口径

`test/ref1/check_parse_entry.py` 当前**没有**任何 `ps_*` 断言（`:89-152` 只钉 `parse_unit`、`SESSION_TYPES`、`parse_boundary_*` 与 `Module` 的 `symbols::` 上限），因此 B2 本身不强制改它；O7.1 的 unit commit 仍需：

1. 同 commit 跑 `python3 test/ref1/check_parse_entry.py` 并保持绿；
2. 新增三条形状断言（可编辑，B7 允许）：`ParseSupport` 所在单元的自由函数 = 0、`ParseSupport` 方法数 = 84、五个 companion 各自 ≤12 方法；
3. 若同批的 `ParseEntry`/`ParseUnit`/`ParseBoundary` 形状变化（O7.1 的另外 129 条），`SESSION_TYPES`（`:59`）、`parse_boundary_*` 名单（`:141-143`）与该 fixture 的公开面断言**同 commit** 更新，提交信息写明旧/新形状。

## 3. B3 · `row → session` 政策

### 3.1 裁定

**本轮不改 `types.tsv` 既有行的 kind。** 计划 §3.1/§4.2 里所有“提升为 `X` session 对象”的措辞，一律解释为“**行为放 companion/namespace，数据记录保持 `row`**”，并在 §2.4 B3 与 §4.2 各批目标处删掉 `row→session` 的字面表述。

不升级的硬证据：

| 类型 | 现状 | 目标 kind 的契约 | 冲突 |
| --- | --- | --- | --- |
| `LModule` | `lir LModule row`（`types.tsv:237`），**49 字段** | `session` ≤10 字段 ≤12 方法（`types.tsv:5-7`） | 49 ≫ 10；本轮拆不动 |
| `TModule` | `tir TModule row`（`types.tsv:198`），6 字段 / 0 方法 | `tir/TModule.type.ct` 有 47 条自由函数，计划 §3.1 #6 要把 42 条 `TModule *` 转实例方法 | 42 ≫ 12（`session`），`host` 也过不了 12/12 |
| `ParseEntry` | `semantics ParseEntry row`（`types.tsv:180`） | 计划原文“提升为 session 对象” | 48 条自由函数；且 `row` 当前是类型级检查的豁免口 |
| `LowerSession` | `lir LowerSession row`（`types.tsv:248`） | 计划 O7.3 收 100+ 首参方法 | 一旦升 kind 立即 100+ 方法 |

补充事实：HEAD 已有 **35 个 `row` 类型声明了方法**（`DeclWriter` 49、`LModulePlan` 21…），说明 kinds 表与树本来就不一致。REF-3c 若在本轮强行改 kind，会把这些既存矛盾一次性引爆，且与“只做去全局化”的范围不符。

### 3.2 若将来必须升级：四个前置条件（缺一不可）

1. 目标 kind 的字段/方法口径成立：`session` ≤10 字段 ≤12 方法；`host` 也要过 12/12；
2. 同模块自由实例 = 0、自由工厂 = 0（`type_level_check --report` 该行 `instance=0 factory=0`）；
3. `types.tsv` 与 `module.toml types` **同一 unit commit** 改；A2 的行为类型数按实测记录（若只升 `LModule`+`TModule`，79 → 81；若有 companion 新增，按实际增量）；
4. `tools/gates/type-level-baseline.tsv` 保持无数据行（`--write-baseline` 不接受新债）。

`LModule` 49 字段不拆分、`TModule` 42 条不降到 12 之前，四条中的第 1 条永远不成立——这就是“本轮不升”的判据。

## 4. B4 · `Emitter` / `EntryWriter` / `EmitBoundary`

### 4.1 `Emitter`：三个静态 companion，12 字段不动

`Emitter` 本身 12 字段（`emit/EmitterCore.type.ct:294-307`，零字段余量）/ 44 方法（p85），本批**不增字段、不增方法**。29 条自由函数（全部在 `emit/Emitter.h.ct:1455-1739`）按“绑定期 / 配置期 / 运行期”拆三个 static-only companion，均声明在同一单元、读模块私有 `g_emit`（`:1445`），不新增状态：

| 宿主 | 方法数 | 成员（去掉 `ct_emit_` 前缀） |
| --- | ---: | --- |
| `ct_EmitBind`（新，host） | **7** | `bind` `bind_tables` `bind_units` `bind_flags` `bind_layout` `bind_parse` `bind_io_mask` |
| `ct_EmitCfg`（新，host） | **12** | `ntmp` `set_out` `body_hook` `clear_builtins` `add_builtin` `set_path` `set_user_node_start` `set_self_trim` `set_user_trim` `set_no_write` `no_write` `shell_ctx_init` |
| `ct_EmitRun`（新，host） | **10** | `abi_source` `program` `unit` `unit_header` `header` `map` `model` `last_error` `error_line` `error_col` |

7 + 12 + 10 = 29。命名边界：`bind*` 只写“运行一次”的协作方指针；`set_*`/`clear_*`/`add_*` 只写可重复的配置；`program/unit/map/model/header` 只做发射与查询。`ct_emit_abi_source` 归 `Run`（它是写文件动作，不是绑定）。`Emitter` 的 12 个字段仍由这些方法间接写入，companion 不持字段、不做拷贝。

### 4.2 `EntryWriter`：16 条（10 `pure` + 6 未标）落两个 namespace

`EntryWriter` 14 字段（`emit/EntryWriter.h.ct:401-417`，已超字段 cap）/ 69 方法（p85），**不增方法**。该单元的自由函数实际是 16 条：10 条 `pure` + 6 条未标（`ee_io_header_for`、`ct_shell_inc`、`ct_layout_base`、`ct_norm_type_text`、`ct_spell_container_release`、`ct_map_plan_add`）——计划 §4.1 只写了 10 条 `pure`，6 条未标同样必须在 O7.5 收掉。落点：

| 宿主 | 方法数 | 成员（去掉 `ee_`/`ct_` 前缀） |
| --- | ---: | --- |
| `ct_EntryText`（新，host） | **6** | `iface_type_text` `type_has_array_init` `base_type_text` `norm_type_text` `layout_base` `spell_container_release` |
| `ct_EntryMap`（新，host） | **10** | `map_count` `map_at` `call_count` `call_at` `elem_foreign` `io_header_for` `map_row_live` `shell_inc` `map_plan_add` `lir_body` |

两宿主均无状态（只读参数），放 `emit/EntryWriter.h.ct` 同单元；`EntryWriter` 的公开面断言 `check_emit_entry.py:237-241`（不得出现 `struct Module`/`struct Emitter`）保持不变。

### 4.3 `EmitBoundary`：28 条，三宿主，fixture 同 commit

事实修正：`build/EmitBoundary.type.ct` 有 **28** 条自由函数（`p85` 列表 `:44-212`），而 `check_emit_entry.py:82-110` 的 `BOUNDARY_POINTS` 只钉 **27** 个名字，漏掉 `emit_boundary_abi_source`（`:66`）。`EmitBoundary` 自身是 `row` 的 unit anchor（`:25-27`，`types.tsv:359`），`g_entry` 是模块私有静态（`:31`）。

裁定：**`EmitBoundary` 保持 `row` anchor 不动**（B3 不改 kind），28 条落三个 static-only companion（同单元、读 `g_entry`）：

| 宿主 | 方法数 | 成员（去掉 `emit_boundary_` 前缀） |
| --- | ---: | --- |
| `ct_EmitBoundaryCfg`（新，host） | **10** | `bind` `bind_units` `bind_io_mask` `set_path` `clear_builtins` `add_builtin` `no_write` `ntmp` `set_user_trim` `set_lir_body_hook` |
| `ct_EmitBoundaryPlan`（新，host） | **9** | `plan_reset` `plan_program` `plan_abi` `plan_map` `plan_model` `unit_needs_layer` `unit_dead_builtin` `inst_layout_owner` `abi_source` |
| `ct_EmitBoundaryRun`（新，host） | **9** | `program` `header` `map` `model` `unit` `unit_header` `last_error` `error_line` `error_col` |

10 + 9 + 9 = 28。同一 unit commit 必须：

1. 把 `check_emit_entry.py:82-110` 的 27 项拆成三组（10/9/8，`abi_source` 补进 `Plan` 组），并把 `:247-249` 的“`\b<name>\s*\(` 出现在文件里”改为“三宿主方法各自出现 + 文件内不再有 `emit_boundary_*` 自由定义”；
2. 保留 `:243-253` 的 `pub struct EmitBoundary`、`import emit::EntryWriter`、不得依赖 `build::Module` 三条边界断言；
3. 提交信息写明“27 → 28 条、`abi_source` 入 Plan 组、旧自由名删除”。

### 4.4 命名与边界通则

- companion 一律 `static`、0 字段、不持 `self`；状态留在既有宿主（`g_emit` / `g_entry` / `EntryWriter` 实例），不复制、不新增 `g_*`；
- 方法名去掉旧前缀（`ct_emit_` / `emit_boundary_` / `ee_`），同一宿主内不得重名；跨宿主可同名（如 `last_error`），调用点以宿主区分；
- 每个 companion 收尾 ≤12 方法（本裁定全部满足），因此不依赖 B1-6 的 cap 收敛工作流；
- 新宿主需要 `types.tsv` 行 + `module.toml types` 同步；`Emitter` / `EntryWriter` / `EmitBoundary` 三行 kind 不变。

## 5. B5 · `Symbols` / D-045（所有者 2026-12-10 改判：方法化）

> 2026-12-10 所有者改判：**不走 facade，`Symbols` 改类型方法化；1,058 处链式调用不改，扩 AST 的 method-on-temporary 规则**。本节取代早前“9 条 `sym_*` 保留 + `ct-free: facade` 类别”的建议；该建议不再作为落点。语言规则单独立卡 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) 与 [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)，**不夹带进 REF-3c**；O7.6 在 LANG-61 落地前保持冻结。

### 5.1 9 条 accessor → `Symbols` 实例方法

`symbols/Symbols.type.ct:1676-1684` 的 9 条 `sym_*` 全部改成 `impl Symbols` 的实例方法，方法名去掉 `sym_` 前缀、函数体仍是 `return &self-><table>`：

| 旧自由函数 | 新方法 | 返回 | 表字段 |
| --- | --- | --- | --- |
| `sym_scope(self)` | `s->scope()` | `struct Scope *` | `scope` |
| `sym_ctx(self)` | `s->ctx()` | `struct ParseCtx *` | `ctx` |
| `sym_types(self)` | `s->types()` | `struct TypeTable *` | `types` |
| `sym_bares(self)` | `s->bares()` | `struct BareTable *` | `bares` |
| `sym_aliases(self)` | `s->aliases()` | `struct AliasExport *` | `alias_export` |
| `sym_imports(self)` | `s->imports()` | `struct ImportAliasTable *` | `imports` |
| `sym_adt(self)` | `s->adt()` | `struct AdtTable *` | `adt` |
| `sym_fns(self)` | `s->fns()` | `struct FnRegistry *` | `fns` |
| `sym_cnames(self)` | `s->cnames()` | `struct CNameTable *` | `cnames` |

调用点保持 `sym_*(s)->...` 的链式写法（1,058 处，§5.6），解析到新方法后接收者变成**指针型临时量**；这要求 AST 放宽 `E-LOWER-001`，由 §5.6 与 LANG-61 承担。

### 5.2 `symbols_new`：删除，调用点改 `Symbols::new()`

`Symbols.h.ct:1632` 的 `symbols_new` 删除，调用点改为静态方法 `Symbols::new()`；`symbols_new` 不再出现在任何 facade 名单或例外表里。`Symbols::new` 计入 §5.5 的公开方法 10。

### 5.3 14 条表行 helper：内联进调用者

`fnparam_rows_at/push` … `struct_rows_at/push`（`Symbols.h.ct:598-694`，7 对共 14 条）只在本单元被调用，首参是 `row` 表指针，方法化会违反 REF-3b §6（`row` 不对象化）。裁定：**全部内联进调用者**，不引入表方法。

注意实测：并非每条只有 1 个调用点——`methparam_rows_at` 有 3 处（`:420/:428/:449`）、`field_rows_at` 有 3 处（`:576/:1092/:3111`）、`field_rows_push` 有 2 处（`:2602/:3152`）、`fnparam_rows_at` 有 2 处（`:1644/:3334`）；其余 10 条各 1 处。内联时把 3 行边界判断一并展开，保持每个调用点的 `!t || i < 0 || i >= t->nrows` 语义不变。

### 5.4 6 条 static helper：收进私有 `ct_SymRows`

`type_index_hash`（`:30`）、`sym_rows_ensure`（`:78` 声明 / `:1698` 定义）、`sym_free_char_rows`（`:3888`）、`sym_free_pset`（`:3896`）、`sym_free_fieldset`（`:3903`）、`impl_tparam`（`:4266`）都不满足“无状态 namespace”（前五个带表指针/行池）。裁定：收进同单元一个**私有、0 字段、static-only** 的 `ct_SymRows`（不 `pub`、不进 `types.tsv` 公开面、不占 `Symbols` 方法面）：

- `fn_rows_*` 内联后，`sym_rows_ensure` 由各调用点直接 `ct_SymRows::rows_ensure(...)`；
- `ct_SymRows` 6 条方法，≤12；`Symbols` 的公开方法面因此保持 §5.5 的 10，不被这 6 条挤占；
- 不新增模块级 `g_*`；`type_index_hash` 保持纯函数语义（同一输入同一桶）。

### 5.5 上限与例外

| 项 | 裁定 |
| --- | --- |
| `Symbols` 公开方法 | **10** = 9 accessor + `Symbols::new`，≤ `check_symbols_methods.py:28` 的 `CAP = 10`（也 ≤12） |
| `Symbols` 字段 / kind | 11 字段不动；`types.tsv:164` 的 `host` 不动 |
| 九条 record trait / 87 个基线方法 | 不动；`check_symbols_methods.py:184-200` 继续绿 |
| `type-level-exceptions.tsv` | 删除 `:15-24` 的 10 条 facade 例外（9 accessor + `symbols_new`），删后该文件无数据行，只留注释头 |
| `ct-free: facade` | **不新增**；`free_fn_check.py:40` 的 `CATEGORIES` 不加类别，`ct-free` 允许集合仍是 `ffi`/`entry`/`callback`/`test` |
| `module_check --externals --leaves Symbols` | 仍是 10（cap 10）：9 个方法 + `new` 的导出面，计数不变、名字变 |
| 表方法 | 不引入；14 条 helper 内联、6 条进 `ct_SymRows`，都不产生 `FnTable::` / `ScopeStack::` 方法 |

### 5.6 1,058 处链式调用：不改，改 AST 规则

`grep -rhoE "sym_(...)->"` 实测 **1,058** 处（含普通调用共 1,898）。方法化后这些调用点源码零改动，但接收者变成指针型临时量：`s->scope()->find_var(x)` 的 `s->scope()` 是 `struct Scope *` 临时值。AST 路径当前只在“语句起点 / 赋值起点”放行（`EmitWriters.h.ct:1862` 的文案：“a method call on a temporary is only allowed at the start of a statement or of an assignment”），链式取用会报 `E-LOWER-001`。

因此：

- 唯一出口是 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)：只放宽**指针型临时接收者**（pointer-valued temporary receiver）的方法调用，值型临时量仍拒；
- 1,058 处落局部绑定（“A 方案”）已被所有者否决；保留 facade 也已被否决；
- LANG-61 落地前 O7.6 不开窗，也不用 `ffi`/`facade` 例外顶上。

### 5.7 签字块

| 项 | 裁定 | 签字 |
| --- | --- | --- |
| B5 | 方法化 + AST receiver 规则扩展：9 条 accessor 成实例方法、`symbols_new` → `Symbols::new`、14 inline、6 private `ct_SymRows`、`Symbols` 10 公开方法、删 10 条 facade 例外、无 facade、1,058 处不改 | **所有者 D-045：2026-12-10 已裁（方法化方向）**；规则细节由 LANG-61 / D-064 收口 |

后果：B5 不再阻塞 O7.0 的收口；但 **O7.6 冻结（依赖 LANG-61）**——LANG-61 未落地前，`E-LOWER-001` 仍会拒绝 §5.1 的链式调用，O7.6 不得开窗。

## 6. B6–B12

### 6.1 B6 · O7.11 承接 23 条 `pure`

事实：33 条 `pure` 的分布为 `build/AmalgamWriter.h.ct` 16、`build/Module.h.ct` 3、`emit/EmitWriters.h.ct` 4、`emit/EntryWriter.h.ct` 10；前三个单元不在 1,425 baseline 内，O7.0–O7.10 的批次表也不含它们。

裁定：

- O7.11 必须存在且不可省，承接 23 条（16/3/4）；`pure=0` 的出口由 O7.5（`EntryWriter` 10 条）+ O7.11（23 条）共同达成；
- 23 条**不得**加到三个已超限类型上（`ct_AmalgamTrim` 15 字段/20 方法、`Module` 22 方法、`ct_Emit*` 26/15/14 方法）；按 §4.4 同一形态落 static-only namespace，每个 ≤12 方法。`AmalgamWriter` 的 16 条需拆两个宿主（建议 `ct_AmalgamText` ≤12 + `ct_AmalgamNorm` 承接余下），`Module` 3 条落 `ct_ModuleText`，`EmitWriters` 4 条落 `ct_EmitWriterText`；
- O7.11 不移动 1,425 这个数，只把 tagged `pure` 从 23 降到 0；提交不写进 `ct-free-baseline.tsv`。

### 6.2 B7 · fixture 结构更新口径

口径与计划 §2.1 一致，这里给出可执行的判定：

- **允许改**：`test/ref1/check_parse_entry.py`、`check_emit_entry.py`、`check_check_entry.py`、`check_symbols_methods.py` 的**形状断言**（名字是否存在、类型是否持有某会话、方法数上限）；
- **不允许改**：断言反映的语义（入口必须存在、公开面不得泄漏会话、`Module` 不得反向依赖 `emit`/`grammar`）、goldens 期望、诊断逐字；
- **同 commit**：fixture 与触发它的 unit 在同一个 commit；提交信息必须写“`<fixture>:<old shape> → <new shape>`”；
- 任何一批若只改源码不改 fixture 导致 ref1 红，按“未完成”处理，不得把 ref1 移出验收命令。

### 6.3 B8 · 递归规则与 12 单元

规则（写进计划 R3）：

- **同单元互递归 ⇒ 挂 `use` trait**，用 trait proto 承载前向声明（既有先例：`grammar/StmtCore.type.ct:115-117` 的 `map_fold_num`，实现于 `grammar/StmtSwitch.type.ct:174`，递归调用是 `self->map_fold_num(...)`）；
- **纯自递归 ⇒ 显式栈**（`Vec<int>` 逆序压栈；既有先例：`grammar/ExprClosure.type.ct:207-211` 的 `closure_walk`，已是 `Expr` 方法 + `Vec<int> todo`）；
- 两条都要求 DFS 顺序与输出逐字不变，goldens/seed 字节一致；每个 unit 卡写明本单元走哪条。

12 个活跃单元（审计 §4.3，逐条保留）：`OwnershipPlanner`、`TypeInfer`（O7.2）；`LowerTypes`、`LowerExpr`、`LowerStmt`、`CleanupPlanner`（O7.3）；`TModule`、`TGraph`（O7.4）；`LirPrint`、`EmitterQuery`、`EmitterMapText`（O7.5）；`Parser`（O7.7）。计划 R3 里的 `map_fold_num`/`closure_walk` 已解决，不再算风险项。

### 6.4 B9 · 单写者队列

`docs/planning/selfhost-writer-queue.md` 已重开并登记 O7.0–O7.11，陈旧 O2–O6 行已标“已交付”（计划 §2.4 B9、§11.1 记录）。本项无剩余动作，仅要求每批开工前确认窗口未被其他提交占用。

### 6.5 B10 · A2 按实测

- `type_level_check` 的“behaviour type(s)”来自 `types.tsv` 非 `row` 行数（HEAD = 79）；
- REF-3c 会新增 companion（B2 5 个、B4 8 个、B6 3 个），每个新 host/value 行都会让这个数增加；因此 **A2 不得写死 79 或 81**，只断言 `0 pinned type(s), 0 new free instance/factory`，数字按当批实测记录；
- 若按 B3 不升 kind，则不存在“79→81”这个变更；`81` 只在“只升 `LModule`+`TModule`”的假设下成立，而该假设已被 B3 否决；
- `tools/gates/type-level-baseline.tsv` 保持无数据行，`--write-baseline` 不接受新债。

### 6.6 B11 · seed 同 commit

`selfhost/check-seed.sh` 第 3/4 项要求 seed 重建 `selfhost/ct-ast/**` 与 `bootstrap/ct-ast` 字节一致并再做一轮 fixpoint。任何 selfhost 结构改动都会改内部 C 符号名与发射形态。因此：

- `bash selfhost/gen-seed.sh` 的产物与 `bootstrap/MANIFEST.sha256` 重钉**必须与 unit 同 commit**；
- 删除计划 §4.3 的“若 seed 单独提交”选项；
- 回退形态统一为 `git revert <unit-commit>`，一次回到源码 + seed + MANIFEST 一致的状态。

### 6.7 B12 · 需求锚点已恢复

`docs/planning/requirements-pool.md:814-828` 已有 `REQ-FREE-FN-ZERO-1`：`status = planned`、`owner` 含 REQ/ARCH/DEV/VERIFY/REV/EDITOR、`block` 引 B2/B3/B4/B5 与 B1/B6（`:825`）。本项关闭；计划只需保持指向该条目，不再重复写需求正文。

## 7. 签字矩阵

| 项 | 结论归属 | 可签角色 | 不可代签 |
| --- | --- | --- | --- |
| B1 计数机制 / 基线 | §1.2 B1-1/B1-2/B1-4/B1-5 | ARCH | — |
| B1 既有 22 条 + 12 的定位 | §1.2 B1-3/B1-6 | ARCH + REQ | — |
| B1 `check_type_caps`/`run.sh` 落地文本 | §1.2、§1.3 | **EDITOR**（技术结论由 ARCH 给） | — |
| B2 `ParseSupport` 落点 | §2 | ARCH | — |
| B3 kind 政策 | §3 | ARCH（D-050 记录） | — |
| B4 `Emitter`/`EntryWriter`/`EmitBoundary` | §4 | ARCH；fixture 文本 **EDITOR** | — |
| **B5 `Symbols`/D-045** | §5 | **所有者 D-045（2026-12-10 已裁：方法化 + AST 规则扩展）**；规则细节 LANG-61 / D-064 | ARCH/REQ/EDITOR 均不可代签 |
| B6 出口 `pure=0` | §6.1 | REQ | — |
| B7 fixture 口径 | §6.2 | EDITOR + ARCH | — |
| B8 递归规则 | §6.3 | ARCH | — |
| B9 队列 | §6.4 | REQ/ARCH | — |
| B10 A2 实测 | §6.5 | REQ | — |
| B11 seed | §6.6 | DEV/VERIFY | — |
| B12 需求锚点 | §6.7 | REQ（已完成） | — |

O7.0 的出口（二值）：上表全部有结论并写入计划；B5 已由所有者 2026-12-10 改判为方法化，其规则细节转入 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-064.md)，**不再阻塞 O7.0 收口**。O7.6 的开工条件是 LANG-61 落地，在此之前保持冻结；其余批次不受影响。

## 8. 复现命令

```console
# 当前门禁（HEAD 8d6a56490）
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 65 tagged exception(s))
$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
$ python3 test/ref1/check_type_caps.py
check_type_caps: FAIL: Stmt methods 15 > 12
$ python3 tools/module_check.py --limits --fields 12 --methods 12 2>&1 | grep -c 'FAIL:'
22

# 8 个 pin 类型的真实方法数（p85 口径）
$ python3 tools/p85_inventory.py --root . scan --json > /tmp/p85.json
$ python3 - <<'PY'
import json
from collections import Counter
d = json.load(open('/tmp/p85.json'))
m = Counter(f['owner'] for u in d['units'] for f in u['functions']
            if f['kind'] == 'method' and f.get('owner'))
for t in ('TokenStream','Lexer','Emitter','Memory','Expr','Stmt','Parser','ParseSupport'):
    print(t, m[t])
PY

# 字段数 + kind（module_check 口径，字段计数准确）
$ python3 - <<'PY'
import sys; sys.path.insert(0, 'tools')
import module_check as mc
by = {}
for t in mc.collect_types('.', mc.load_type_kinds('.')):
    by.setdefault(t['type'], t)
for n in ('Emitter','EntryWriter','ParseSupport','LModule','TModule'):
    print(n, by[n]['fields'], by[n]['kind'])
PY

# 非 row 超限类型数 / row+方法类型数
$ python3 - <<'PY'
import sys, json; sys.path.insert(0, 'tools')
import module_check as mc
from collections import Counter
kinds = {(r['module'], r['type']): r['kind'] for r in mc.load_types_tsv('.')}
d = json.load(open('/tmp/p85.json'))
m = Counter(f['owner'] for u in d['units'] for f in u['functions']
            if f['kind'] == 'method' and f.get('owner'))
def k(n):
    return next((kk for (mm, tt), kk in kinds.items() if tt == n), None)
by = {}
for t in mc.collect_types('.', mc.load_type_kinds('.')):
    by.setdefault(t['type'], t)
over = [n for n, t in by.items() if k(n) != 'row' and ((t['fields'] or 0) > 12 or m[n] > 12)]
rowm = [n for n, c in m.items() if k(n) == 'row' and c > 0]
print('non-row over-cap', len(over), 'row+methods', len(rowm))
PY
# non-row over-cap 31 row+methods 35

$ python3 test/docs/check-docs.py
check-docs: OK
```

## 9. 不做什么

- 不改 `selfhost/**`、不改 `test/**`、不提交（本文件是唯一产物）；
- 不把 `row` 记录改成假对象；不为凑数给 `row` 加方法；
- 不用 `ct-free: pure`/`factory` 做例外；`ct-free: facade` 不新增（B5 已改判方法化）；
- 不把 12 的既有超限债偷偷塞进 REF-3c 的出口；也不把 `check_type_caps` 降级成“仅记录”；
- 不在 LANG-61 落地前开 O7.6；不以 `ffi`/`facade` 例外代替方法化（所有者已否决）；
- 不改用户语法、C ABI、诊断文本/码、goldens 期望，不 bump、不打 tag。
