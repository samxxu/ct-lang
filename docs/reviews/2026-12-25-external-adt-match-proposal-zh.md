# 提案：在 CT 与自举编译器中全面采用 ADT 与 `match`

> **存档说明（2026-12-25）**：外部 antigravity proposal 中文译稿，快照 `e3d240ade`。
> 英文原稿见 [2026-12-25-external-adt-match-proposal-en.md](2026-12-25-external-adt-match-proposal-en.md)；
> 姊妹篇分析报告中文译稿见 [2026-12-25-external-adt-match-analysis-zh.md](2026-12-25-external-adt-match-analysis-zh.md)。
> **采纳裁定已落库**：见 [LANG-79](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md)（D-78，四项裁定 + 选项三排期）与 [SH-230](../../issues/selfhost/sh230-dogfood-metrics-adt-signals.md)（度量五信号）。

**状态**：供 USER 审阅的草案 RFC（基线 `e3d240ade`，`v1.9.0-121-ge3d240ade`）
**非目标**：不破坏既有用户代码的 C ABI；不改 `Arena` 平铺 `Node` 池内存布局（`D-032`）；不在两分支 `if/else` 更清晰之处强推 `match`。

---

## 1. 问题陈述与核心论点

在 `e3d240ade`，CT 的 ADT 与 `match` 实现纸面功能完备（`LANG-29`、`v1-PH-2` S4–S6），然而在 131 文件、约 118K 行的自举编译器里：

- **7 个 `enum` 中 0 个**携带 payload 字段；**0 个**被存为结构体字段。
- **75 处 `match (` 中 63 处（84.0%）**是从裸 `int` 的合成转换（`match ((NodeKind){ .tag = k })`），**11 处（14.7%）**匹配裸 `int`，**0 处**绑定 payload、匹配结构体或使用表达式 `match`。
- **32 个手写 `int kind` 平铺结构体**（`struct Lstmt` 最多 42 字段）、**2,784 份重复 `#define` 标签宏**、**82 条标签 `else if` 链（187 分支）**、**90 条 `strcmp` 链（196 分支）**统治着编译器自己的语料。

**核心论点**：采用率未能自发起飞，不是开发者忽视 ADT/`match`，而是因为**在 CT 里今天使用 ADT/`match` 往往比 C `switch`/`else if` 更难、更吵、看起来更慢**。在修好编译器工效之前强行推进更多 selfhost 重写，只会产出更多合成 `{ .tag = k }` 转换和 `goto fall;` 变通（`1b0170bce`）。

因此，本提案的排序是：**编译器与标准库工效先行（Wave 0）**，随后是 **Tier-1 payload ADT 试点（Wave 1）**、**结构清理（Wave 2）**、**诚实棘轮度量（Wave 3）**。

---

## 2. Wave 0 —— 编译器与标准库工效（解锁自然使用）

### E1. 内建 `Option<T>` 与 `Result<T, E>` 的原生 `match` 支持（P1）
**阻塞点**：[lib/core/Option.h.ct:34](../../lib/core/Option.h.ct#L34) 与 [lib/core/Result.h.ct:32](../../lib/core/Result.h.ct#L32) 是泛型 `struct`，不是 ADT。用户无法 `match` 它们，而用 `enum Result<T, E>` 遮蔽它们又会弄坏 `?`（[adt-generic.md §9](https://github.com/samxxu/ct-governance/blob/main/docs/design/adt-generic.md#L112-L120)）。

**设计（方案 A —— 零 ABI 破坏的模式桥，推荐）**：
- 保持既有 `struct Option<T>` / `struct Result<T, E>` 的 C 布局与 `?` 降级完全不动（零 ABI/golden 破坏）。
- 教会 [StmtMatch.type.ct](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1955)（`pat_classify` + `pat_parse_atom`）把内建 `Option<T>` 与 `Result<T, E>` 主语识别为**双变体虚拟 ADT**：
  - `Option<T>`：`Option.Some(v)`（条件 `.has != 0`，payload `.value`）与 `Option.None()`（条件 `.has == 0`），穷尽性要求两臂齐备（或 `_`）。
  - `Result<T, E>`：`Result.Ok(v)`（条件 `.ok != 0`，payload `.value`）与 `Result.Err(e)`（条件 `.ok == 0`，payload `.err`），穷尽性同上。
- 语句 `match` 与表达式 `match` 均支持内建 `Option<T>`/`Result<T, E>` 主语。
- 保持 `S6b` 遮蔽优先级：单元若显式声明 `enum Option<T>` / `enum Result<T, E>`，用户 ADT 解析照旧获胜。

*（备选 —— 方案 B：把 `lib/core/{Option,Result}.h.ct` 迁为真 `enum` ADT 并重写 `?` 降级。概念上更干净，但会破坏 C 结构体字段 ABI `.has`/`.ok`/`.value`/`.err` —— 更适合挂到 `v2.0` 边界。）*

```ct
// E1 之后 —— 与 `?` 无缝共存，零 ABI 破坏：
match (InternNs::put(s, len)) {
    Result.Ok(buf) => { return buf; }
    Result.Err(_)  => { return (const char *)0; }
}
```

### E2. 纯标签/整数 `match` 降级为 C `switch` + 干净的穷尽尾（P1）
**阻塞点**：每处 `match` 都降级为线性 `if (1 && (_ct_matchN == k)) / else if (...)` 级联（[bootstrap/ct-ast/LirPrint.c:976-1013](../../bootstrap/ct-ast/LirPrint.c#L976-L1013)），丢失跳转表的清晰性/性能，并迫使穷尽 match 之后补死 `return 0;` 尾行来安抚 GCC `-Wreturn-type`。

**设计**：
- 增加谓词 `match_is_switchable(int n)`：无 `if` guard，且每个非通配臂只测顶层 ADT `.tag` 值或标量整数/字符字面量（含 `|` or-模式）时为真。
- 发射干净 C `switch`（作用于 `_ct_matchN.tag`）；对 100% 穷尽且无 `_` 的 ADT `match`，把末臂发射为 `default:`（或当每臂都 return 时追加 `default: abort();` / `__builtin_unreachable()`）——消灭 `OwnershipPlanner.type.ct:528` 与 `LirPrint.type.ct:845` 的死尾 return。
- 顺带清理非 switchable 发射器，使其不再发射冗余 `if (1 && (...))`。

### E3. 简写模式与主语工效（P1）
**阻塞点**：单元变体每臂都要全限定名 + 空 `()`（`LirPrint.type.ct:824` 250 字符行）；主语拒绝内嵌方法调用（D4 切片②）且复合字面量内 `self` 不改写（[dogfooding.md §3.6](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L152)）；match 臂内无法不借 `goto fall;` 早退（`1b0170bce`）。

**设计**：
- **E3a —— 前导点与 0 元简写**：允许 `.Variant(p...)` 作为 `T.Variant(p...)` 的简写（零歧义——`.` 不可能是变量名开头）；允许 0 元单元变体省略 `()`。
- **E3b —— 修复主语类型推断与复合字面量内 `self`**（方法调用上的成员/解引用链在 `parse_match` 内解析静态类型；发射器下钻 `N_COMPOUND`）。
- **E3c —— 可选的臂内早退工效** *（决策项）*：带标签 `break`（`'m: match`）或 match 表达式化/辅助函数提取。**不得**重载裸 `break`（与外层循环的 `break` 冲突——Rust 语义教训）。

### E4. `const char *` / `Str` / `String` 的字符串字面量模式（P2）
**阻塞点**：字符串字面量模式被硬错（`StmtMatch.type.ct:1689-1693`），**90 条 `strcmp` 链（196 分支）**无法 match 化。
**设计**：`pat_classify` 增加 `PAT_K_CSTR` / `PAT_K_STR`；要求末尾一个无 guard 的 `_` 臂（开集）。降级：`const char *` → `(_ct_matchN != 0 && strcmp(_ct_matchN, "lit") == 0)`（NULL 安全）；`Str`/`String` → `(_ct_matchN.len == L && _ct_matchN.ptr != 0 && memcmp(_ct_matchN.ptr, "lit", L) == 0)`（零分配、O(1) 长度拒绝、嵌 NUL 安全）。同时满足 `SH-194` libc 棘轮。

### E5. 借用绑定（`ref x`）与严格 C99 表达式 `match`（P2）
**阻塞点**：按 `LANG-56`，match 臂中绑定的 owning payload 触发无条件 `retain`+`release`；表达式 `match` 仅限 ADT 主语且发射 GNU `({ ... })`（`SH-189`）。
**设计**：**E5a** `T.Variant(ref x)` 绑定 `const PayloadT *x = &_ct_matchN.u.Variant.f;`（零 retain/release；禁逃逸/变异）；**E5b** 表达式 match 的结果临时量 `_ct_mresN` 提升到外层语句之前（复用 LIR/LowerExpr 既有的临时提升 pass）替代 `({ ... })`，并把表达式 match 开放到整数/字符串/struct/`Option`/`Result` 主语。

### E6. 带类型的 enum 标签值（消灭重复 `#define` 镜像）（P2）
**阻塞点**：7 个 `enum` 全部是零 payload 的 ADT enum，其变体是构造器而非整数常量 → **2,784 份复制粘贴的 `#define` 行**。
**设计**：要么 (a) 让纯单元 enum 获得精确 4 字节 int 表示、可直接存结构体字段（`NodeKind kind;`）并直接比较——**或（更简单的第一阶段）**经 `LANG-15` 把普通 C 风格 `pub enum` 常量导出跨 `import`，**并**允许对普通 C 风格 enum 做**全穷尽性检查**的 `match`——一步消灭全部 2,784 份 `#define` **和** 63 处合成 cast。**（D-78 裁定：(a)，记为 LANG-15 延伸。）**

---

## 3. Wave 1 —— 自举试点：第一批真 payload ADT 与 `else if` 清理

1. **试点 1 —— `selfhost/ct-ast/**` 前 6 个真 payload ADT**（均在 `D-032` 热区之外）：`Warn`（[Diag.h.ct:43](../../selfhost/ct-ast/diag/Diag.h.ct#L43)，9 字段）、`Lrawc`（[LModuleTypes.type.ct:135](../../selfhost/ct-ast/lir/LModuleTypes.type.ct#L135)）、`Lcleanup`/`Tcleanup`、`LowerConfig`（[Lower.h.ct:297](../../selfhost/ct-ast/lir/Lower.h.ct#L297)）、`Tedge`（[TGraph.h.ct:79](../../selfhost/ct-ast/tir/TGraph.h.ct#L79)）。
2. **试点 2 —— `Option`/`Result` + `match` 狗粮化**：[source/Intern.h.ct:166-225](../../selfhost/ct-ast/source/Intern.h.ct#L166-L225) + 一个 `pkg/` 解析器改为返回 `Result<T, E>`/`Option<T>` 并以 `match` 消费（经 E1）。
3. **试点 3 —— 顶部标签 `else if` 链（34 条 ≥3 分支）**：EmitWriters.h.ct:4452-4462/:4074/:3041（消灭 30+ 次冗余 `arena->node(n)` 调用）、EmitHeader.type.ct:155-167（12 路）、EntryWriter.h.ct:1749（6 路）、LowerExpr.type.ct:1407、LirPrint.type.ct:1566/:2673。

## 4. Wave 2 —— 结构清理：巨型结构体、`#define` 镜像与 `strcmp` 链

1. **拆分 `struct Lstmt`**（42 字段 → 公共头 + `enum LStmtBody` payload ADT）：预期 `sizeof` 缩 50~65% + 跨变体字段误用在编译期消灭；同法评估 `Tdecl`(21)/`Texpr`(18)/`Tstmt`(15)/`Lexpr`(12)/`Lblock`(23)，每切片后度量自举峰值 RSS 与构建时间。
2. **消灭 2,784 份 `#define` 镜像（经 E6）**；保持 `D-032`（`struct Node` 仍是平铺池结构，仅 `int kind` → `enum NodeKind kind`，同样 4 字节布局）。
3. **迁移顶部 `strcmp` 分发链（经 E4）**：TBuilder::intrinsic_class（40）、ExprTypeParse::is_type_word（34）、ExprTypeTextNs::tscalar（31）、Driver::parse_head（29）、PkgInstall::install_main（23）等。

## 5. Wave 3 —— 诚实治理与棘轮度量（`tools/dogfood_metrics.py`）

升级为注释/字符串剥离 + 5 信号：`synthetic_match_cast`（只降，63→0）、`tag_elseif_chains`（只降，34→≤5）、`tag_define_copies`（只降，2784→0）、`payload_adt_enums`（只升，0→≥8*）、`payload_match_arms`（只升，0→≥50）。*D-78 修正：目标 ≥6（与 6 试点一致）。

## 6. 验收标准与验证策略

- `ACC-ADT-1` E1：语句与表达式 match 均可匹配内建 Option/Result；`?` 正常；owning payload ASan 干净；存量 golden 逐字节不变。
- `ACC-ADT-2` E2：纯标签/整数 match 发射 C `switch`；穷尽 ADT match 在 `-Wall -Wextra -Werror=return-type` 下无死尾 return；check-warnings 0。
- `ACC-ADT-3` E3：`.Variant`、0 元省略、方法调用主语、复合字面量内 self 均过正负例测试。
- `ACC-ADT-4` E4：`const char *`/`Str`/`String` 字符串模式（NULL + NUL 安全），ASan/UBSan 干净。
- `ACC-ADT-5` E5：`ref x` 零 retain/release，变异/逃逸被拒；表达式 match 在 `-std=c99 -pedantic` 下编译。
- `ACC-ADT-6` Wave 1–2：度量阈值达标、seed 两轮逐字节一致、check-all 绿、RSS 无回归。

## 7. 排序、风险与待决事项

- **排序**：Wave 0（E1–E3）作为 `SH-195` 后的专门编译器窗；E4/E5 与 `SH-189`/`SH-194` 天然配对；Wave 1–2 在 seed 重引导把 Wave 0 促升进 `bootstrap/ct-ast/` 后逐切片执行。
- **风险**：自举分阶时滞（缓解：Wave 0 与 Wave 1 严格分提交）；巨型结构体拆分回归（缓解：Wave 2 以 Wave 1 的小结构体先证 payload ADT 为前提，每切片度量 RSS）。
- **待决**：E1 方案 A vs B；E3a `.Variant` vs 裸名；E6 (a) vs (b)；范围是否 Wave 0 先行。**（USER 已裁定，2026-12-25 D-78：A / `.Variant` / (a) 归 LANG-15 / Wave 0 先行，E5 并 LANG-56，E4 挂 SH-194 协同，排期走选项三。）**
