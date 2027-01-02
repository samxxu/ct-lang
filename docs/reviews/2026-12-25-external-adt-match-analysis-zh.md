# 分析报告：为什么 ADT 与 `match` 在 `selfhost/ct-ast/**` 中使用率仍然很低

> **快照**：`HEAD` `e3d240ade`（`v1.9.0-121-ge3d240ade`，分支 `main`），`selfhost/ct-ast/**` 下 131 个 `.ct` 文件
> **范围**：对 `selfhost/ct-ast/**`、`lib/core/{Option,Result}.h.ct`、`docs/design/adt-{patterns,generic}.md` 及生成的 `bootstrap/ct-ast/` 代码发射证据的只读源码层分析

---

## 1. 执行摘要："D4 完成"悖论

纸面上，CT 拥有成熟的 ADT/`match` 特性集（`LANG-29` payload retain/release、methods、表达式 `match`；`v1-PH-2` S4–S6 嵌套/struct/字面量/`or`/guard 模式与泛型 ADT），且 `SH-195` D4 最近完成了 **19 个切片（`①–⑲`，提交 `fbd642f21`："D4 全清"）**，把 C 的 `switch (` 降到了 **`0`**，干净 `match (` 从 `29` 升至 **`75`**。

然而检查实际源码发现，**真正的代数数据类型与模式匹配采用率实际接近 0%**：

| 指标（`selfhost/ct-ast/**`，`e3d240ade` 处干净代码） | 计数 | 现实核查 |
| --- | ---: | --- |
| `enum` 声明总数 | **`7`** | 共 `235` 个变体——**全部 235 个变体 0 个 payload 字段**（100% 空 `()` 单元标签） |
| 结构体字段使用这 7 个 `enum` 类型的 | **`0`** | `Node`、`Texpr`、`Tstmt`、`Lexpr`、`Lstmt` 全部仍存裸 `int kind;` |
| 干净 `match (` 语句 | **`75`** | **`63`（84.0%）**是合成转换 `match ((Enum){ .tag = int })`；**`11`（14.7%）**match 裸 `int`；只有 **`1`（1.3%）**match 真正的 `enum` 类型值（`OwnershipPlanner.type.ct:518`） |
| Payload 绑定 / 嵌套模式 / struct 模式 / 表达式 `match` | **`0 / 0 / 0 / 0`** | 除平铺标签分发外，任何 ADT 模式能力零使用（`24` 个 `|` or-模式，`1` 个 `if` guard，位于 `Expr.h.ct:1758`） |
| 内建 `Option<T>` / `Result<T, E>` 使用 | **`0` / `1` 个文件** | `Option<T>`：0 处；`Result<T, E>`：`Intern.h.ct` 内 2 个内部函数（0 处 `match`，用 `if (!gr.ok)` 检查） |
| 手写 `int kind` + 平铺字段结构体 | **`32`** | 单个平铺结构体最多 **42 个字段**（[LModuleTypes.type.ct:54](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54) `struct Lstmt`） |
| 重复的 `#define` 整数标签宏副本 | **`2,784`** | 跨 11 个标签族（`N_*` 平均复制进 `16.8` 个文件；`B_*` `20.4`；`T_*` `21.0`） |
| 剩余 `else if (` 分支 | **`780`** | `187` 个标签/enum 分发分支（`82` 条链）+ `196` 个 `strcmp` 分发分支（`90` 条链）+ `397` 个一般布尔 |

**底线**：`selfhost/ct-ast/**` 中的 `match` 目前几乎只被用作**对裸整数做 C `switch` 的更啰嗦拼法**，而**编译器中不存在任何携带数据的 ADT**。这不是开发者怠惰——而是**五个具体的语言、stdlib、代码发射与治理障碍**的可预见结果。

---

## 2. 当前用量的定量普查（`e3d240ade`）

### 2.1 全部 7 个 `enum` 声明（0 payload）

| 文件:行 | `enum` 名 | 变体数 | Payload 字段 | 存入结构体？ | `match` 处数 |
| --- | --- | ---: | ---: | --- | ---: |
| [Arena.type.ct:34](../../selfhost/ct-ast/ast/Arena.type.ct#L34) | `NodeKind` | 84 | **0** | 否（`Node.kind` 是 `int`） | 29（全部合成 `{ .tag = k }`） |
| [LModule.type.ct:216](../../selfhost/ct-ast/lir/LModule.type.ct#L216) | `LExprKind` | 44 | **0** | 否（`Lexpr.kind` 是 `int`） | 15（全部合成 `{ .tag = e->kind }`） |
| [LModule.type.ct:263](../../selfhost/ct-ast/lir/LModule.type.ct#L263) | `LStmtKind` | 31 | **0** | 否（`Lstmt.kind` 是 `int`） | 12（全部合成 `{ .tag = s->kind }`） |
| [TModuleTypes.type.ct:115](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L115) | `TExprKind` | 37 | **0** | 否（`Texpr.kind` 是 `int`） | 5（全部合成 `{ .tag = t->kind }`） |
| [TModuleTypes.type.ct:177](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L177) | `TStmtKind` | 27 | **0** | 否（`Tstmt.kind` 是 `int`） | 1（合成 `{ .tag = s->kind }`） |
| [OwnershipPlanner.type.ct:137](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L137) | `OwnDecision` | 4 | **0** | 否（`od` 是 `int`） | 1（合成 `{ .tag = od }`） |
| [OwnershipPlanner.type.ct:147](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L147) | `OwnPlaceKind` | 8 | **0** | 1 个辅助函数按值传递 | **1**（全仓唯一真 `match (k)`！） |

### 2.2 替代 ADT 的东西：32 个手写标签结构体与 2,784 份重复 `#define`

编译器没有用带标签 ADT，而是把变体数据建模为**带 `int kind` 判别式的平铺巨型结构体**，其字段靠注释标明哪个变体拥有它们。最极端的例子是 `struct Lstmt`（[LModuleTypes.type.ct:54-97](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L54-L97)）：**42 个字段**——`LS_DECL` 用 `dims`/`spelling`/`attr`/`count`/`vptr`/`vptr_loop`/`zero_init`，`LS_ASSIGN` 用 `rhs`/`sold_temp`/`value_type`/`brace`，`LS_FOREACH` 用 `loop_k`/`item_type`/`fname`，`LS_DROP` 用 `assignable`——每个 `LS_EMPTY` 语句都要为此多付约 300+ 字节，且变体间字段误用零编译期防护。

最大的手写标签结构体：`Lstmt`（42 字段）、`Lblock`（23）、`Tdecl`（21）、`Texpr`（18）、`Node`（16）、`Tstmt`（15）、`AmalgamTrim`（14）、`Lexpr`（12）、`LMapRow`（11）、`Tunit`（11）、`Tr_item`（10）、`Ttype`（10）、`Warn`（9）、`LSpellRow`（9）、`Tscope`（9）、`Ltemp`（7）、`OwnLocal`（7）、`Lcleanup`（6）、`Tcleanup`（6）、`Lrawc`（5）、`Tedge`（5）、`LowerConfig`（4）、`AliasRow`（4）、`TypeRow`（3）。

由于标签是裸 `int`、`#define` 宏不跨编译单元，每个标签族都被复制粘贴进几十个文件：
- `N_*`：`81` 个唯一标签 → **`1,357` 份 `#define` 副本**（平均每标签 `16.8` 个文件）
- `B_*`：`19` → **`387`**（`20.4`）；`TK_*`：`36` → **`213`**（`5.9`）；`LE_*`：`43` → **`189`**（`4.4`）；`LPS_*`：`29` → **`137`**（`4.7`）；`LS_*`：`30` → **`131`**（`4.4`）；`T_*`：`6` → **`126`**（`21.0`）；`TS_*`：`26` → **`112`**（`4.3`）；`LB_*`：`28` → **`101`**（`3.6`）。

---

## 3. 根因分析：ADT/`match` 不被广泛使用的五个原因

### 根因 1 —— 内建 `Option<T>` / `Result<T, E>` 是 struct 而非 ADT（stdlib 与语言的割裂）
在 Rust/Swift/ML 中，让 ADT + `match` 无处不在的"入门药"是 `Option<T>` 和 `Result<T, E>`。在 CT 中：
- [lib/core/Option.h.ct:34-37](../../lib/core/Option.h.ct#L34-L37) 定义 `pub struct Option<T> { int has; T value; }`——**普通泛型 struct**，不是 `enum` ADT。
- [lib/core/Result.h.ct:32-36](../../lib/core/Result.h.ct#L32-L36) 定义 `pub struct Result<T, E> { int ok; T value; E err; }`——同样**普通泛型 struct**。
- 如 [docs/design/adt-generic.md §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-generic.md#L112-L120) 明确记载：**不能对内建 `Option`/`Result` 做 ADT 式 `match`**，而若用 `enum Result<T, E>` 遮蔽它们以便 match，**`?` 操作符就会失效**（`'?' needs a Result operand`）。
- 即便在 selfhost 里唯一使用 `Result<T, E>` 的文件（[Intern.h.ct:127-225](../../selfhost/ct-ast/source/Intern.h.ct#L127-L225)），调用者也必须写 `if (!gr.ok) return err: (Result<char *, int>{ 0, 0, -1 };` 而非 `match`。于是编译器最高频的模式（可能失败的查找/解析/下沉，返回 `Option`/`Result`）与 ADT/`match` 完全绝缘。

### 根因 2 —— 编译器与语法摩擦使 `match` 比 `switch`/`else if` **更啰嗦**
六个经验证的编译器限制在主动惩罚 `selfhost/ct-ast/**` 中书写 `match`：

1. **不支持字符串字面量模式（`"foo" => ...`）**：被明确拒绝（`string literal patterns are not supported`，[adt-patterns.md §1/§8](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L15)）。而字符串分发是编译器里最大的分支形态之一：**`90` 条 `strcmp` `else if` 链（`196` 个分支）**——如 `TBuilder::intrinsic_class`（40 个 `strcmp`）、`ExprTypeParse::is_type_word`（34）、`ExprTypeTextNs::tscalar`（31）、`Driver::parse_head`（29）、`LirExpect.type.ct:535`（10 分支链）、`TGraph.h.ct:286`（8 分支链）。
2. **复合字面量仪式 + 主表达式 bug**：
   - 包装 `int` 必须写 `match ((NodeKind){ .tag = k })`。
   - **`match` 主表达式不能内嵌方法调用**（SH-195 D4 切片②：`top_decl` 被迫先写 `k = (*ar->node(n)).kind;`）。
   - **`self` 在复合字面量内不会被改写为 `_self`**（[dogfooding.md §3.6 L152](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L152)），凡是对 `self` 的字段做 match 都被迫引入临时局部变量。
3. **`match` 臂内不能 `break` → 被迫 `goto` 爆炸**：D4 切片⑪（提交 `1b0170bce`）转换 `TBuilder::type_of` 的 21 臂 `switch` 时，12 个通向共享尾代码的 `break;` 不得不改写成 **`11` 个 `goto fall;`**（`TBuilder` 的 `goto` 计数从 **`3` → `14`**，还触发 CI 基线重 pin `33bd0e318`！）。
4. **单元变体语法沉重 + 死尾 return**：
   - 每个单元变体必须同时写全 enum 名与空括号：`LExprKind.LE_FIELD() | LExprKind.LE_ARROW() | ...`（[LirPrint.type.ct:824](../../selfhost/ct-ast/emit/LirPrint.type.ct#L824) 把 12 个全限定名挤在 250 字符的一行里）。
   - 由于发射的 C 用 `if/else if` 且穷尽式 ADT match 没有保底 `else`，哪怕 100% 穷尽的 `match` 块之后也要补一句死 `return 0;` / `return -1;` 来压制 GCC `-Wreturn-type`（[OwnershipPlanner.type.ct:528](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L528)、[LirPrint.type.ct:845](../../selfhost/ct-ast/emit/LirPrint.type.ct#L845)）。
5. **表达式 `match` 受限且非严格 C99**：表达式 `match` 拒绝标量/struct 主表达式（[adt-patterns.md §1/§8](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L18)），且编译为 GNU statement expression `({ ... })`（已作为 C99 一致性缺陷记录在 `SH-189`）。结果：`selfhost/ct-ast/**` 中**表达式 `match` 为 0 处**。
6. **无借用绑定 & 指针 payload 不可穿透匹配**：按 `LANG-56`，`match` 臂中绑定的每个 owning payload（`String`/`Vec`/`Map`/`Box`/ADT）都被**无条件 `retain` 后 `release`**（没有 `&ref` 借用模式），且指针 payload 无法穿透匹配（[adt-patterns.md §1](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L20)）——这阻碍了以读为主的 AST/IR 遍历器采用 ADT。

### 根因 3 —— 代码发射把每个 `match` 降为线性 `if / else if` 链（从不生成 C `switch`）
检查 [bootstrap/ct-ast/LirPrint.c:976-1013](../../bootstrap/ct-ast/LirPrint.c#L976-L1013) 可见 `match (op)` 的发射结果：
```c
int _ct_match373 __attribute__((unused)) = (op);
if (1 && (_ct_match373 == 2))     { return "-"; }
else if (1 && (_ct_match373 == 3)) { return "*"; }
else if (1 && (_ct_match373 == 4)) { return "/"; }
...
```
每个标签/整数 `match` 都发射冗余的 `1 && (...)` 线性 `if/else if` 级联而非 C `switch` 语句（跳转表），带 guard 的 `match` 则发射顺序的 `_ct_matchedN` 标志 guard（[adt-patterns.md §9.5](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-patterns.md#L219)）。加上 `D-032` / `dogfooding.md §4` 对 `Arena` 平铺 `Node` 池布局（`int kind; int a, b, c, d;`）的显式冻结，编译器热路径（`Parser`、`Emitter`、`TBuilder`、`Lower`）继承了平铺整数标签结构体，从未围绕 sum type 重组。

### 根因 4 —— ADT `enum` 变体不能当整数常量用（导致 2,784 份 `#define` 副本）
虽然 `LANG-15` 为 C 风格 `enum` 常量实现了 `Type::Member`，但 `selfhost/ct-ast/**` 中全部 7 个 `enum` 都是 **ADT `enum`**（带 `()` 构造器），**不是** C 风格整数 `enum`。你没法写 `node->kind = NodeKind::NK_IF`，也没法干净地把 `NodeKind` 存进 `int` 槽——所以编译器**同时**维护着 7 个 `enum` 声明和 **2,784 份重复的 `#define` 宏**，靠外部 Python 脚本（`tools/lower_kind_check.py`、`p88_emit.sh`）钉在一起！

### 根因 5 —— `SH-195` D4 的范围严格限定在 `dogfood_metrics.py` 的 `switch` 列
[SH-195 L44](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md#L44) 明确把 D4 的退出度量定义为 `tools/dogfood_metrics.py --print` 的 `switch` 列——**显式排除 `else if` 链**且**要求零 ADT 布局变更**。结果：
- 全部 45 个 `switch` 语句被机械改写为 `match ((Enum){ .tag = x })`，D4 宣告"全清"；
- 与此同时，**`82` 条标签/enum `else if` 链（`187` 个分支）原封未动**——包括刺眼的多路分发：
  - [EmitWriters.h.ct:4452-4462](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L4452-L4462) 与 `:4074`（10 路 `else if ((*ct_host->env.arena->node(n)).aux == 1..10)`，连续调用 `arena->node(n)` 10 次，后面还跟一条 16 路双目运算符链！）
  - [EmitHeader.type.ct:155-167](../../selfhost/ct-ast/emit/EmitHeader.type.ct#L155-L167)（12 路 `k == N_IF / N_SWITCH / N_MATCH / ...`）
  - [EntryWriter.h.ct:1749](../../selfhost/ct-ast/emit/EntryWriter.h.ct#L1749)（6 路 `k == N_*`）
  - [LowerExpr.type.ct:1407](../../selfhost/ct-ast/lir/LowerExpr.type.ct#L1407)（4 路 `t->kind == TK_*`）
  - [LirPrint.type.ct:1566](../../selfhost/ct-ast/emit/LirPrint.type.ct#L1566) 与 `:2673`（4 路 `e->op` / `s->aux`）

---

## 4. 候选分类：ADT/`match` 应该（与不应该）用在哪里

### Tier 1 —— 立即可得的高 ROI（零热池风险）
1. **小型自洽的手写标签结构体 → 真 payload ADT**（`selfhost/ct-ast/**` 的第一批真 payload ADT！）：
   - [Diag.h.ct:43](../../selfhost/ct-ast/diag/Diag.h.ct#L43) `struct Warn`（`9` 字段，`int kind`）→ `enum WarnKind` / payload ADT
   - [LModuleTypes.type.ct:135](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L135) `struct Lrawc`（`5` 字段，`int origin`：`LR_INCLUDE`/`LR_RECIPE`/`LR_INTRINSIC`）
   - [LModuleTypes.type.ct:170](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L170) `struct Lcleanup` 与 [TModuleTypes.type.ct:238](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L238) `struct Tcleanup`（各 `6` 字段）
   - [Lower.h.ct:297](../../selfhost/ct-ast/lir/Lower.h.ct#L297) `struct LowerConfig`（`4` 字段，`int mode`）
   - [TGraph.h.ct:79](../../selfhost/ct-ast/tir/TGraph.h.ct#L79) `struct Tedge`（`5` 字段，`int kind`）
   - [Symbols.type.ct:1161,1193](../../selfhost/ct-ast/symbols/Symbols.type.ct#L1161) `TypeRow` / `AliasRow`（`3–4` 字段）
2. **剩余 `34` 条带 `>=3` 分支的标签/enum `else if` 链**（从 `EmitWriters.h.ct:4452,4074,3041`、`EmitHeader.type.ct:155`、`EntryWriter.h.ct:1749`、`LowerExpr.type.ct:1407` 开始）。

### Tier 2 —— 高影响结构重构（等语言工效改进落地后做）
1. **统一 `Lstmt`（42 字段）/ `Tstmt`（15）/ `Lexpr`（12）/ `Texpr`（18）的 payload 变体**：把 `Lstmt` 的变体独占字段拆成带标签的 `enum LStmtData` payload，可削减每语句内存占用并消除跨变体字段误用（如在 `LS_FOREACH` 上访问 `s->dims`）。
2. **在子系统边界采用 `Option<T>` / `Result<T, E>` + `match`**（`Pkg*`、`Intern`、`Module`、`Symbols` 查找）——前提是 `Option`/`Result` 能同时原生支持 `?` 与 `match`。
3. **消灭 2,784 份重复的 `#define` 标签宏**：一旦结构体字段能直接存 enum 类型（或导出 C-enum 常量），就不再需要裸 `int` + 每文件 `#define` 镜像。

### Tier 3 —— 显式非目标（保持平铺布局）
- **`Arena` `struct Node`**（[Arena.type.ct:121](../../selfhost/ct-ast/ast/Arena.type.ct#L121)）：按 `D-032` / `dogfooding.md §4` 的缓存/尺寸契约保持平铺池布局（不过 `Node.kind` 仍可变成强类型标签，从而删除 1,357 份重复的 `#define N_*`）。

---

## 5. 建议行动方案（先编译器，后 selfhost）

在修好工效之前强迫 selfhost 代码上 ADT/`match`，只会产出生硬的变通（`(Enum){ .tag = k }`、11 个 `goto fall;`、冗余 `return -1;`）。先修语言/编译器摩擦，再狗粮化：

### Phase 1 —— 编译器与语言工效修复（解锁自然采用）
| 优先级 | 改进 | 为何能解锁 selfhost 采用 |
| --- | --- | --- |
| **P1** | **统一 `Option<T>` / `Result<T, E>` 与 `match`、`?`** | 让 `Option`/`Result` 可被模式匹配（`Option.Some(v) => ...`、`Result.Ok(v) => ...`）**且不破坏 `?`**——解锁第一日常 ADT 用例。 |
| **P1** | **对纯标签/整数 `match` 发射 C `switch`**（无 guard、无嵌套非标签测试） | 消除 `if (1 && (_ct_matchN == k))` 线性级联，恢复跳转表性能，并让穷尽式 ADT switch 免除死尾 `return`（用 `default: __builtin_unreachable()` 或 C99 回退）。 |
| **P1** | **修复 `match` 主表达式限制** | 允许主表达式含方法调用（`match (ar->node(n)->kind)`），并修复复合字面量内 `self` → `_self` 改写（`dogfooding.md §3.6`）。 |
| **P2** | **单元变体模式简写 + 按主表达式推断 enum 前缀** | 主表达式带 enum 类型时允许 `NK_NUM | NK_FNUM => ...` 或 `.NK_NUM | .NK_FNUM => ...`（每臂省掉 `LExprKind.` + `()` 仪式）。 |
| **P2** | **`const char *` / `Str` 的字符串字面量模式** | 解锁 `TBuilder`、`ExprTypeParse`、`Driver`、`PkgInstall`、`SymbolsTypeText` 中 `90` 条 `strcmp` 分发链（`196` 个 `else if` 分支）。 |
| **P2** | **借用绑定（`&x`）+ 严格 C99 表达式 `match`** | 消除只读 ADT 巡检上无条件 `retain`/`release` 开销（`LANG-56`），并把 GNU `({ ... })` 从表达式 `match` 中移除（`SH-189`）。 |

### Phase 2 —— selfhost 采用与诚实度量
1. **试点 Tier-1 payload ADT**（`Warn`、`Lrawc`、`Lcleanup`、`Tedge`、`LowerConfig`）作为 `selfhost/ct-ast/**` 第一批真·携带数据的 ADT——在编译器自己的语料里证明真 payload 匹配。
2. **在 `tools/dogfood_metrics.py` 中追踪真实 ADT/`match` 质量**：剥离注释/字符串，新增三项独立度量——(a) **标签 `else if` 链（`>=3` 分支）**、(b) **合成 `{ .tag = ... }` `match` 转换**（棘轮向下）、(c) **携带 payload 的 ADT `enum` 与真 payload `match` 臂**（棘轮向上）。
3. **消灭重复的 `#define` 标签镜像**（`N_*`、`LE_*`、`LS_*`、`TK_*`、`TS_*`）——一旦 enum 标签类型可以直接存入结构体字段并跨单元引用。

---

*译注：原文内链指向 `/root/ws/ct-lang/...`（生成报告的容器路径），中文稿已换算为仓内相对路径。*
