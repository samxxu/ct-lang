# REF-3c · unit 级自由函数收口计划

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3c`（REF-3 的 unit 级收口；无 phase 号、不 bump、不打 tag） |
| 状态 | **计划（2026-12-10）；O7.0 裁定已签（[D-067](../decisions/D-067.md)）；工具/口径/壳登记已落地（[O7.0 落地记录](ref3c-o70-landing.md)）；O7.1 已交付（2026-12-10）：`method_count` 读固有 impl、178 条 → 0、1,425 → 1,247（[O7.1 落地记录](ref3c-o71-landing.md)）；O7.2 已交付（2026-12-10）：137 条 → 0、1,247 → 1,110（[O7.2 落地记录](ref3c-o72-landing.md)）；O7.3 已交付（2026-12-10）：236 条 → 0、1,110 → 874（[O7.3 落地记录](ref3c-o73-landing.md)）；O7.4 已交付（2026-12-10）：116 条 → 0、874 → 758（[O7.4 落地记录](ref3c-o74-landing.md)）；O7.5 已交付（2026-12-10）：150 条 → 0、758 → 608（[O7.5 落地记录](ref3c-o75-landing.md)）；O7.6 已交付（2026-12-10）：134 条 → 0、608 → 474（[O7.6 落地记录](ref3c-o76-landing.md)）；O7.7 已交付（2026-12-11）：197 条 → 0、474 → 277（[O7.7 落地记录](ref3c-o77-landing.md)）；**O7.8–O7.11 已交付（2026-12-11）：277 → 0、`pure` 26 → 0、baseline 只剩注释头**（[O7.8–O7.11 落地记录](ref3c-o78-o711-landing.md)）** |
| 性质 | selfhost 结构重构；不改语言特性、C ABI、诊断、用户可见行为 |
| 基线 | `v1.6.0` 线；审计时 HEAD `64873bb76`（`v1.6.0-6-g64873bb76`）；`ct-free-baseline.tsv` 头 `# baseline: d31b11ef9` |
| 依据 | [REF-3](ref3-oo-unitization.md) · [REF-3b](ref3b-type-level-oo.md) · [类型级审计](../reviews/2026-12-09-selfhost-type-oo-audit.md) · [开工前阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) · [SH-152](../../issues/selfhost/sh152-type-level-oo-gate.md) |
| 目标 | 95 个基线单元 / 1,425 条未标自由函数 → **0**；tagged 只保留 `ffi`/`entry`/`callback`/`test`，且 `pure` → **0**（`bed998899` 实测 38 条：O7.3 1 + O7.5 11 + O7.11 26，见 [O7.0 落地记录](ref3c-o70-landing.md) §3） |
| 不在范围 | 用户语法、C ABI、诊断码、发布版本、tag；`row` 数据记录不改成假对象 |

## 1. 问题与账目

### 1.1 现状（2026-12-10 实测）

```console
$ python3 tools/gates/free_fn_check.py --root . --ratchet
free_fn_check: OK (98 unit(s), 1425 legacy free function(s), 72 tagged exception(s))

$ python3 tools/gates/type_level_check.py --root .
type_level_check: OK (79 behaviour type(s), 0 pinned type(s), 0 new free instance/factory)
```

> 审计时点（`64873bb76`）的 tagged 是 65；`bed998899`（`v1.7.0` 后）实测 72：`pure` 38、`callback` 14、`ffi` 13、`entry` 7。多出的 5 条 `pure`（`EmitWriters` +3、`LirPrint` 1、`LowerExpr` 1）与 2 条 `LirPrint` `entry` 是 THREAD-1 T3 / `v1.7.0` 之后新增的；1,425 未变。归属修正在 [O7.0 落地记录](ref3c-o70-landing.md) §3。

两条门禁同时绿，但含义不同：

- `type_level_check` 绿表示 **79 个行为类型**没有同模块自由实例/自由工厂；
- `free_fn_check` 绿表示 **没有新增未标自由函数**，不表示存量已经归零；
- 类型级 0 pin 也不等于零例外：`tools/gates/type-level-exceptions.tsv` 仍有 10 条 `ffi` 例外（D-045 的 `Symbols` facade）。B5 已改判方法化，这 10 条在 O7.6 删除（§2.4 B5）。

### 1.2 为什么 unit 级 1,425 条没有做

不是“做了一半停住”，而是 **unit 级归零从未被写成完成判据**：

1. **O0–O6 按子系统分批，验收是“下降 + 不涨”，不是“清零”。** 每阶段报告记录的是自由函数下降（2,530 → 1,906 → … → 1,425），没有一条把 `untagged = 0` 作为阶段出口。
2. **O6 是 REF-3 的最后一个 O，没有 O7。** O6 S1/S2/S3 收口后 REF-3 标“O0–O6 已交付”，剩余未触达的 unit 不在任何阶段的交付清单里。
3. **`ct-free-baseline.tsv` 是逐 unit 的存量棘轮。** `free_fn_check` 只比较 `current <= pin`；`--write-baseline` 只允许缩、不允许涨，但没有“必须缩到 0”的判据。于是 1,425 条可以长期合法存在。
4. **计数棘轮有已知盲区。** O0-b §6.4 已写明：同数替换（删一个、加一个未标）在计数口径下抓不到；ratchet 防涨，不防原地不动。
5. **REF-3b 把验收轴切到类型级。** 它只要求 79 个 `host`/`session`/`value` 类型有方法、无同模块自由实例/工厂；`row` 类型不要求方法。这 1,425 条大多是对 `row` 记录和 namespace helper 的操作，所以类型级绿与 unit 级 1,425 并存并不矛盾。
6. **结果：`free_fn_check` 绿只证明“没有新增”，不证明“已经归零”。** REF-3c 补的是这个判据，而不是重开 REF-3/REF-3b 的历史结论。

### 1.3 类型级与 unit 级的口径区别

| 维度 | unit 级 `free_fn_check` | 类型级 `type_level_check` |
| --- | --- | --- |
| 计数对象 | `selfhost/ct-ast/**/*.h.ct` 与 `main.ct` 顶层、不在 `impl` 内的函数 | 79 个 `host`/`session`/`value` 类型的同模块自由实例/工厂 |
| 判定 | 每个 unit 的未标数 ≤ baseline pin；新增函数必须有 tag 或改成方法 | `free_instance(T) == 0`、`free_factory(T) == 0`、`methods(T) > 0` |
| 例外 | `ct-free:` 标签 + baseline pin | `(path,function)` 例外；`main.ct` 与 `.m.ct` 结构性豁免；生成的 `<base>.abi.c` 不是 Ct 单元 |
| 当前目标 | 只防涨，**未定义 0** | 0 pin；79/0/0 |
| 盲区 | `row` 记录上的自由函数、namespace helper 都计入 | `row` 类型不要求方法；跨模块 receiver 不计入 |
| 关系 | unit 级绿推不出类型级绿（REF-3b 已证） | 类型级绿也推不出 unit 级 0（本计划要补的缺口） |

### 1.4 账目核对

| 项 | 数 | 来源 / 说明 |
| --- | ---: | --- |
| 全树自由函数 | 1,490 | 98 个含自由函数的 unit（`p85_inventory` 口径） |
| 未标自由函数 | 1,425 | 95 个 baseline 单元，`ct-free-baseline.tsv` 求和 |
| 已标自由函数 | 65 | `free_fn_check` 口径：`pure` 33、`callback` 14、`ffi` 13、`entry` 5、`factory` 0 |
| baseline 单元 | 95 | 有未标自由函数的 unit |
| tagged-only 单元 | 3 | `build/AmalgamWriter.h.ct` 29、`emit/EmitWriters.h.ct` 19、`build/Module.h.ct` 6，共 54 条 |
| baseline 单元内的 tagged | 11 | `emit/EntryWriter.h.ct` 10、`grammar/Parser.h.ct` 1 |
| 类型级行为类型 | 79 / 0 / 10 | 79 个行为类型、0 个 pinned、10 条 `ffi` 例外 |

> 98 与 95 的差不是矛盾：98 是“有自由函数的 unit 数”，95 是“有**未标**自由函数的 unit 数”。3 个 tagged-only 单元的 54 条全已打标，不进 baseline。

### 1.5 子系统分布

| subsystem | 未标数 | 单元数 |
| --- | ---: | ---: |
| `semantics` | 289 | 10 |
| `grammar` | 287 | 29 |
| `lir` | 275 | 9 |
| `emit` | 122 | 9 |
| `pkg` | 103 | 7 |
| `build` | 81 | 7 |
| `tir` | 77 | 4 |
| `symbols` | 53 | 2 |
| `source` | 43 | 6 |
| `diag` | 38 | 2 |
| `program` | 23 | 3 |
| `ast` | 15 | 3 |
| `cli` | 15 | 2 |
| `main.ct` | 3 | 1 |
| `lex` | 1 | 1 |
| **合计** | **1,425** | **95** |

## 2. 范围与完成判据

### 2.0 开工判定（2026-12-10 审计后）

> 依据：[开工前阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) §0（结论）、§8（阻塞表）、§9（每批 go/no-go）、§11（阻塞清单）。

**本计划不再按“确认口径即可开工”处理。** 审计认定：账目与批次串行成立，但类型上限口径、kind 升级、D-045、`pure` 覆盖、ref1 结构 fixture 五处会在开工后卡死。判定如下：

| 批次 | 判定 | 依据 |
| --- | --- | --- |
| O7.0 | **工具/口径/壳登记已落地；源码壳本批不做** | D-067 裁定 B1–B4、B6–B12；B1/B7/B10 工具与 121 方法壳登记已落地（[O7.0 落地记录](ref3c-o70-landing.md)）；companion 源码壳被 `module_check --types` 空壳判据挡住，归 O7.1/O7.5 unit commit |
| O7.1 | **已交付（2026-12-10）** | 178 条 → 0；`method_count` 修好；6 个 ParseSupport companion、5 个 ParseUnit、5 个 ParseBoundary、1 个 ParseEntry + 47 条 C callback；[落地记录](ref3c-o71-landing.md) |
| O7.2 | **已交付（2026-12-10）** | 104 + 33 → 0；`ct_OwnPlanner` 宿主对象（持 `ct_OwnHost *` 与状态）+ `ct_TypeInfer` 子对象（持 `TypeCheck *`）；递归各进一个 trait impl；[落地记录](ref3c-o72-landing.md) |
| O7.3 | **已交付（2026-12-10）** | 236 条 → 0；`LowerSession` 收 153 条 session-first 方法 + 6 条表构造静态，4 个递归簇各进一个 trait impl，10 个 `ct_` companion；`pure` 38 → 37（本批 1 条）；[落地记录](ref3c-o73-landing.md) |
| O7.4 | **已交付（2026-12-10）** | 116 条 → 0；`TModule`/`LModule` 保持 `row`，`get`/`plan`/`reset` + 11 个 companion；`TGraph`/`Verifier` 薄方法面，`TBuilder` 5 条落 `ct_TirEntry`；[落地记录](ref3c-o74-landing.md) |
| O7.5 | **已交付（2026-12-10）** | 150 条 → 0；`ct_LirPrinter` + 5 个 `<=12` 子对象，`ct_EmitBind`/`Cfg`/`Run`、`ct_EntryText`/`Map`、3 个 `ct_EmitBoundary*`；`pure` 37 → 26、`entry` 7 → 5；[落地记录](ref3c-o75-landing.md) |
| O7.6 | **已交付（2026-12-10）** | 134 条 → 0、608 → 474；`Symbols` 10 个公开方法（9 accessor + `new`），14 条行 helper 内联、6 条进 `ct_SymRows`；`Diag` 4 个 <=12 companion + `FILE *` callback；source/SymbolsTypeText/DiagRegistry 静态 namespace，4 个变参入口保留 `ffi`；[落地记录](ref3c-o76-landing.md) |
| O7.7 | **已交付（2026-12-11）** | 197 条 → 0、474 → 277；27 个 unit 的静态 namespace / 单例 accessor / B8 递归（Parser 显式栈、ExprTypes trait proto）；[落地记录](ref3c-o77-landing.md) |
| O7.8 | **带条件** | 单元多为 `row`；同 commit 更新 `check_check_entry` |
| O7.9 | **可开工** | pkg 7 单元全 `row`；`ct_pkg_*` 保留 `ffi` |
| O7.10 | **带条件** | 11 个 `lower_boundary_*` 被 fixture 钉住、`Lexer` 在 pin 列表 |
| O7.11 | **B6 已裁定，待 O7.0/O7.5** | O7.11 按实测承接 **26** 条 `pure`（`AmalgamWriter` 16 / `Module` 3 / `EmitWriters` 7）；计划基线 23 条是 `v1.6.0` 线数字 |

O7.0 的工具/口径/壳登记已落地（[落地记录](ref3c-o70-landing.md)），O7.1 / O7.2 / O7.3 / O7.4 / O7.5 / O7.6 / O7.7 已交付，**源码壳与 fixture 随各 unit commit 落地**；O7.9 可开工；O7.8 / O7.10 / O7.11 按各自条件执行。

### 2.1 范围

**在范围内：**

- `tools/gates/ct-free-baseline.tsv` 的 95 个 unit、1,425 条未标自由函数；
- 全部 tagged 单元的 tag 复核：33 条 `pure` 必须转方法/静态 namespace，`callback`/`ffi`/`entry` 逐条确认理由；
- 现有 10 条 `Symbols` `ffi` 例外：按 B5（所有者 2026-12-10 改判）在 O7.6 **删除**，`Symbols` 改为 10 个公开方法（9 个表访问器 + `Symbols::new`），不再保留 D-045 facade；
- `main.ct`：`main` 标 `entry`，两个静态 helper 收进显式 namespace；
- 每个行为类型在方法化后的 `type_level_check` 与 `check_type_caps` 回归。

**不在范围内：**

- 生成的 `<base>.abi.c`、`.abi.h`、C ABI 导出面；
- 用户语法、诊断文本、诊断码、发布版本、tag；
- `row` 数据记录本身的对象化（REF-3b §6：不把 `row` 改成假对象）；
- `.m.ct` C shim（当前 `selfhost/ct-ast` 下没有 `.m.ct` 单元）；
- 测试的**语义期望**：`test/**` 的断言含义、goldens 期望文件、诊断逐字都不改；
- 结构 fixture 的**形状断言**允许随单元形状在**同一 commit**内更新并说明（B7）：`test/ref1/check_parse_entry.py`、`test/ref1/check_emit_entry.py`、`test/ref1/check_check_entry.py`、`test/ref1/check_symbols_methods.py`。

### 2.2 完成判据：`untagged = 0`

一条未标自由函数只允许三种归宿：

1. **实例方法**：`impl T` 或 `impl Trait for T` 内的方法；
2. **静态方法/工厂**：`T.new` / `T.get` / `T::name` 形态，含 `*_new`、`*_get`、`*_create`、`*_from`、`*_make` 的工厂；
3. **明确的无状态 namespace**：一个 static-only 的命名空间对象，带 `no-state` 理由；纯函数不得继续全局化。

其余必须逐条登记 `ct-free: <category> -- <reason>`，类别只能是 `ffi`、`entry`、`callback`、`test`。**`pure` 与 `factory` 不得用于本轮例外。**

最终二值判据（`0 legacy + pure = 0`）：

- `ct-free-baseline.tsv` 只剩注释头，没有数据行；tagged 例外不写入 baseline（O7.11 的 26 条本来就不在 1,425 内，不影响该账）；
- `free_fn_check` 输出 `0 legacy free function(s)`，tagged 只剩 32 条（`ffi` 13、`entry` 5、`callback` 14）；**O7.1 实测修正：`ParseEntry` 的 47 条 `sem_*` 是 `ct_Ps*Hooks` 的 C 函数指针，Ct 没有方法值形态，不能方法化，必须计 `callback`；最终 tagged 因此是 79 而非 32（callback 61），见 [O7.1 落地记录](ref3c-o71-landing.md) §4**；`bed998899` 实测 `entry` 7，多出的 2 条 `LirPrint` 内部入口须在 O7.5 复核后转方法/`callback`/`ffi`，否则 `entry` 不会回到 5；
- tagged 集合是 `ffi`/`entry`/`callback`/`test` 的子集，`pure`/`factory` 为 0；其中 `pure` **38 → 0** 由 O7.3（`LowerExpr` 1）、O7.5（`EntryWriter` 10 + `LirPrint` 1）与 O7.11（`AmalgamWriter` 16、`Module` 3、`EmitWriters` 7）共同完成；
- `type_level_check` 输出 `0 pinned type(s), 0 new free instance/factory`；行为类型数按实测记录（默认 79；若 O7.4 改 kind 则为 81）；
- 项目只有一个生成的 `<base>.abi.c`，其他 `.ct` 不因“可能被 C 调用”而豁免。

### 2.3 允许的例外集合

允许保留的自由函数只限：

- 项目 ABI wrapper（生成的 `<base>.abi.c` 不在 Ct 单元内，不需要 tag）；
- 进程/命令入口（`main`、`ct_*` 命令入口）；
- C 回调/分发（函数指针表，例如 `ct_OwnHost` 的 14 个回调、`oh_*`）；
- 宿主 `.m.ct` shim（当前树内为空；未来出现时按 `ffi`）；
- 测试 harness（不得进生产二进制）；
- 生成代码（不是 Ct 源文件）。

`pure`/`factory` 虽然在 `free_fn_check.py` 的 `CATEGORIES` 里，但不属于本轮的“允许例外集合”。它们的存在是历史口径，不是 REF-3c 的通行证。

### 2.4 O7.0 前置（开工前必须完成）

> O7.0 不缩任何 unit 的基线，只修口径与裁定；允许改 `test/ref1/check_type_caps.py`（计数口径）与 `tools/**` 的只读校验/汇总脚本，**不改 `selfhost/**` 源码**。
> 2026-12-10 [D-067](../decisions/D-067.md) 已裁定 B1–B4、B6–B12；B5 由所有者 2026-12-10 改判为方法化（§2.4 B5 行），规则细节转 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](../decisions/D-064.md)。
>
> **2026-12-10 落地结果**：B1 工具与 66 行 only-down 基线、B7/B10 口径、free/type 汇总、14 宿主/121 方法 companion 壳登记已落地；companion **源码壳本批不做**（`module_check --types` 用不认识固有 impl 的 `method_count` 判空壳），归 O7.1/O7.5 unit commit。9 项结论见 [O7.0 落地记录](ref3c-o70-landing.md) §1。

| 项 | 前置内容 | 交付 | 裁定人 |
| --- | --- | --- | --- |
| B1 | 修 `check_type_caps` 的方法计数（或改用 `p85_inventory`/`module_check --limits` 复核），并处理 `module_check --limits --fields 12 --methods 12` 的 **22** 条既有违规：决定 A9 是“判分门禁”还是“记录不判分” | 计数口径说明 + A9 口径修订；`check_type_caps` 在 HEAD 上的红/绿基线记录 | REQ + ARCH |
| B2 | `ParseSupport` 落点：`ps_*` 并入 `ct_PsSem`/`ParseEntry`，或拆 `ct_Ps*` 子对象；写明“本批不给 `ParseSupport` 加方法” | O7.1 的 unit 卡前置段；壳登记与 `--emit` 见 [O7.0 落地记录](ref3c-o70-landing.md) §4（源码壳本批不做） | ARCH |
| B3 | `row→session` 政策：**默认不升级 kind**，用 companion 对象/静态 namespace（§3.1 各行的“session 对象”同此解释）；若确需升级，则同批改 `types.tsv` + 该类型 0 自由实例/0 工厂 + A2 的行为类型数按实测（79→81） | 政策段落写入 §2.4 与 §4.2 O7.4 | ARCH（D-050） |
| B4 | `Emitter` bind/config 落 `ct_EmitBind`；`EntryWriter` 的 10 条 `pure` 先定归属类型；`EmitBoundary` 方法化与 27 个 `emit_boundary_*` fixture 同 commit | O7.5 的 unit 卡前置段；壳登记与 `--emit` 见 [O7.0 落地记录](ref3c-o70-landing.md) §4（源码壳 + fixture 本批不做） | ARCH + EDITOR |
| B5 | `Symbols` 的 D-045 十槽 facade → **方法化**（所有者 2026-12-10 改判）：9 条 `sym_*` 成 `Symbols` 实例方法（`s->scope()`）；`symbols_new` 删除，调用点改 `Symbols::new()`；14 条表行 helper 内联进调用者（不引入表方法）；6 条 static helper 收进私有 `ct_SymRows`；`Symbols` 公开方法 10（9 + `new`）≤ cap 10；`type-level-exceptions.tsv` 的 10 条 facade 例外删除；`ct-free: facade` 不新增；1,058 处链式调用不改。规则前置是 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) | 裁定记录（[O7.0 裁定](../design/ref3c-o70-rulings.md) §5）+ O7.6 unit 卡前置段 | 所有者（D-045，2026-12-10 已裁） |
| B6 | `pure` 覆盖：`bed998899` 实测 38 条，`AmalgamWriter`(16)、`Module`(3)、`EmitWriters`(**7**) 由 **O7.11** 承接（共 26）；`EntryWriter`(10) + `LirPrint`(1) 在 O7.5，`LowerExpr`(1) 在 O7.3；三单元不在 1,425 baseline 内 | O7.11 的 unit 卡 + §2.2 出口口径 | REQ |
| B7 | fixture 结构更新口径：允许 `check_parse_entry`/`check_emit_entry`/`check_check_entry`/`check_symbols_methods` 随单元形状同 commit 更新并说明（已写入 §2.1） | §2.1 修订；本批无 unit 迁移，4 个 fixture 零改动（[O7.0 落地记录](ref3c-o70-landing.md) §1） | EDITOR + ARCH |
| B9 | 单写者队列：清理“已关闭但仍排 REF-3 O2–O6”的陈旧行，登记 O7.0–O7.11 冻结窗口 | [selfhost 单写者队列](selfhost-writer-queue.md) 修订 | REQ/ARCH |
| B12 | 需求锚点：`REQ-FREE-FN-ZERO-1` 已恢复到 [需求池](requirements-pool.md)（`status = planned`，`block` 引 B1–B6） | 需求池条目 | REQ |

O7.0 的出口（二值）：上表 9 项全部有结论；未裁定的项必须显式写“本批不做/另开裁定”，不得留空。B8（递归清单）、B10（A2 实测数）、B11（seed 同 commit）是口径修正，随 §7 R3 / §6 表 / §4.3 一并生效，不单独占 O7.0 行。

## 3. 逐单元清单

### 3.1 高债单元 Top 20（建议处置）

> 未标数来自 `tools/gates/ct-free-baseline.tsv`；观察列为 `p85_inventory` / `type_level_check.scan_functions` 的签名抽样，开工前仍需逐条复核。

| # | 单元 | 未标 | 观察 | 建议处置 |
| ---: | --- | ---: | --- | --- |
| 1 | `semantics/OwnershipPlanner.h.ct` | 104 | 75 条首参 `ct_OwnHost *`，25 条无首参，2 条 `OwnershipPlanner *`，2 条 row helper | 决策函数归 `ct_OwnPlanner` 宿主对象（持 `ct_OwnHost *` 与状态）；`ct_OwnHost` 的 14 个函数指针只作 `callback`；全局单例入口收成 `OwnPlanner::get`；纯分类器进静态 namespace |
| 2 | `lir/LowerTypes.h.ct` | 50 | 34 条 `LowerSession *`，15 条无首参，1 条 `ct_texpr *` | 34 条归同模块 `impl LowerSession`；15 条类型拼写/范围 helper 进 `LowerTypes` 静态 namespace；1 条 row helper 归 `ct_texpr` 方法或 namespace |
| 3 | `grammar/ParseSupport.h.ct` | 49 | 48 条无首参，1 条 `FILE *`；已有 84 个方法 | `ps_*` 全局访问器并入 `ParseSupport` 字段/方法；与 semantics 侧重复的 `ps_mem_*` 入口收敛到 `ct_PsSem`/`ParseEntry`；`FILE *` hook 标 `callback` |
| 4 | `semantics/ParseEntry.h.ct` | 48 | 48 条无首参；`parse_entry_*` 全局单例 | 提升为 `ParseEntry` session 对象（状态 + 方法）；若只做转发，收进 `ParseEntryNs` 静态 namespace；禁止用 `pure` 继续全局化 |
| 5 | `emit/LirPrint.h.ct` | 47 | 37 条 `LowerSession *`，9 条无首参，1 条 `FILE *` | 新建 `ct_LirPrinter` 对象持 `LowerSession *`，打印 helper 归其方法；`FILE *` sink hook 标 `callback`；不要跨模块给 `LowerSession` 加方法（emit 与 lir 不同模块） |
| 6 | `tir/TModule.h.ct` | 47 | 42 条 `TModule *`，5 条无首参 | 默认不升 kind（§2.4 B3）：读写/查询归 companion 对象/静态 namespace；构造/单例入口作 `TModule::new` / `TModule::get`；若裁定升 `session`，先拆方法到 ≤12 |
| 7 | `lir/LowerExpr.h.ct` | 45 | 40 条 `LowerSession *`，4 条 `ct_cond_text *`，1 条无首参 | 40 条在本单元 `impl LowerSession`（同模块卫星 impl）；条件文本 helper 归 `ct_cond_text` 方法或静态 namespace；1 条静态入口归 `LowerExpr` |
| 8 | `grammar/ParseUnit.h.ct` | 41 | 36 条无首参，4 条 `Program *`，1 条 `Pos` | 同 `ParseEntry`：提升 `ParseUnit` 状态对象；`Program *` helper 进静态 namespace（`Program` 在 program 模块，跨模块不加方法） |
| 9 | `semantics/ParseBoundary.h.ct` | 40 | 35 条无首参，4 条 `Program *`，1 条 `Pos` | 边界报告/错误状态归 `ParseBoundary` session 对象；`Program *` helper 进静态 namespace |
| 10 | `lir/LModule.h.ct` | 39 | 24 条 `LModule *`，14 条无首参，1 条 `LModulePlan *` | 默认不升 kind（§2.4 B3）：24 条归 companion 对象（`LModulePlan` 已有 21 方法）；14 条构造/reset/单例入口作 `LModule::new` / `LModule::get`；若裁定升 `session`，49 字段必须先拆 |
| 11 | `diag/Diag.h.ct` | 36 | 18 条 `Pos`，17 条无首参，1 条 `FILE *`；已有 31 个方法 | 不再往 `Diag` 堆方法（12 方法上限）；`Pos` 告警入口放进子对象 `ct_DiagBanner`；计数器/注册表入口归 `Diag` 现有方法或 `DiagRegistry`；`FILE *` hook 标 `callback` |
| 12 | `semantics/TypeInfer.h.ct` | 33 | 33 条 `TypeCheck *` | `TypeCheck` 是 `row`；新建 `ct_TypeInfer` 子对象持 `TypeCheck *`（或先按字段数评估升为 `session`）；不要为归零硬造 33 个 `TypeCheck` 方法撞上限 |
| 13 | `lir/LowerSession.h.ct` | 30 | 23 条 `LowerSession *`，7 条无首参 | 23 条归 `LowerSession` 实例方法；7 条 `*_table_new` 作静态工厂或表类型 `new`；`lw_session_new/free` 作静态/实例入口 |
| 14 | `symbols/Symbols.h.ct` | 30 | 9 条 `Symbols *`，17 条表指针，4 条无首参；已有 142 个方法 | 9 条归 `Symbols` 实例方法但先处理 method-on-temporary；17 条表访问器按 D-045 facade 保留 `ffi` 或归表对象方法（需所有者裁定）；4 条作静态入口 |
| 15 | `emit/Emitter.h.ct` | 29 | 28 条无首参，1 条 `WriterContext *`；已有 6 个方法 | `ct_emit_bind_*`/`set_*` 归 `Emitter` 实例方法；构造/绑定入口作 `Emitter::new`；`WriterContext *` 归 `WriterContext` 方法；接近 12 上限时拆 `ct_EmitBind` 子对象 |
| 16 | `grammar/Parser.h.ct` | 29 | 以 `parse_*`/trait helper 为主；已有 71 个方法 | `parse_*`/trait helper 归 `Parser` 方法或已有 `ct_ParseTrait` 子对象；Arena/Pos helper 进静态 namespace |
| 17 | `lir/LowerStmt.h.ct` | 29 | 29 条 `LowerSession *` | 全部归同模块 `impl LowerSession`；按语句种类分批；递归 `lw_stmt_*` 用显式栈或 trait |
| 18 | `build/EmitBoundary.h.ct` | 28 | 27 条无首参，1 条 `Program *` | `EmitBoundary` 由 `row` 提升为边界 session 对象（`bind`/`reset`/`plan_*` 方法）；`Program *` helper 进静态 namespace |
| 19 | `lir/Lower.h.ct` | 24 | 15 条无首参，8 条 `LowerSession *`，1 条 `LModule *` | 8 条归 `LowerSession` 实例方法；15 条编排/入口作静态或实例方法；`LModule` 参数归 `LModule` |
| 20 | `semantics/BuildChecks.h.ct` | 24 | 11 条 `Program *`，4 条 `Symbols *`，8 条无首参，1 条 `Arena *` | 建 `ct_BuildChecks` 对象持 `Program *`/`Symbols *`，按检查项方法化；跨模块 `Program` 不加方法 |

### 3.2 全量 95 个基线单元（按 subsystem）

> 每个 unit 的处置形态在开工时按 §3.1 的同一规则逐条复核；本表先给出真实未标数与所属批次。

#### semantics（289）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `semantics/OwnershipPlanner.h.ct` | 104 | O7.2 |
| `semantics/ParseEntry.h.ct` | 48 | O7.1 |
| `semantics/ParseBoundary.h.ct` | 40 | O7.1 |
| `semantics/TypeInfer.h.ct` | 33 | O7.2 |
| `semantics/BuildChecks.h.ct` | 24 | O7.8 |
| `semantics/DiagApi.h.ct` | 14 | O7.8 |
| `semantics/TraitSlot.h.ct` | 8 | O7.8 |
| `semantics/CheckEntry.h.ct` | 7 | O7.8 |
| `semantics/TypeInitRewrite.h.ct` | 6 | O7.8 |
| `semantics/TypeCheck.h.ct` | 5 | O7.8 |

#### grammar（287）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `grammar/ParseSupport.h.ct` | 49 | O7.1 |
| `grammar/ParseUnit.h.ct` | 41 | O7.1 |
| `grammar/Parser.h.ct` | 29 | O7.7 |
| `grammar/StmtMatch.h.ct` | 23 | O7.7 |
| `grammar/ExprTypeText.h.ct` | 19 | O7.7 |
| `grammar/ExprSubscript.h.ct` | 14 | O7.7 |
| `grammar/ExprTypes.h.ct` | 13 | O7.7 |
| `grammar/TypeChk.h.ct` | 12 | O7.7 |
| `grammar/Expr.h.ct` | 11 | O7.7 |
| `grammar/ExprPure.h.ct` | 11 | O7.7 |
| `grammar/Mem2Writes.h.ct` | 11 | O7.7 |
| `grammar/StmtRangeText.h.ct` | 11 | O7.7 |
| `grammar/ExprCallCheck.h.ct` | 7 | O7.7 |
| `grammar/MapBuild.h.ct` | 5 | O7.7 |
| `grammar/Stmt.h.ct` | 5 | O7.7 |
| `grammar/StmtRangeScan.h.ct` | 4 | O7.7 |
| `grammar/ExprAdtCtor.h.ct` | 3 | O7.7 |
| `grammar/ExprStaticType.h.ct` | 3 | O7.7 |
| `grammar/ExprTypeParse.h.ct` | 3 | O7.7 |
| `grammar/ExprCore.h.ct` | 2 | O7.7 |
| `grammar/ExprOptional.h.ct` | 2 | O7.7 |
| `grammar/StmtScope.h.ct` | 2 | O7.7 |
| `grammar/ExprClosure.h.ct` | 1 | O7.7 |
| `grammar/ExprInstantiate.h.ct` | 1 | O7.7 |
| `grammar/StmtControl.h.ct` | 1 | O7.7 |
| `grammar/StmtDefer.h.ct` | 1 | O7.7 |
| `grammar/StmtLoop.h.ct` | 1 | O7.7 |
| `grammar/StmtSwitch.h.ct` | 1 | O7.7 |
| `grammar/StmtUninit.h.ct` | 1 | O7.7 |

#### lir（275）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `lir/LowerTypes.h.ct` | 50 | O7.3 |
| `lir/LowerExpr.h.ct` | 45 | O7.3 |
| `lir/LModule.h.ct` | 39 | O7.4 |
| `lir/LowerSession.h.ct` | 30 | O7.3 |
| `lir/LowerStmt.h.ct` | 29 | O7.3 |
| `lir/Lower.h.ct` | 24 | O7.3 |
| `lir/LirExpect.h.ct` | 22 | O7.3 |
| `lir/CleanupPlanner.h.ct` | 21 | O7.3 |
| `lir/LowerEntry.h.ct` | 15 | O7.3 |

#### emit（122）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `emit/LirPrint.h.ct` | 47 | O7.5 |
| `emit/Emitter.h.ct` | 29 | O7.5 |
| `emit/EmitterQuery.h.ct` | 11 | O7.5 |
| `emit/EmitterText.h.ct` | 9 | O7.5 |
| `emit/EmitHeader.h.ct` | 7 | O7.5 |
| `emit/EmitterMapText.h.ct` | 6 | O7.5 |
| `emit/EntryWriter.h.ct` | 6 | O7.5 |
| `emit/Init.h.ct` | 4 | O7.5 |
| `emit/EmitterCore.h.ct` | 3 | O7.5 |

#### pkg（103）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `pkg/PkgMeta.h.ct` | 23 | O7.9 |
| `pkg/PkgStore.h.ct` | 22 | O7.9 |
| `pkg/Pkg.h.ct` | 17 | O7.9 |
| `pkg/PkgText.h.ct` | 15 | O7.9 |
| `pkg/PkgLock.h.ct` | 12 | O7.9 |
| `pkg/PkgGit.h.ct` | 8 | O7.9 |
| `pkg/PkgIndex.h.ct` | 6 | O7.9 |

#### build（81）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `build/EmitBoundary.h.ct` | 28 | O7.5 |
| `build/LowerBoundary.h.ct` | 15 | O7.10 |
| `build/ModuleBoundary.h.ct` | 15 | O7.10 |
| `build/BuiltinLayer.h.ct` | 12 | O7.10 |
| `build/CheckBoundary.h.ct` | 8 | O7.10 |
| `build/UnitGraph.h.ct` | 2 | O7.10 |
| `build/CcCommand.h.ct` | 1 | O7.10 |

#### tir（77）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `tir/TModule.h.ct` | 47 | O7.4 |
| `tir/TGraph.h.ct` | 16 | O7.4 |
| `tir/Verifier.h.ct` | 9 | O7.4 |
| `tir/TBuilder.h.ct` | 5 | O7.4 |

#### symbols（53）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `symbols/Symbols.h.ct` | 30 | O7.6 |
| `symbols/SymbolsTypeText.h.ct` | 23 | O7.6 |

#### source（43）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `source/Sh.h.ct` | 20 | O7.6 |
| `source/Intern.h.ct` | 6 | O7.6 |
| `source/LineIndex.h.ct` | 6 | O7.6 |
| `source/SourceFile.h.ct` | 6 | O7.6 |
| `source/Span.h.ct` | 3 | O7.6 |
| `source/Pos.h.ct` | 2 | O7.6 |

#### diag（38）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `diag/Diag.h.ct` | 36 | O7.6 |
| `diag/DiagRegistry.h.ct` | 2 | O7.6 |

#### program（23）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `program/BuildApi.h.ct` | 16 | O7.8 |
| `program/AbiPlan.h.ct` | 6 | O7.8 |
| `program/BuildCtx.h.ct` | 1 | O7.8 |

#### ast（15）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `ast/CallTemps.h.ct` | 7 | O7.10 |
| `ast/StrPool.h.ct` | 5 | O7.10 |
| `ast/NodeRef.h.ct` | 3 | O7.10 |

#### cli（15）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `cli/SourceScan.h.ct` | 12 | O7.10 |
| `cli/Driver.h.ct` | 3 | O7.10 |

#### main（3）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `main.ct` | 3 | O7.10 |

#### lex（1）

| 单元 | 未标数 | 批次 |
| --- | ---: | --- |
| `lex/Lexer.h.ct` | 1 | O7.10 |

## 4. 分批计划 O7.0–O7.11

### 4.1 批次表

| 批次 | 主题 | 单元（未标数） | 未标合计 | 出口 legacy |
| --- | --- | --- | ---: | ---: |
| O7.0 | 前置：口径与裁定 | 无 unit；只改 `test/**` / `tools/**` / `docs/**`，落地 B1/B7/B10 口径、free/type 汇总与 B2/B4 壳登记；`selfhost/**` 零改动（[落地记录](ref3c-o70-landing.md)） | 0 | 1,425 |
| O7.1 | 解析支撑与边界 | ParseSupport 49、ParseEntry 48、ParseUnit 41、ParseBoundary 40 | 178 | 1,247 |
| O7.2 | 所有权与类型推断 | OwnershipPlanner 104、TypeInfer 33 | 137 | 1,110 |
| O7.3 | LIR 降级 | LowerTypes 50、LowerExpr 45、LowerSession 30、LowerStmt 29、Lower 24、LirExpect 22、CleanupPlanner 21、LowerEntry 15 | 236 | 874 |
| O7.4 | 模块与 TIR | TModule 47、LModule 39、TGraph 16、Verifier 9、TBuilder 5 | 116 | 758 |
| O7.5 | 发射与发射边界 | LirPrint 47、Emitter 29、EmitBoundary 28、EmitterQuery 11、EmitterText 9、EmitHeader 7、EmitterMapText 6、EntryWriter 6、Init 4、EmitterCore 3 | 150 | 608 |
| O7.6 | 诊断、符号与源位置（`Symbols` 方法化） | Diag 36、Symbols 30、SymbolsTypeText 23、Sh 20、Intern 6、LineIndex 6、SourceFile 6、Span 3、DiagRegistry 2、Pos 2 | 134 | 474 |
| O7.7 | grammar 其余 | Parser 29、StmtMatch 23、ExprTypeText 19、ExprSubscript 14、ExprTypes 13、TypeChk 12、Expr 11、ExprPure 11、Mem2Writes 11、StmtRangeText 11、其余 17 单元 43 | 197 | 277 |
| O7.8 | semantics 其余与 program | BuildChecks 24、BuildApi 16、DiagApi 14、TraitSlot 8、CheckEntry 7、AbiPlan 6、TypeInitRewrite 6、TypeCheck 5、BuildCtx 1 | 87 | 190 |
| O7.9 | pkg | PkgMeta 23、PkgStore 22、Pkg 17、PkgText 15、PkgLock 12、PkgGit 8、PkgIndex 6 | 103 | 87 |
| O7.10 | build 其余、ast、cli、lex、main | LowerBoundary 15、ModuleBoundary 15、BuiltinLayer 12、SourceScan 12、CheckBoundary 8、CallTemps 7、StrPool 5、NodeRef 3、Driver 3、main 3、UnitGraph 2、CcCommand 1、Lexer 1 | 87 | 0 |
| O7.11 | tagged-only 单元 `pure` 收口 | `build/AmalgamWriter.h.ct` 16、`build/Module.h.ct` 3、`emit/EmitWriters.h.ct` 7（三个单元均不在 1,425 baseline 内） | 0（另 26 条 `pure`） | 0 |

> **账目口径**：O7.0 与 O7.11 都不移动 1,425 这个数。`bed998899` 的 `pure` 是 **38**（不是计划基线的 33）：O7.3 收 `LowerExpr` 1、O7.5 收 `EntryWriter` 10 + `LirPrint` 1、O7.11 收 `AmalgamWriter` 16 + `Module` 3 + `EmitWriters` 7（26）；38 → 0。`EmitWriters` 现有 7 条 `pure`（THREAD-1 T3 增加 3 条），所以 O7.11 的计划数由 23 修到 26；详见 [O7.0 落地记录](ref3c-o70-landing.md) §3。

### 4.2 每批目标

- **O7.0 前置**：只修口径与裁定，不缩任何 unit 的基线——按 §2.4 完成 B1–B7/B9/B12；A9 的判分口径与 B3 的 kind 政策在此定稿。
- **O7.1 解析支撑与边界**：四个 unit 的全局单例与 `ps_*`/`parse_*` 访问器收进显式 session 或静态 namespace；`FILE *` hook 保留 `callback`；`ParseSupport` 已有的 84 个方法不再膨胀，必要时拆子对象。
- **O7.2 所有权与类型推断**：`OwnershipPlanner` 归 `ct_OwnPlanner` 宿主对象，`ct_OwnHost` 只保留 14 个函数指针回调；`TypeInfer` 建 `ct_TypeInfer` 子对象，不把 33 个方法硬塞进 `row` `TypeCheck`。
- **O7.3 LIR 降级**：所有 `LowerSession *` 首参函数归同模块 `impl LowerSession`（卫星 impl 允许）；`*_new` 作静态工厂；递归 helper 改显式栈，保持 DFS 顺序。
- **O7.4 模块与 TIR**：`LModule`/`TModule` **默认不升 kind**——用 companion 对象（`LModulePlan` 已有 21 方法）与静态 namespace 承载实例访问器；若 ARCH 裁定升级，则同批改 `types.tsv`、该类型 0 自由实例/0 工厂、先拆字段（`LModule` 49 字段）与方法（>12），A2 按实测记录 81。`TGraph`/`Verifier`/`TBuilder` 只做薄方法化。
- **O7.5 发射与发射边界**：`ct_LirPrinter` 对象持 `LowerSession *`；`Emitter` 的 bind/config 落 `ct_EmitBind` 子对象（不占 `Emitter` 方法面）；`EmitBoundary` 方法化与 27 个 `emit_boundary_*` fixture 同 commit；`oh_*` 与 C ABI 入口保留 `callback`/`ffi`。
- **O7.6 诊断、符号与源位置**（**冻结，依赖 LANG-61**）：`Symbols` 按 B5 方法化——9 条 `sym_*` 成实例方法（`s->scope()` 等）、`symbols_new` 删除改 `Symbols::new()`、14 条表行 helper 内联、6 条 static helper 收进私有 `ct_SymRows`，`Symbols` 公开方法 10（≤cap 10）；同批删除 `type-level-exceptions.tsv` 的 10 条 facade 例外，**不新增 `ct-free: facade`**；**1,058 处链式调用源码不改**（由 LANG-61 放宽指针型临时接收者）。`Diag` 的 `Pos` 入口进 `ct_DiagBanner` 子对象；source helper 进静态 namespace。
- **O7.7 grammar 其余**：沿用 O5/T3 的 `Expr`/`Stmt`/`Parser` 对象边界；不为单实现、无多态调用的 trait 硬造方法。
- **O7.8 semantics 其余与 program**：检查/构建 API 的全局入口归 `ct_BuildChecks`/`BuildApi` 对象或静态方法；跨模块 `Program *` helper 进 namespace。
- **O7.9 pkg**：按 `PkgInstall`/`PkgStore` 已有对象边界收口；`ct_pkg_*` C ABI 入口保留 `ffi`，不改命令输出。
- **O7.10 build 其余、ast、cli、lex、main**：零散 helper 收口；`main` 标 `entry`，两个静态 helper 进 namespace；`Lexer` 最后 1 条按固有方法处理。
- **O7.11 tagged-only 单元 `pure` 收口**：`AmalgamWriter` 16 条（`amal_*`/`norm_eq`/`strip_attr`/`item_*`/`tr_is_ident*`）、`Module` 3 条（`br_status_code`/`mod_visible_alias_reaches`/`import_file_exists_cs`）、`EmitWriters` 4 条（`cond_ctype_rank`/`em_cast_target_non_scalar`/`emit_find_group`/`path_base_ptr`）落静态方法或明确无状态 namespace；三单元的类型已在 12/12 之上（`ct_AmalgamTrim` 15/16、`Module` 6/22、`ct_Emit*` 14–26），不得再加实例方法。

### 4.3 统一验收与回退边界

**每批统一验收命令（二值）：**

```console
python3 tools/gates/free_fn_check.py --root . --ratchet
python3 tools/gates/type_level_check.py --root .
python3 tools/type_cap_report.py --check
python3 tools/gates/ref3c_report.py --check
python3 tools/ref3c_shells.py --check
python3 test/ref1/check_type_caps.py
bash selfhost/gen-seed.sh            # 重钉 bootstrap/ct-ast + bootstrap/MANIFEST.sha256
bash selfhost/check-seed.sh
bash selfhost/check-goldens-ast.sh <ct-ast>
bash selfhost/check-all.sh
python3 test/docs/check-docs.py
```

> seed 口径（B11）：`check-seed.sh` 要求 seed 重建与 `bootstrap/ct-ast` 字节一致，因此 `gen-seed.sh` 的产物与 MANIFEST **必须与 unit 同 commit**；本计划不再保留“seed 重钉单独提交”的选项。

**回退边界：**

- 一个 unit 一个可独立回退的 commit；不把两个 unit 的基线缩写在同一个 commit；
- `ct-free-baseline.tsv` 只随该 unit 的实际下降更新，且只缩不涨；
- 不改 `.m.ct`、`.abi.c`/`.abi.h`、诊断文本、goldens 期望；方法化导致的内部 C 符号改名与 seed 重钉（`gen-seed.sh` + `bootstrap/MANIFEST.sha256`）放在同一 unit commit 内（B11）；
- 若一个 unit 的方法化会让目标类型超过 12 方法上限，停止该 unit，改子对象/静态 namespace，记录后另批；上限用 `p85_inventory` 计数复核（B1），不只看 `check_type_caps`；
- 回退顺序：`git revert <unit-commit>` 即回到一致的源码 + seed + MANIFEST；不再有“先回退 seed 再回退源码”的两步；
- 任何一批出现生成物/golden/seed 的意外差异，先停批定位，不带差异进下一批。

### 4.4 单写者与并行约束

- 源码队列遵循 [selfhost 单写者队列](selfhost-writer-queue.md)：同一 `selfhost/ct-ast` 文件同一时间只有一个写者；
- **O7.0 → O7.1–O7.10 → O7.11 串行**；批次内按 unit 串行；不并行改同一 subsystem；
- 与 REF-4、REQ-STATIC-UNIFY-1 或其他触碰同一 unit 的维护工作互斥；开工前在队列登记 **O7.0–O7.11** 的冻结窗口（B9）；
- 每批开工前重跑 §1.1 两条门禁，确认基线未被其他提交改动。

## 5. 例外分类

### 5.1 工具实际支持的类别

| 类别 | `free_fn_check` | `type_level_check` | REF-3c 是否允许 | 说明 |
| --- | --- | --- | --- | --- |
| `ffi` | 是 | 是 | 是 | C ABI 导出/宿主 facade；只做转换 + 一次对象调用 |
| `entry` | 是 | 是 | 是 | 进程/命令入口；`main`、`ct_*` 命令行 |
| `callback` | 是 | 是 | 是 | C 函数指针适配；不承载类型业务 |
| `test` | 是 | 是 | 是 | 测试 harness；不得进生产二进制 |
| `abi` | 否 | 是 | 结构性豁免 | 生成的 `<base>.abi.c`；不是 Ct 单元，不写标签 |
| `generated` | 否 | 是 | 结构性豁免 | 生成物；不计入源 API |
| `pure` | 是 | **否** | **否** | 纯函数必须是静态方法或明确无状态 namespace |
| `factory` | 是 | **否** | **否** | 工厂必须是 `T.new`/`T.get` 静态方法 |

> 口径差异：O0-b 设计 §6.2 写的是五类 `pure|factory|ffi|entry|test`；`free_fn_check.py` 实际实现了六类，多出 `callback`；`type_level_check` 另有 `abi|generated` 两类结构性豁免。REF-3c 按实现口径执行，并把 `pure`/`factory` 从允许集合中移除。收口时可顺手统一文档表述，但不新增门禁编号。

### 5.2 硬规则

- **`pure`/`factory` 不能拿来做例外。** 现有 33 条 `pure` 必须在 O7 各批转成实例方法、静态方法或明确无状态 namespace；`factory` 当前为 0，不得新增。
- **`ct-free:` 标签只能贴在自由函数上。** 方法上出现标签即 `free_fn_check` 违规；一个函数最多一个标签；理由至少 8 字符，不得用 `TBD`/`<...>` 占位。
- **`pure` 伪装是负例。** 一个函数“不修改状态”不等于可以保留为全局自由函数；`type_level_check --selftest` 已有该负例。
- **单实现、无多态调用的 trait 不得为“归零”硬造方法。** 如果一个 trait 只有一个实现、没有动态分派，优先用固有方法或静态 namespace，不为凑方法数新增 trait 方法。
- **`row` 记录不对象化。** REF-3b §6 已定：不把数据记录改成假对象。`row` 上的 helper 要么进显式 namespace，要么进持有该 `row` 的状态对象。
- **无状态 namespace 必须显式。** 用 static-only 命名空间对象并写 `no-state` 理由；不允许用“文件级 `g_*` + 自由函数”继续伪装。
- **不新增文件级 `g_*`。** 全局状态必须落到对象字段；确需单例的，显式登记为对象单例，不新增裸全局。
- **ABI 不因“可能被调用”豁免。** 只有生成的单个 `<base>.abi.c` 是 ABI 面；其他 `.ct` 不能靠文件名或 `abi` 标签获得豁免。

## 6. 验收判据（二值）

| # | 判据 | 命令 / 锚点 | 通过条件 |
| ---: | --- | --- | --- |
| A1 | 未标自由函数归零 | `python3 tools/gates/free_fn_check.py --root . --ratchet` | 输出 `0 legacy free function(s)`；无 violation |
| A2 | 类型级不回退 | `python3 tools/gates/type_level_check.py --root .` | 输出 `0 pinned type(s), 0 new free instance/factory`；行为类型数按实测记录（默认 79；若 O7.4 改 kind 则为 81） |
| A3 | 基线只缩不涨 | `git diff <base>..HEAD -- tools/gates/ct-free-baseline.tsv` | 只删行/减计数；无新增行；最终无数据行 |
| A4 | 全量门禁 | `bash selfhost/check-all.sh` | 退出 0，末行 `check-all: OK` |
| A5 | seed 两轮 | `bash selfhost/check-seed.sh` | 退出 0；check 3/4 两轮字节一致；MANIFEST 无差异 |
| A6 | goldens | `bash selfhost/check-goldens-ast.sh <ct-ast>` | 退出 0；无缺失/多余/编译失败 |
| A7 | 诊断逐字 | `ct check`/`ct build` 固定夹具 diff | 退出码、stdout、stderr 与基线逐字一致 |
| A8 | 文档门禁 | `python3 test/docs/check-docs.py` | 退出 0，`check-docs: OK` |
| A9 | 类型上限 | `python3 test/ref1/check_type_caps.py` + `python3 tools/type_cap_report.py --check` | O7.0 已定稿：真实方法数 + only-down 基线；8 个 pin 与 31 个既有超限、35 个 `row` 带方法进基线；新增/增长 >12/12 或新 `row` 带方法即红。`module_check --limits` 的 22 条只作记录（见 §2.4、[落地记录](ref3c-o70-landing.md) §2） |
| A10 | 无新增 `g_*`/环 | `tools/p85_inventory.py` + `tools/module_check.py` | 新增文件级 `g_*` 为 0；import 环为 0 |

> A9 不是新门禁，是既有 `test/ref1/run.sh` 的检查。O7.0 前它对 `Stmt 15>12` 红（旧口径）；O7.0 改成真实方法数 + only-down 基线后转绿，`Stmt` 由“既有红”变成基线行 `Stmt 4/34`。
>
> **计数口径（B1，2026-12-10 审计）**：旧的 `check_type_caps` 方法计数比真实方法面低 7–42 倍（`ParseSupport` 读 2/真 84、`Expr` 读 11/真 71、`Stmt` 读 15/真 34、`Emitter` 读 11/真 44、`Memory` 读 12/真 43）。O7.0 已把 A9 切到 `tools/type_cap_report.py`（p85 真实数 + only-down 基线）；每批的“是否超 12”以该报告复核，`module_check --limits` 只作记录。

## 7. 风险

| # | 风险 | 证据 / 根因 | 处理 |
| ---: | --- | --- | --- |
| R1 | method-on-temporary | `type-level-exceptions.tsv` 的 10 条 `Symbols` `ffi` 例外：`sym_scope(s)->find_var(...)` 在方法化后变成对指针型临时量调用，AST 路径报 “a method call on a temporary”（`EmitWriters.h.ct:1862`）；1,058 处链式调用 | B5 已裁方法化（2026-12-10）；规则由 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [D-064](../decisions/D-064.md) 放宽“指针型临时接收者”，值型仍拒；1,058 处源码不改；**不**落局部绑定、**不**保留 facade；O7.6 冻结至 LANG-61 落地 |
| R2 | trait/类型方法上限 | `check_type_caps.py` 的 8 个 pinned 类型上限 12 字段/12 方法；当前 HEAD 对 `Stmt` 报 `methods 15 > 12`（既有红） | O7.7 开工前先裁定 `Stmt` 的既有红；新方法优先进子对象/静态 namespace；不得把行为类型改回 `row` 逃逸 |
| R3 | 递归方法 | Ct 固有方法没有方法前向声明，不能自递归（`grammar/StmtCore.h.ct:115-116`）。HEAD 上仍有 **12 个单元**的活跃递归：O7.2 `OwnershipPlanner`（`sb_expr_is_zero`/`sb_expr_type_text`/`sb_ret_place_unsafe`/`sb_rhs_fresh`/`sb_rhs_place` 自递归；`adt_owns` ⇄ `adt_own_kind`）、`TypeInfer`（`tc_expr_type` ⇄ `tc_expr_addr`/`tc_expr_ctype`/`tc_expr_deref`/`tc_expr_index`/`tc_expr_member_or_arrow`）；O7.3 `LowerTypes`（8 个自递归：`lw_adt_owns`/`lw_ret_is_fresh`/`lw_ret_unsafe_place`/`lw_spelling_glue`/`lw_struct_needs_init`/`lw_tir_rhs_place`/`lw_vptr_items`/`lw_vptr_stmts`）、`LowerExpr`（`lw_expr` ⇄ `lw_expr_body` ⇄ `lw_eb_*`；`lw_expr_actual` ⇄ `lw_eb_call*`；`lw_hoist_scan` ⇄ `lw_hoist_scan_body`）、`LowerStmt`（`lw_one_stmt` ⇄ 17 个 `lw_stmt_*`；`lw_one_stmt` → `lw_block_stmt` → `lw_block_finish` → `lw_fill_block` → `lw_one_stmt`）、`CleanupPlanner`（`lw_lir_mentions`/`lw_lir_returns`）；O7.4 `TModule`（`tmod_type`）、`TGraph`（`tg_dfs`）；O7.5 `LirPrint`（`lw_pw_*` ⇄ `lw_pws_*`）、`EmitterQuery`（`default_missing_field_text`）、`EmitterMapText`（`map_repeatable`）；O7.7 `Parser`（`trait_default_edges`）。`map_fold_num`/`closure_walk` 已在 HEAD 解决（前者是 `trait StmtSwitch` 方法，后者是 `Expr` 方法 + 显式栈），不再是风险项 | 统一规则：同单元互递归 ⇒ 挂 `use` trait 拿 proto；纯自递归 ⇒ 显式栈（`Vec<int>` 逆序压栈）；必须保持 DFS 顺序与输出逐字；每个单元在 unit 卡里点名本次走哪条 |
| R4 | 回调/入口/ABI 误判 | `ct_OwnHost` 的 14 个函数指针、`oh_*`、`main`、`ct_pkg_*`、`ct_amalgam_*` 是真实 C 面 | 只标 `callback`/`entry`/`ffi`；不做业务方法化；生成的 `<base>.abi.c` 不写 tag |
| R5 | seed / 生成物漂移 | 方法化会改内部 C 符号名与发射行数；seed 是冻结自举物 | 每批跑 `check-seed.sh` 两轮；符号改名与 seed 重钉同批；用户产物、goldens、诊断逐字不变；报告中列出符号变更 |
| R6 | 全局单例换皮 | 只把 `g_*` 包成 `T.get()` 自由函数，计数降了但结构债还在 | 要求状态进对象字段；`T.get()` 只作单例入口，业务方法必须在 `T` 上；新增 `g_*` 为红 |
| R7 | 批次过大/单写者冲突 | 95 个 unit、1,425 条，跨 subsystem；外加 O7.11 的 23 条 `pure` | 按 O7.0–O7.11 串行；一个 unit 一个 commit；与 REF-4/REQ-STATIC-UNIFY-1 互斥；队列登记冻结窗口 |
| R8 | 计数棘轮盲区 | 同数替换（删一个、加一个未标）计数不变 | 每批除计数外，抽查 `(path,function)` 名字集合；收口时以 `0 legacy` 为准，不以“总数下降”为准 |

## 8. 排期与性质

### 8.1 性质

REF-3c 默认沿用 REF-3/REF-3b 的维护工作流：

- **无 phase 号**；不占 MINOR；不 bump；不打 tag；
- 不改用户语法、C ABI、诊断、生成物语义；只做 selfhost 结构收口；
- 版本停在当前线（`v1.6.0` 线），完成后也不自动改变版本；
- 是否把 REF-3c 记入发布说明，由所有者决定；本计划不自行改 `CTC_VERSION`、roadmap 版本行或 tag。

### 8.2 若必须占 phase

只有在所有者要求“把这次收口作为可发布里程碑”时才需要占位，理由只能是发布记录/审计需要，不是技术必要。若占位：

- 版本位应由所有者指定为当前线之后的 **下一个 PATCH 候选**（当前 HEAD 为 `v1.6.0-3-g3f25f6e3d`，候选 `v1.6.1` 仅为提议，不是本计划的决定）；
- 不得因此把 REF-3c 与语言特性、ABI 变更混在同一 phase；
- 本计划不修改任何版本文件；占位前需另开裁定。

### 8.3 provisional 排期

> 条件排期，不是日期承诺。**真实开工条件是“上一批收口 + 门禁绿”**——上一批的 `free_fn_check` / `type_level_check` / `check-all` / seed / goldens / docs 证据齐全；所有者 2026-12-10 已确认 `untagged = 0` 口径，但日期到期不构成开工条件。
>
> 窗口按**工作日**计、**跳过法定假日**；全部为 provisional（2026-12-10 所有者批准），任一批延期则后续整体顺延，不让后批插队。
> **O7.6 解冻条件**：仍要求 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [`v1-PH-7`](../phases/v1-PH-7/card.md) 的 **E7-6 满足**（1,058 处调用点源码零改动，`free_fn_check` / `type_level_check` / ref1 全绿）；LANG-61 本身在窗口内完成，不等于 O7.6 可开。
> **REQ-CAP-CONV-1 不由 REF-3c 承接**：31 个既有超限类型与 35 个 `row` 带方法类型转独立卡 [REQ-CAP-CONV-1](req-cap-conv-1-card.md)（provisional 自 `2027-04-20` 起，70–130 工作日）；它不占本计划 §2.2 的出口，也不阻塞 O7.1–O7.11。

| 批次 | 窗口（provisional） | 预估工作日 | 前置 | 交付 |
| --- | --- | ---: | --- | --- |
| O7.0 | 2026-12-11 ～ 12-17 | 3–5 | 审计裁定（B2/B3/B4/B5/B6）；只改 `test/**` 计数口径与 `tools/**` | 9 项裁定结论；A9/A2 口径定稿；不改 selfhost |
| [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) / [`v1-PH-7`](../phases/v1-PH-7/card.md) | 2026-12-18 ～ 12-24 | 5 | O7.0 收口；语言规则（`v1.7.0`） | 指针型临时接收者放宽；E7-6 证据 |
| O7.1 | 2026-12-25 ～ 2027-01-05 | 6–8 | O7.0 收口；`ParseSupport` 落点已定 | 4 个解析 unit 归零；seed/goldens 绿 |
| O7.2 | 2027-01-06 ～ 01-15 | 6–8 | O7.1 收口 + 门禁绿 | 所有权/类型推断归零 |
| O7.3 | 2027-01-18 ～ 01-29 | 8–10 | O7.2 收口 + 门禁绿 | 8 个 LIR unit 归零；递归改显式栈 |
| O7.4 | 2027-02-01 ～ 02-09 | 5–7 | O7.3 收口 + 门禁绿 | 模块/TIR 5 个 unit 归零 |
| O7.5 | 2027-02-10 ～ 02-23 | 6–8 | O7.4 收口 + 门禁绿 | 发射 10 个 unit 归零；`ct_LirPrinter` 对象 |
| O7.6 | 2027-02-24 ～ 03-04 | 5–7 | O7.5 收口 + 门禁绿 **且 LANG-61 的 E7-6 满足** | 诊断/符号/源 10 个 unit 归零；`Symbols` 方法化（9 方法 + 14 inline + 6 private，删 10 条 facade 例外，1,058 处调用点不改） |
| O7.7 | 2027-03-05 ～ 03-18 | 8–10 | O7.6 收口 + 门禁绿 | grammar 其余 27 个 unit 归零；`Stmt` 上限问题先裁定 |
| O7.8 | 2027-03-19 ～ 03-26 | 4–6 | O7.7 收口 + 门禁绿 | semantics 其余/program 9 个 unit 归零 |
| O7.9 | 2027-03-29 ～ 04-06 | 5–7 | O7.8 收口 + 门禁绿 | pkg 7 个 unit 归零 |
| O7.10 | 2027-04-07 ～ 04-14 | 4–6 | O7.9 收口 + 门禁绿 | 最后 13 个 unit 归零；baseline 空 |
| O7.11 | 2027-04-15 ～ 04-19 | 2–3 | O7.10 收口 + 门禁绿；B6 裁定 | 3 个 tagged-only 单元的 23 条 `pure` 收口；`pure=0` |

REF-3c 本体合计约 62–85 个工作日；实际以单写者队列和门禁结果为准，不以日期倒逼设计。

> REQ-CAP-CONV-1 的窗口（`2027-04-20` 起，70–130 工作日）是**另一张卡**的 provisional 起点，不进入上表，也不改变 REF-3c 的出口判据；见 [独立卡](req-cap-conv-1-card.md)。

## 9. 不做什么

- 不把 `row` 数据记录改成假对象；
- 不把 C ABI/入口/回调误判为业务方法；
- 不为“归零”新增全局单例 `Type.get()`；
- 不新增门禁编号；只用现有 `free_fn_check` / `type_level_check` / `check_type_caps` / `check-all`；
- 不改用户语法、C ABI、诊断码、诊断文本、goldens 期望；
- 按 B5（所有者 2026-12-10 改判）推翻 D-045 的 facade 落点：`Symbols` 方法化，1,058 处链式调用不改；语言规则走 LANG-61 / D-064，不夹带进 REF-3c 的批次；
- 不 bump 版本、不打 tag、不自行占 phase；
- 不把 REF-3c 并入 REF-3/REF-3b 的历史证据。

## 10. 附：账目重算命令

```console
# 当前门禁
python3 tools/gates/free_fn_check.py --root . --ratchet
python3 tools/gates/type_level_check.py --root .

# 逐 unit 未标数（baseline 原始账）
awk -F'\t' '!/^#/ && NF==2 {s+=$2; n++} END {print n, s}' tools/gates/ct-free-baseline.tsv

# 按 subsystem 汇总
python3 - <<'PY'
from collections import defaultdict
g = defaultdict(lambda: [0, 0])
for line in open('tools/gates/ct-free-baseline.tsv'):
    if line.startswith('#') or not line.strip():
        continue
    path, n = line.rstrip('\n').split('\t')
    sub = path.split('/')[2]
    g[sub][0] += int(n)
    g[sub][1] += 1
for k in sorted(g, key=lambda k: -g[k][0]):
    print(k, g[k][0], g[k][1])
PY
```

## 11. 开工前阻塞清单（2026-12-10 审计）

> 来源：[REF-3c 开工前阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md)。本节只登记审计确认的阻塞与修正口径，**不改 §4.1 的批次划分与出口数**。

### 11.1 必须先裁定的项

| ID | 影响批次 | 阻塞内容 | 裁定人 | 解除条件 |
| --- | --- | --- | --- | --- |
| B2 | O7.1 | `ParseSupport` 真实 84 个方法（`ParseSupport.h.ct:261` 固有 78 + `impl SupportOps for ParseSupport:1699` 5），`check_type_caps` 只读到 2；本批 49 条不得堆进同一类型 | ARCH | 先定 `ps_*` 落点（并入 `ct_PsSem`/`ParseEntry`，或拆 `ct_Ps*` 子对象），并写明“本批不给 `ParseSupport` 加方法” |
| B3 | O7.4 | `LModule` 49 字段不可能做 `session`（`types.tsv:7`：session ≤10 字段 ≤12 方法）；`TModule` 42 条实例方法也超 12；`types.tsv:198/237` 现为 `row` | ARCH（D-050） | 二选一：先拆字段/方法再改 kind；或本轮不改 kind，只做 `T.new`/`T.get` 静态入口 + namespace，并删除 §3.1/§4.2 的 `row→session` 措辞 |
| B4 | O7.5 | `Emitter` 已 12 字段（零余量）/44 方法；`EntryWriter` 14 字段/69 方法；`check_emit_entry.py:82-112` 钉住 27 个 `emit_boundary_*` 自由名 | ARCH + EDITOR | bind/config 落 `ct_EmitBind`；10 条 `pure` 先定归属类型；`EmitBoundary` 方法化与 fixture 更新同 commit |
| B5 | O7.6 | D-045 十槽 facade：9 条 `sym_*` 的方法化会把 1,058 处链式调用变成“对临时值调用”；14 条表行 helper 首参是 `row` 表指针，按 REF-3b §6 不能对象化 | 所有者（D-045） | **已裁（2026-12-10）**：方法化 + AST receiver 规则扩展；14 条内联、6 条私有 `ct_SymRows`、删 10 条 facade 例外、`Symbols` 10 个公开方法；剩余前置是 [LANG-61](../../issues/lang/lang-61-method-on-temporary.md) 落地 |
| B6 | 出口 | `bed998899` 实测 38 条 `pure`；其中 `build/AmalgamWriter.h.ct`(16)、`build/Module.h.ct`(3)、`emit/EmitWriters.h.ct`(**7**) 共 26 条在三单元，`EntryWriter`(10)+`LirPrint`(1) 在 O7.5，`LowerExpr`(1) 在 O7.3 | REQ | O7.11 计划数由 23 修到 26；出口 `pure=0` 不变，1,425 不动（[O7.0 落地记录](ref3c-o70-landing.md) §3） |
| B7 | O7.1/O7.5/O7.8/O7.10 | ref1 结构 fixture 钉住这四批的单元形状（`check_parse_entry` / `check_emit_entry` / `check_check_entry` / `check_symbols_methods`），与 §2.1“`test/**` 不在范围”冲突 | EDITOR + ARCH | §2.1 改为“不改测试的**语义期望**；结构 fixture 允许随单元形状在同一 commit 更新并说明”；**口径已在本轮写入 §2.1**，按批执行 |
| B9 | 全部 | `selfhost-writer-queue.md` 2026-12-10 标“已关闭”，仍排 REF-3 O2–O6（与 §1.2“O6 已交付”矛盾），且无 REF-3c 行 | REQ/ARCH | 重开队列，登记 O7.0–O7.11 冻结窗口，清理陈旧行；**已在本轮修订完成**（队列重开 + O7.0–O7.11 登记 + O2–O6 标已交付） |

### 11.2 口径修正（不阻塞开工，但必须写进批次卡）

| ID | 修正 |
| --- | --- |
| B1 | A9 的方法数不可信：`check_type_caps` 对 `ParseSupport` 读 2（真 84）、`Expr` 读 11（真 71）、`Stmt` 读 15（真 34）。每批的“方法上限”改用 `p85_inventory` 的方法计数复核，A9 只作记录 |
| B8 | R3 的举例（`map_fold_num`、`closure_walk`）在 HEAD 上已解决（前者是 `trait StmtSwitch` 方法，后者已是 `Expr` 方法 + 显式栈）。递归活口在 12 个单元（O7.2/O7.3/O7.4/O7.5/O7.7，见审计 §4.3）；统一规则：同单元互递归挂 `use` trait 拿 proto，纯自递归改显式栈 |
| B10 | A2 与 REQ 的 `79 behaviour type(s)` 在 kind 升级后是 81；A2 改为按实测记录，`0 pinned / 0 new` 不变；`type-level-baseline.tsv` 保持无数据行 |
| B11 | `check-seed.sh:14-17` 要求 seed 重建字节一致，因此 seed 重钉必须与 unit 同 commit；删除 §4.3“若单独提交”的选项 |
| B12 | `REQ-FREE-FN-ZERO-1` 在 HEAD 的 `requirements-pool.md` 中不存在（`grep -c` = 0）；需把需求条目写回池中，否则本计划没有需求锚点 | 已在本轮恢复：`requirements-pool.md` 的 `REQ-FREE-FN-ZERO-1`（`status = planned`） |

### 11.3 每批开工判定（审计结论）

| 批次 | 判定 | 与 §2.0 对齐 |
| --- | --- | --- |
| O7.0 | 工具/口径/壳登记已落地；源码壳本批不做 | 9 项结论见 [O7.0 落地记录](ref3c-o70-landing.md)；companion 源码壳被 `module_check --types` 空壳判据挡住，归 O7.1/O7.5 unit commit |
| O7.1 | 待 O7.0 落地（B2/B7 已签） | 同 §2.0 |
| O7.2 | 可开工（补 B8 递归清单） | 同 §2.0 |
| O7.3 | 带条件（先定统一递归规则；B8） | 同 §2.0 |
| O7.4 | 待 O7.0 落地（B3/B10 已签） | 同 §2.0 |
| O7.5 | 待 O7.0 落地（B4/B7 已签） | 同 §2.0 |
| O7.6 | 冻结（依赖 LANG-61） | 同 §2.0 |
| O7.7 | 待 O7.0 落地（B1/B7 已签） | 同 §2.0 |
| O7.8 | 带条件（同 commit 更新 `check_check_entry`） | 同 §2.0 |
| O7.9 | 可开工 | 同 §2.0 |
| O7.10 | 带条件（同 commit 更新 `check_emit_entry` 的 `lower_boundary_*` 断言） | 同 §2.0 |
| O7.11 | 待 O7.0/O7.5（B6 已签） | 同 §2.0 |

## 12. 收口结果（2026-12-11）

| 判据 | 结果 |
| --- | --- |
| A1 未标自由函数 | `0 legacy free function(s)`；`ct-free-baseline.tsv` 0 数据行 |
| A2 类型级 | 245 behaviour type(s)，0 pinned，0 new free instance/factory |
| A3 基线只缩 | `1bf5dd640..HEAD` 只删行；末态无数据行 |
| A4 全量门禁 | `check-all: OK (10 hard gates green)` |
| A5 seed 两轮 | `check-seed: OK`（两轮字节一致，MANIFEST 无差异） |
| A6 goldens | `check-goldens-ast: 33/33`、`check-emit-goldens: 4/4` |
| A8 文档门禁 | `check-docs: OK` |
| A9 类型上限 | 71 pinned / 31 over-cap / 40 row-with-methods / 0 removed |
| A10 无新增 `g_*`/环 | `p85_inventory`/`module_check` 绿 |
| `pure`/`factory` | `pure = 0`、`factory = 0` |
| 版本 / tag / push | 1.7.0 未变；无 tag、无 push |

四批的 unit 账、宿主归属、递归处理与偏离见
[O7.8–O7.11 落地记录](ref3c-o78-o711-landing.md)；提交范围与红绿证据见
[REF-3c 收口报告](../reviews/2026-12-11-ref3c-closeout.md)。
