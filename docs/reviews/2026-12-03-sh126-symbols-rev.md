# SH-126 B3 Symbols 复核报告：四组窄入口 + trait 私有化（2026-12-03）

| 项 | 值 |
| --- | --- |
| 对象 | SH-126 **B3 Symbols**：`sym_type_*` / `sym_fn_*` / `sym_scope_*` / `sym_adt_*` 四组窄入口（各两段），以及 `SymbolOps` 私有化收尾 |
| 依据 | [SH-126 §10.6、§11–§15](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)；[Symbols 设计盘点](https://github.com/samxxu/ct-governance/blob/main/docs/design/sh126-b3-symbols-role-entries.md)；[OO/设计分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-oo-refactor-analysis.md)；[dogfooding 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md)；[p88 metrics](../../docs/history/p88_metrics.md) |
| 工作树 | `/Users/samxx/dsh-ws/ct-lang/.temp/wt-sh126symrev`，分支 `issue/sh126symrev`，HEAD `0f8e7125` |
| 基线 | `89cec10e`（B3 Symbols 开工前，HEAD 祖先）；`89cec10e..HEAD` 共 39 个提交；代码树与 `issue/sh126sym2` 的 `212560b2` 相同（差异仅文档） |
| 席位 | REV（只读复核；未改源码/版本/issue；未 push、未 tag；只新增本报告） |
| 环境 | macOS 27.2.0 / arm64；Apple clang 21.0.0；Python 3.15.2；`ct-ast v1.2.4` |
| 结论 | **实现与门禁通过（verified）；记录层 O1–O2 未过（须修，不改变代码结论）；O3 已披露偏差；B4 未覆盖** |

> 本报告只陈述复核证据与结论，不修改被测对象。版本仍 **1.2.4**；HEAD 无 tag，`origin/main...HEAD` = `0 184`（未 push）。**B4（Expr / Lower / EmitExpr）未开工，不在本报告范围**（§8）。

## 1 判据对照

| ID | 判据 | 结论 | 证据 |
| --- | --- | --- | --- |
| A1 | 四组窄入口齐全：87 个 `SymbolOps` 方法各归一组，入口只在 `Symbols.h.ct`，入口体只转发 | **通过** | §2、§3；`sym_layout --check` → `4 group(s) narrowed (adt, fn, scope, type); 0 direct call site(s) remaining; pending: none`；分组 19+11+30+27 = 87，无重复/遗漏 |
| A2 | 调用面 1,449 调用点 / 41 单元（type 62/15、fn 200/21、scope 500/25、adt 687/33） | **通过（口径注记）** | §3.1；按设计 §3 的字面口径精确复现 1,449/41；其中 1 处是 `Emitter.h.ct` 注释，代码级为 1,448/40（O2） |
| A3 | `SymbolOps` 私有化；消费者无 `use SymbolOps`；跨单元方法面确实收回 | **通过** | §3.2；`trait SymbolOps`（无 `pub`），`pub trait TypeAliasOps` 保留；全仓唯一 `use SymbolOps` 是 `Symbols.h.ct` 自身 mixin；生成头不再导出 `SymbolOps` vtable |
| A4 | 红证 9/9 可复现（baseline、命令、退出码、原始输出） | **通过（内容）** | §5；9 个片逐一用当时工具对当时树复跑，findings 数 100/16/221/7/560/13/741/7/1 与 issue 完全一致，均 exit 1 |
| A5 | 红/绿父子：`impl^ == red`，红提交只含测试/工具 | **通过** | §5.2；9/9 直接父子；红提交路径仅 `tools/sym_layout_check.py`（type① 另含 `selfhost/check-ast.sh` 挂点），0 源码 |
| A6 | J1：1,254 用户语料生成 C 逐字节；函数体不丢不增 | **通过** | §4.1；`compared 1254 identical 1254 differences 0`（退出码/stderr/`-o` C 三者比）；102 个方法中仅 17 个 S10 目标体变化，无方法增删 |
| A7 | S10：四个共享机制替代重复实现，行为等价 | **通过** | §4.2；`sym_rows_ensure`（5 增长器）、`sym_fn_param_row`（3 读取器）、`sym_scope_var_row`（6 读取器）、`sym_adt_recv_key`（3 派发读取器）逐项对照基线 |
| A8 | `sym_layout_check` 口径修正：`fail`/`last_error` 只认符号表接收者；20 负例 | **通过** | §6.1；旧口径 1,194 条误报（含 `self->fail` 203、`self->sup->fail` 978、`mem->last_error` 3）→ 新口径 0；20/20 负例红 + 干净副本绿 |
| A9 | 门禁：check-all 9、check-ast 1,828、warnings 649、seed 89/91、goldens 25/25、p88 110615、limits/unit-name/layering、g1/g6/g8 | **通过** | §6.2–§6.3；逐项末行见下 |
| A10 | 版本 1.2.4；未 push/tag；未手改 bootstrap | **通过** | §6.4；`CTC_VERSION "1.2.4"`；`check-seed` 两轮逐字节 + hand-edit 负例红 |
| A11 | B4 不半搬、不越批 | **通过（范围）** | B4 未开工，issue §15.3 已登记；本报告不评 B4 |

## 2 提交链与结构

### 2.1 两段链（复核分支 SHA）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| type ① 窄入口 | `38ccd83a` | `1d0f8bae` | `f33e8b6b` | `1e53acc5` |
| type ② S10 行块 | `16028134` | `8623fbd2` | `a304366c` | `6fbc898c` |
| fn ① 窄入口 | `68c7db63` | `02c5c572` | `ea0e7070`（两段合并） | `9711e520`（两段合并） |
| fn ② S10 参数行 | `8eeb109b` | `89588e81` | 同上 | 同上 |
| scope ① 窄入口 | `ad65256e` | `eb0a6739` | `0665a0f5` | `236036df` |
| scope ② S10 行查找 | `0116a510` | `84baf520` | `7cbbfac5` | `a74c0285` |
| adt ① 窄入口 | `c015dd78` | `697a085c` | `8fd9c0b4` | `ee0ac79d` |
| adt ② S10 接收者 | `61334148` | `08463dcc` | `664cec9d` | `6f55a49b` |
| 收尾（trait 私有化） | `bda9d14a` | `c39b49b1` | `7ff1226a` | `e54ea01a` |

### 2.2 两段内容与边界

- **段①**：`Symbols.h.ct` 加 `pub` 原型 + 转发定义；把本组直接调用点改为 `frontend::sym::sym_<组>_*(receiver, ...)`；`ParseSupport` 的 facade 只换体内转发，`sup->...` 调用点不动。原方法体保留为唯一实现。
- **段②**：只做本组“一个机制替代多份拷贝”的 S10，不改用户可见行为（§4.2）。
- 入口落点唯一：`Symbols.h.ct`；消费者只 import 既有单元，无新增 import/环。`p85_inventory.py cycles` = `cycles: 0`。

### 2.3 复核链与原链的等价性

`89cec10e..HEAD`（39 个提交）与 `issue/sh126sym2` 的 `89cec10e..212560b2`（39 个提交）逐对比较：**39/39 subject 相同、`git patch-id --stable` 相同**。`git diff 212560b2 HEAD` 仅两份文档（本批 issue/设计），代码树相同。故 issue §11–§15 引用的原链 SHA 可作为内容证据，但**不是复核分支的祖先**（§5.3 / O1）。

## 3 四组与调用面

### 3.1 分组与 1,449/41 复算

在基线 `89cec10e` 上按设计 §3 的字面口径（`selfhost/ct-ast/**/*.ct` 中 `sym->method(`，含 `self->sym->`/`csym->`，排除 `Symbols.h.ct` 自身，raw 文本）复算：

| 组 | 方法数 | 直接调用点 | 单元 |
| --- | ---: | ---: | ---: |
| `sym_type_*` | 19 | 62 | 15 |
| `sym_fn_*` | 11 | 200 | 21 |
| `sym_scope_*` | 30 | 500 | 25 |
| `sym_adt_*` | 27 | 687 | 33 |
| **合计** | **87** | **1,449** | **41** |

`ParseSupport` 的 26 个 facade 方法（`find_var`、`fn_at`、`struct_at`、`resolve_type` 等）在单元内转发，`sup->m(...)` 调用点保留，与设计 §3 一致。

**口径注记（O2）**：1,449 中 `backend/emit/Emitter.h.ct:1142` 是注释 `/* One prototype line for self->sym->fn_at(i). */`，不是真实调用；去掉后代码级为 **1,448 调用点 / 40 单元**（fn 组 199/20）。diff 实际改写的消费者单元恰好 40 个；`Emitter.h.ct` 未改代码。该注记不改变“0 剩余直接调用”的结论。

### 3.2 trait 私有化与跨单元收回

- `Symbols.h.ct` 中 `trait SymbolOps` 无 `pub`；`pub trait TypeAliasOps` 保留（B3 明确不动 10 个方法）。
- 全仓 `use SymbolOps` 只出现在 `Symbols.h.ct` 的 `} use SymbolOps, TypeAliasOps;`，消费者无可删除项。
- 生成 C（`/tmp/ct-head build --emit-c`）：`Symbols.h` 只有前向 `const struct frontend_sym_SymbolOps_vtbl *__frontend_sym_symbolops_vptr;`，vtable 定义与 87 个 `static` thunk 只在 `Symbols.c`；`TypeAliasOps` 仍有 `extern` vtable。跨单元再写 `sym->find_var(...)` 会在 C 编译期失败，说明收回的是方法面而非源码拼写。
- 最终树残留的 `sym->` 调用仅三类：18 处 `TypeAliasOps`（设计排除）、3 处 `Symbols.h.ct` 内 `ct_adt_from_type` 对自身方法的调用（同单元合法）、1 处 Emitter 注释。**四组 87 个方法的跨单元直接调用为 0。**

## 4 J1 与 S10

### 4.1 J1：1,254 用户语料逐字节

用基线 `89cec10e` 的 seed 构 `/tmp/ct-base`，HEAD seed 构 `/tmp/ct-head`（均 `ct-ast v1.2.4`），对 `test/cases + test/ast + examples + lib` 的 **1,254** 个 `.ct` 逐文件比退出码、stderr、`-o` 生成 C：

```console
$ python3 /tmp/sh126_cmp.py
files 1254
compared 1254 identical 1254 differences 0
```

辅证：`check-goldens-ast: 25/25`；`self-compile (fixpoint: 2 rounds byte-identical)`。

**函数体账**（`p85_inventory` 对照基线/HEAD 的 `Symbols.h.ct`）：102 个方法，无增删；仅 **17** 个体变化，全部是 S10 目标：

```text
ensure_type/bare/alias/type_alias/global_type_alias_capacity   (5)
fn_ptype / fn_pdim / fn_pann                                    (3)
is_const_name / var_cname / var_cname_text / var_ambiguous /
var_type / var_type_text                                        (6)
method_trait / method_trait_text / method_trait_amb_text        (3)
```

87 个入口体由工具逐条核对为 `return self-><method>(args);`（void 为 `self-><method>(args);`），未复制实现。

### 4.2 S10 机制与等价性

| 机制 | 替代 | 等价性核对 |
| --- | --- | --- |
| `sym_rows_ensure` | 五个 `ensure_*_capacity` | 与基线五段逐行同构：`need <= cap` 直接返回；初始容量/倍增/`CAP_LIMIT` 钳制；`need > cap` 与 `realloc` 失败均返回 -1，调用方保留原 OOM 消息；从旧 `*cap` 起 `memset` 零初始化，成功后才写回 |
| `sym_fn_param_row` | `fn_ptype`/`fn_pdim`/`fn_pann` | `fn_at` 缺失/`pset` 为空均回零行；三个读取器仍分别回答 `""`/`""`/`0`；`rows.at(k)` 语义不变 |
| `sym_scope_var_row` | 六个变量行读取器 | `find_var` < 0 返回空指针；`is_const_name`/`var_ambiguous` 仍回答 0，`var_cname`/`var_type` 仍 -1，text 版本仍空指针；`snprintf` 截断判定不变 |
| `sym_adt_recv_key` | 三个 trait 派发读取器 | 去 `struct ` 前缀、跳前导空格、去尾部空格/`*`、`ct_intern_len` 逐行相同；OOM 时 `method_trait` 仍 `fail("out of memory")`，text 版本仍空指针 |

保留 C 形态的理由（复核认可）：`add_alias`/`add_bare_type` 线性去重（顺序决定先到先得）、`tindex` 开放寻址（查询加速结构）、`resolve_type` 与 `resolve_type_text` 双形态（ambiguous bare export 的诊断不同）。这些均有设计 §6.2/issue §11.3 明文。

## 5 红证与 T-7

### 5.1 9/9 首跑复现

用各片红提交时的 `tools/sym_layout_check.py` 对相应 baseline 树复跑（`--root` 指向 `git archive` 解出的基线），退出码均为 1，findings 数与 issue 完全一致：

| 片 | baseline（issue） | 复跑末行 | issue |
| --- | --- | --- | --- |
| type ① | `89cec10e` | `sym_layout: FAIL (100 finding(s))` | 100 |
| type ② | `edc0edba` | `sym_layout: FAIL (16 finding(s))` | 16 |
| fn ① | `8c08fe76` | `sym_layout: FAIL (221 finding(s))` | 221 |
| fn ② | `1e25d7c4` | `sym_layout: FAIL (7 finding(s))` | 7 |
| scope ① | `50d6de9b` | `sym_layout: FAIL (560 finding(s))` | 560 |
| scope ② | `40d6be02` | `sym_layout: FAIL (13 finding(s))` | 13 |
| adt ① | `9343f2cb` | `sym_layout: FAIL (741 finding(s))` | 741 |
| adt ② | `5cbd343b` | `sym_layout: FAIL (7 finding(s))` | 7 |
| 收尾 | `c5c48e2b` | `SymbolOps must be unit-internal ...; FAIL (1 finding(s))` | 1 |

### 5.2 父子与红提交范围

- 9/9 `impl^ == red`；红提交路径仅 `tools/sym_layout_check.py`（type① 另含 `selfhost/check-ast.sh`），无 `selfhost/ct-ast` 源码；绿提交才改 `Symbols.h.ct`/消费者。
- 每片 seed/p88 提交只动 `bootstrap/`、`docs/history/p88_metrics.md`；seed 由 `gen-seed.sh` 生成，`check-seed` 的 hand-edit 负例证明未手改。

### 5.3 记录层：baseline 溯源（O1）

issue 的 9 个 baseline 中 **7 个不是复核分支 HEAD 的祖先**（`edc0edba`、`8c08fe76`、`1e25d7c4`、`40d6be02`、`9343f2cb`、`5cbd343b`、`c5c48e2b`）；另 2 个（`89cec10e`、`50d6de9b`）是祖先。它们都来自 `issue/sh126sym2` 原链。复核分支的等价提交逐对代码树为空（`git diff --stat A B -- selfhost bootstrap tools` = 空）：

```text
edc0edba -> cbaef9e7     8c08fe76 -> 12d1a02e     1e25d7c4 -> 02c5c572
40d6be02 -> 236036df     9343f2cb -> a74c0285     5cbd343b -> ee0ac79d
c5c48e2b -> 6f55a49b     89cec10e / 50d6de9b 本身在复核链
```

type① 的 baseline `89cec10e` 在原链也不是红提交 `4ac64495` 的直接父（中间夹 docs `ab18ae69`）；复核链对应直接父为 `56a7f191`，代码树与 `89cec10e` 相同。严格按 T-7「baseline 必须是 test 提交的父提交」，该条应注记为“祖父（docs 间隔）”。其余 8 条在原链/复核链均为直接父（或其代码树等价提交）。

## 6 门禁与版本

### 6.1 `sym_layout_check` 口径修正与负例

`AMBIGUOUS = {"fail", "last_error"}`，只有接收者为 `sym`/`csym`/`*->sym`/`symbols_get()` 才算直接调用；其余 85 个方法名仍按任意接收者判红。独立探针（在临时副本的 `ExprCallCheck.h.ct` 末尾追加）：

- `sym->fail(`、`sym->last_error(`、`symbols_get()->fail(` → 判红 3 条；
- `sup->fail(`、`mem->last_error(`、`e->fail(` → 不判红。

旧口径（`AMBIGUOUS = {}`）对当前树产生 **1,194** 条 finding：`self->sup->fail` 978、`self->fail` 203、`sup->fail` 另 2、`mem->last_error` 3、`e->fail` 5、`mem->fail` 2、`sup->last_error` 1；新口径 **0**，与 issue §13.2 的 203/978/3 复算一致。

`--selftest`：**20 个负例全红 + 干净副本绿**，覆盖删入口/错路由/重复入口/直接调用回插/删原型/入口复制到别的单元/三组入口缺失与回插/四组 S10 helper 缺失与内联/trait 仍 public。

### 6.2 `check-all` 9 门（本机 macOS arm64，`TMPDIR=/tmp/ct-sh126rev`）

```console
test/run: 4 passed, 0 failed                                  # gate 1
== summary: 165 passed, 0 failed ==                            # gate 7 package
== summary: 1828 passed, 0 failed, 6 skipped ==                # gate 8 check-ast
check-warnings: 649 ok, 0 failed                               # gate 9
check-semantics: OK (24 assertions)                            # gate 10
check-docs: OK (... v1.2.4, 9 hard gates, ...)                 # gate 11
check-goldens-ast: 25/25                                       # gate 12
check-seed: OK (89 .c + 91 .h, two rebuild rounds byte-identical, hand-edit negative red)  # gate 13
security probes: 10 PASS, 0 EXPECTED-FAIL                      # gate 14
check-all: OK (9 hard gates green)
```

gate 8 内专项：`SH-126 Symbols narrow entries (sym_layout: 4 group(s) narrowed ... 0 direct call site(s) remaining)`、`self-compile (fixpoint: 2 rounds byte-identical)`、`SH-126 CcCommand stdout (6 passed, 0 failed)` 均 ok。

### 6.3 独立门禁

| 命令 | 末行 |
| --- | --- |
| `python3 tools/limits_sync.py --check` | `limits_sync: 52 caps, 120 mirrors, 0 drift` |
| `python3 tools/layering_check.py --check` | `layering: ... backend->frontend 178 import line(s) (budget 178); layering: OK` |
| `bash selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16` | `unit-name lint: every .h.ct unit has one main type` |
| `bash test/ast/p88_metrics.sh /tmp/ct-head` | `p88metrics: emitted C 48223 -> 110615`；`p88metrics: 9 passed, 0 failed` |
| `bash tools/check.sh g1` | `g1: OK (phase IDs all v<M>-PH-<n>, window W2; 77 card(s), 77 ledger row(s))` |
| `bash tools/check.sh g6` | `g6: OK (400 issues; open=16 verified=365 rejected=13 deferred=3 superseded=3)` |
| `bash tools/check.sh g8` | `g8: OK (PN-2 version coherence; 9 legacy offsets)` |
| `bash tools/check.sh g9` | `g9: OK (spec 1.18.0, sha256 27a6456db1b1…, in-repo full copy)` |
| `bash selfhost/check-dist-install.sh` | `exit 77`（skip：无 `dist/ct-linux-x64.tar.gz`） |

### 6.4 版本与工作树

- `selfhost/ct-ast/main.ct:57` `#define CTC_VERSION "1.2.4"`；`/tmp/ct-head -v` = `ct-ast v1.2.4`。
- `docs/history/p88_metrics.md` 头部 `emitted_after=110615`，与 p88 探针同批一致。
- HEAD 无 tag；`git rev-list --left-right --count origin/main...HEAD` = `0 184`（未 push）。
- `git status --porcelain` 仅本报告（复核开始时为干净树）。

## 7 未过项与观察

| # | 级别 | 观察 | 影响 / 建议 |
| --- | --- | --- | --- |
| **O1** | **记录必改** | issue §11–§15 与红提交正文的 baseline/红 SHA 来自 `issue/sh126sym2` 原链；复核分支上 **7/9 baseline 非祖先**；type① 的 baseline 是“祖父（docs 间隔）” | 内容证据成立（39/39 patch-id 相同、9/9 findings 复现、代码树等价）；按 T-7 字面应在合入/签字前把 issue SHA 表与 `baseline:` 换成复核链 SHA，或附 §5.3 映射 |
| **O2** | **记录** | 1,449/41 是 raw 文本口径，含 `Emitter.h.ct:1142` 的 1 处注释；代码级为 1,448/40（fn 200/21 → 199/20） | 棘轮与 0 剩余结论不受影响；建议 issue/设计把口径写成“代码调用点”，或注明“含 1 处注释” |
| O3 | 已披露偏差 | fn 组两段 seed/p88 合并（`ea0e7070`/`9711e520`），设计要求每段独立；issue §12.1 已披露并请 REV 判 | 单独 revert fn② 实现后 seed/p88 需重生成；最终门禁与红证不受影响。是否补拆由 REQ/DEV 定 |
| O4 | 环境 | `g0` 块体逐字因 `sync-agents.sh` 不在场 skip（块头 1.18.0 已认）；`check-dist-install` 在 macOS exit 77；未在 Linux x64 跑安装冒烟 | 与 B3 Symbols 无关；跨平台安装链未验 |
| O5 | 范围 | `TypeAliasOps` 10 个方法仍 `pub`、调用点仍 `sym->find_type_alias(...)` 等 | 设计 §2 第 5 条明确 B3 不动；不是遗漏，不在本批判据内 |

## 8 未覆盖与边界

1. **B4 未覆盖**：`Expr` 大函数（`TokenStream` + 优先级表）、`Lower` 拆 5 单元、`EmitExpr` 抽 `OwnershipPlanner` 均未开工（issue §15.3）；本报告不评其设计或实现。
2. 未在 Linux x64 验证 `check-dist-install`（本机 exit 77）；未做跨平台 C 编译器差异验证。
3. 未逐条审计 `check-ast` 的 1,828 条断言；只复核门禁结果、SH-126 Symbols 专项、1,254 语料逐字节、p88、seed、goldens 与红证复现。
4. 未做压力/模糊测试；行为边界以 1,254 语料、25 goldens、seed 两轮、fixpoint 与 `check-all` 为准。
5. 未在 `issue/sh126sym2` 原链上重新 checkout 全量跑门禁；等价性由 39/39 patch-id、代码树 diff 与 9/9 红证复跑证明。
6. `TypeAliasOps` 的 10 个方法与 `ParseSupport` 的 26 个 facade 只核对“未扩围/未破坏”，未逐个重写验证。

## 9 结论

**`REV: 实现与门禁通过（verified）；记录层 O1–O2 未过（须修）；O3 已披露；B4 未覆盖。`**

独立复现：四组 87 方法 / 1,449 调用点 / 41 单元（代码级 1,448/40，O2）、87 入口纯转发、`SymbolOps` 私有化、9/9 红证 findings 数（100/16/221/7/560/13/741/7/1）、9/9 `impl^ == red`、1,254 语料生成 C 逐字节 0 差异、102 方法仅 17 个 S10 体变化、`sym_layout` 20 负例、`check-all` 9 门、`check-ast` 1,828/0/6、warnings 649/0、goldens 25/25、seed 89/91 两轮、p88 110,615（9/0）、limits 52/120/0、layering 178/178、unit-name、`g1`/`g6`/`g8`/`g9` 均通过；`CTC_VERSION` 仍 1.2.4，未 tag/push。**实现层未发现回归或未过项；O1/O2 为记录层，合入/签字前应刷新。**
