# Claude 评审：selfhost 编译器的 ADT / `match` 采纳分析

> **来源**：Claude（外部评审，英文原稿存档见
> [2026-12-25-claude-adt-match-analysis-en.md](2026-12-25-claude-adt-match-analysis-en.md)）
> **基线**：`HEAD` `e3d240ade`（`v1.9.0-121-ge3d240ade`，编译器 `ct-ast v1.9.0`，由 `bootstrap/ct-ast` 构建）
> **性质**：只读分析，未改动任何仓库文件；计数剥离注释与字符串字面量，为正则近似（量级可信）。
> **与既有材料的关系**：与 antigravity 分析报告（[2026-12-25-external-adt-match-analysis-zh.md](2026-12-25-external-adt-match-analysis-zh.md)）
> 及其 proposal（[2026-12-25-external-adt-match-proposal-zh.md](2026-12-25-external-adt-match-proposal-zh.md)）
> 同基线、同主题；核心数据与建议高度收敛，另有三条独立新论断（见文首核对注）。
>
> **2026-12-25 仓内核对注**（译稿落库时逐项验证）：
> ① §5.3「违约承诺」成立：[language-spec §4.75 L4101](../language-spec.md#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部) 原文确为
> 「视图是过渡拼写，v1.2 的 Typed IR 把节点树本身改成 ADT 后可直接匹配」，而 TIR/LIR 实际照抄扁平行设计。
> ② §5.2「D32 出处」成立：[D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md) 实为 C 边界 manifest 豁免决策，与节点池无关；
> 「D32」实出自 [v0-PH-9 卡](../phases/v0-PH-9/card.md)「节点形状（D32）」与 phase9-review——
> antigravity 两份文档同样把 D-032 误引为 arena 布局契约。
> ③ §5.2 引文成立：[dogfooding.md L42](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L42) 与
> [s8b-remaining-construction.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md#L14) 均写明
> 「节点池 `kind` 不改 ADT（D32 布局契约不动）」。

## 1. 底线结论

selfhost **确实在用** `match`，但只把它当作**对 C 风格 enum 的穷尽 `switch`**。让 ADT 物有所值的部分——
**带载荷的变体 + 模式解构**——在 118,654 行里用了 **0 次**。编译器仍在手工编码每一个真实的和类型：
`int kind` + 通用槽（`a/b/c/d`、`target_a/target_b/target_key`）+ `#define` 常量。

根因有三，从大到小：
1. **一条政策锁**：「不改节点池 / `kind` 为 ADT」被列为非目标，且验收门禁只允许同类等价的微替换。
2. **一个违约承诺**：Typed IR 本应改成 ADT，实际也建成了扁平 `int kind` 行。
3. **真实的语言缺口**：内置 `Option`/`Result` 不可匹配、emit 侧有锐边、从 `int` 转换"视图"时无检查。

## 2. 度量

| 指标 | 数量 |
| --- | ---: |
| `enum` ADT 声明 | 7 |
| ……**带载荷**的变体 | **0** |
| 带参数的 ADT 构造器（`T.V(x)`） | **0** |
| 绑定载荷值的 match 臂 | **0** |
| 表达式 `match`（`yield`） | **0** |
| `match` 语句总数 | 75 |
| ……对 int→ADT"视图" `(XKind){ .tag = k }` 的 | 63 |
| ……对裸 `int` 字面量模式的 | 12 |
| ……带 `_` 通配臂的 | 61（约 81%） |
| `.kind ==/!= X_*` 比较 | 443 |
| `k/nk/kind ==/!= X_*` 比较 | 1,127 |
| `else if` | 783 |
| 整数 `#define` 常量 | 3,604 |
| ……其中 `#define N_*`（节点 kind），散布 48 个文件 | 1,357 |
| 含 `int kind;` 字段的结构体 | 35 |
| `return -1;` 哨兵 | 3,169 |

全部 7 个 ADT 都是无载荷的标签清单：`NodeKind`（[Arena.type.ct:34](../../selfhost/ct-ast/ast/Arena.type.ct#L34)）、
`TExprKind`/`TStmtKind`（[TModuleTypes.type.ct](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L115)）、
`LExprKind`/`LStmtKind`（[LModule.type.ct:216](../../selfhost/ct-ast/lir/LModule.type.ct#L216)）、
`OwnDecision`/`OwnPlaceKind`（[OwnershipPlanner.type.ct:137](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct#L137)）。
按语言自己的规则（D84-1），它们只因每个变体后面的空 `()` 才算 ADT。

match 的分布：`emit` 37、`semantics` 11、`tir` 9、`grammar` 8、`lir` 7、`diag` 2、`cli` 1。
`grammar/` 做了 205 次 `kind` 比较却只有 8 个 match。

## 3. 代码实际的样子

**手工和类型仍是常态。** 一个清晰的例子是 TIR 的调用目标：

- [Texpr](../../selfhost/ct-ast/tir/TModuleTypes.type.ct#L85-L109) 携带 `target_kind`、`target_a`、`target_b`、
  `target_key`。哪些字段有意义取决于 `target_kind`。这就是手写的载荷 ADT：
  `Direct(int fn) | Var(int v) | Virtual(key, slot) | Builtin(…) | …`。
- `RT_*` 编码在三个文件里各自 `#define`（[LowerExpr.type.ct:96](../../selfhost/ct-ast/lir/LowerExpr.type.ct#L96-L102)、
  [LowerTypes.type.ct:60](../../selfhost/ct-ast/lir/LowerTypes.type.ct#L60)、
  [LirExpect.type.ct:72](../../selfhost/ct-ast/lir/LirExpect.type.ct#L72)）。
- [TModule.type.ct:779](../../selfhost/ct-ast/tir/TModule.type.ct#L779) 对裸字面量 `0 … 8` 做 match
  且以 `_ => { }` 收尾，既没有名字也没有穷尽性。
- AST 的 `Node`（[Arena.type.ct:121](../../selfhost/ct-ast/ast/Arena.type.ct#L121)）同理：
  `int kind` + 无类型槽 `a b c d aux num`，每个 kind 下槽位的含义只靠"节点构造处"的注释记录。

**"视图"惯用法。** 一个典型的 match（[Memory.type.ct:355](../../selfhost/ct-ast/semantics/Memory.type.ct#L355)）：

```ct
k = (*self->arena->node(e)).kind;          // 必须先绑定到局部变量（锐边）
match ((NodeKind){ .tag = k }) {
    NodeKind.NK_VAR() => { return 1; }
    NodeKind.NK_MEMBER() | NodeKind.NK_ARROW() => { … (*self->arena->node(e)).a … }
    _ => { }
}
```

每个臂随后回身伸进无类型的 `.a/.b/.text2` 槽。丢了两样东西：类型系统永远不知道槽位含义；
`_` 臂把穷尽性也扔掉了。

## 4. 现有惯用法的隐患（已验证）

1. **越界 tag 会静默跑进最后一个臂。** `match` 被 emit 成 `if/else` 链，末臂是裸 `else`，
   因为穷尽性在解析期就"证明"了。而从任意 `int` 构造的视图会打破这个证明。我用 seed 构建的编译器实测过：
   `match ((K){ .tag = raw })`（变体 `A, B, C`，`raw = 99`）**返回了 C 的值（2）**。没有诊断，没有陷阱。
2. **三份真相源。** 每个 kind 同时存在于：`#define N_*`（逐单元复制）、ADT 变体清单、
   以及一个外部同步检查（`p88_emit`、`tools/lower_kind_check.py`）。tag == 编号的不变量靠工具维系，不靠语言。
3. **通配臂抵消了主要收益。** 约 81% 的 match 带 `_`，新增节点 kind 不会在这些位置报错。
   可选的 `--types` lint（R84-2）只报告*多余的*通配，对视图类型上的通配不告警。
4. **workaround 还在代码里。** 方法体内复合字面量中的 `self` 不被改写，主语必须先绑定到局部变量。
   [Memory.type.ct:434](../../selfhost/ct-ast/semantics/Memory.type.ct#L434) 的注释记录了这一点。

作为对照，同一探测用载荷 ADT（`Tgt.Virtual("x", 3)` 以表达式 `match` 匹配）编译运行均正确。
**特性本身是好的；selfhost 只是没有用它。**

## 5. 根因

### 5.1 历史：引导链编不了 ADT
在 `v1-PH-0` seed 切换之前，L2 引导链编译不了 ADT/`match`（battle/p88-emit-match：
「语法新特性在引导链支持前不得写进 ct-ast 源码」）。所以在编译器数据模型定型的那段时间
（PH-84…88），selfhost 源码里**禁止**用 ADT。PH-87/88 转而把代码切成
「一次判别式读取 + 每 kind 一个函数」，并设计成日后可"机械化替换"为 `match`。
这正是 v1-PH-0 S0.5 发生的事，其产物就是无载荷的视图。

### 5.2 政策：一条立足在薄弱锚点上的非目标
- [dogfooding.md §2 D4 / §4](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#L42) 与
  [s8b-remaining-construction.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md#L14) 写明：
  「节点池 `kind` 不改 ADT（D32 布局契约不动）」。
- 「D32」不是 `D-xxx` 决策（[D-032](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-032.md) 讲的是 C 边界 manifest）。
  它上溯到一个 phase-9 评审项（「节点表示（D32）：struct Node 池 + kind」，见
  [v0-PH-9 卡](../phases/v0-PH-9/card.md)）。一个 2 年前的设计选择被当作冻结契约引用，
  而在 ADT 出现后从未重新裁定过。
- D4 随后被收窄为「只转同主语、≥3 臂的 `else if` 链」。最多把链变成视图，**不可能引入载荷**。

### 5.3 违约承诺：Typed IR 本应是那个 ADT
[language-spec §4.75](../language-spec.md#475-发射器的判别式切片与自举不动点轮数v0-ph-88实现内部) 写着：「视图是过渡拼写，v1.2 的 Typed IR
把节点树本身改成 ADT 后可直接匹配。」然而 TIR/LIR（更晚、从零新写）照抄了扁平行设计。
`Texpr`/`Tstmt`/`Lexpr` 用 `int kind` + `kids[]` + 通用 `aux/num/text/target_*`，
`TExprKind` 又一次只是"类型化视图"（S10/SH-126 B4 注释）。TIR/LIR 是**绿地代码**，
"D32"论证根本不覆盖它，而用 ADT 的机会没有被抓住。

### 5.4 验收机制奖励微替换
每个切片必须保持用户语料 C 逐字节不变、过两轮 seed 不动点、重钉 `p85`/`p88` 与 emit 尺寸预算、
每切片只动一个域。此前的分析（[2026-11-30-selfhost-dogfooding-analysis.md §4.1](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md)）
对容器与字符串得出过同样结论：「口径问题，不是执行问题」。载荷 ADT 会改结构布局、触及约 1,100 处
`.a/.b` 访问。在这些规则下它几乎不可能过闸。

### 5.5 让 ADT 不那么有吸引力的语言与实现缺口
| 缺口 | 对 selfhost 的影响 |
| --- | --- |
| 内置 `Option`/`Result` 是 struct，**不可匹配**（§4.73 S6 边界） | 编译器最常见的和类型（查表命中/未中、成功/失败）用不了 `match`，代码退回 `-1` 哨兵（3,169 处）与 `int *out` 出参 |
| int→ADT 视图**无受检转换** | 视图惯用法不安全（§4 第 1 条），也没有 `T.from_tag(k)` / `try_from` |
| `match` emit 成 `if/else` 链而非 `switch` | 热路径上 84 臂分发是线性比较链，除非 C 编译器把它转回去；这也是静默末臂落空的来源 |
| 复合字面量 `self` 锐边；`return` 复合字面量缺 unit 前缀 | 额外摩擦；主语必须先绑定局部变量 |
| 模式不能穿透指针载荷；or-模式只在同偏移下绑定非整数；带 guard 就把整个函数打回 AST 缝 | 面向指针密集树的模式能力弱 |
| 拥有型载荷走 retain/release「浅共享」 | 对热 IR 行的（未度量）开销感知；两方向都没有数据 |
| 表达式 `match` 只限 ADT 主语，臂内无 `defer`/`own` | 适用面更窄 |

## 6. 载荷 ADT 在哪里真正划算（排序）

| # | 候选 | 理由 | 风险 |
| --- | --- | --- | --- |
| 1 | `Texpr` 调用目标（`target_kind/a/b/key`，`RT_*` ×3 文件） | 真实的和类型、每变体有自己的字段、局部于 `tir`/`lir`；不影响用户 golden | 低 |
| 2 | `OwnDecision` / 所有权计划结果 | 需要额外数据的决策（哪个 var、哪个 temp）目前挂在 enum 旁边 | 低–中 |
| 3 | 新的 TIR/LIR 行 kind | 绿地；§4.75 说好的 ADT 去处 | 中（布局、seed） |
| 4 | 可失败查找（`-1` / `int *out`） | 需要内置 `Option`/`Result` 先可匹配（或用户声明的 `Option<T>` 遮蔽，S6b） | 中 |
| 5 | AST `Node` | 收益最大，但约 1,100 处槽位访问加 arena 布局 | 高；只有在"D32"问题重新裁定之后 |

## 7. 建议（每条在改代码前都需要用户确认）

1. **语言优先，便宜且安全。** (a) 从 int 到视图的受检转换（越界 tag 落陷阱或 `_` 臂，而不是最后一个变体）。
   (b) 让内置 `Option`/`Result` 可匹配（`Some(v)`/`None()`、`Ok(v)`/`Err(e)`）。
   (c) 修复合合字面量 `self` 锐边。
   (d) 可选：当无臂包含针对外层循环的 `break`/`continue` 时，对 tag 分发 emit `switch`。
2. **把"D32"非目标重新裁定为正式的 `D-xxx` 决策**：要么用今天的理由（缓存局部性、arena 下标、迁移成本）
   予以确认，要么收窄到仅 AST 池、明确放行 TIR/LIR 中的载荷 ADT。
3. **试点一个载荷 ADT**：候选 #1（调用目标）。度量 LOC、消灭的 `#define` 数、生成 C 尺寸与编译时间，
   为扩大或否定提供真实数据。
4. **棘轮**：在狗粮度量中加 `payload variants ≥ N`，再加一条 lint：对视图类型 match 上的 `_` 告警，
   使新增 kind 不再静默落入通配。
5. **新代码规则**：任何新的 IR 行"kind"必须声明为 ADT；不得新增 `#define X_*` kind 族。
