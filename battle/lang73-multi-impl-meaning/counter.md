# battle/lang73-multi-impl-meaning 反对席（REQ）— A 与 B 都不对，规则是第三样

## 立场摘要

我不支持 A 也不支持 B。查编译器实现后发现：**两读法共有的前提是错的。**

A 和 B 都假定「拆 `.trait.ct` = 把 trait 实现搬过去」。但编译器规定
**`.trait.ct` 只能有 `trait` 声明，连 `impl` 都不允许**。所以拆出去的从来不是实现，
是**声明**。

## E1 — 命令与原始输出

`selfhost/ct-ast/grammar/Parser.h.ct:1131-1143`：

```c
/* LANG-73: a `.trait.ct` unit is the shared contract layer. Its
   top-level whitelist is the trait declaration (imports, `namespace`
   and preprocessor lines are handled by the program loop before
   `top_decl`); everything else is refused here. */
if (ul > 9 && strcmp(PsUtilNs::path() + ul - 9, ".trait.ct") == 0
    && !(stream.peek() == T_ID && stream.tok_is("trait")))
    return sem_error(..., "a .trait.ct unit may only declare traits", ...);
```

**白名单是 `tok_is("trait")`**——只有 `trait` 这一个 token 被放行。
`impl` 不是 `trait`，会被这条硬错拦下。

同文件 `5034-5043`：

```c
/* LANG-73: a `.type.ct` unit is the pure-type layer; a file-level
   function DEFINITION is a hard error with zero exemptions. */
if (...strcmp(..., ".type.ct") == 0)
    return sem_error(..., "a .type.ct unit cannot define a function", ...);
```

只禁**自由函数定义**——`impl` 里的方法不是自由函数，所以 trait 实现可以留在 `.type.ct`。

## E2 — 锚点

- **【核心】** `.trait.ct` 白名单 = `trait` 声明；`.type.ct` 只禁自由函数。
  合起来的意思是：**实现留在 `.type.ct`，声明可以去 `.trait.ct`**；
- **【支持我】** LANG-73 卡原文：「`.trait.ct` **只含 trait 声明**」——逐字吻合，不是「含 trait 及其实现」；
- **【反对 A】** A 说「一个文件有 ≥2 个 impl 就拆」，但拆出去的文件里放不下 impl，
  所以 A 描述的拆分动作在编译器规则下**不成立**；
- **【反对 B】** B 说「一个 trait 被多类型实现就拆」，同样把「实现」当成了搬迁对象；
- **【对主张席补充】** 主张席 E1 引的那段代码，他自己只看到「只许 trait 声明」支持 A，
  但没意识到「只许 trait」**排除了 impl**——这是同一段代码的更进一步结论；
- **【不利于己方，必须承认】** 我的方案 C（按共享度）**无法实施**：
  `selfhost/ct-ast/symbols/Symbols.h.ct:130` 起共 181 个 trait 声明，
  实测**全部**被多处提及、无一孤立，该判据没有区分度。C 作废。

## E3 — 可证伪预测

若我的读法成立：

1. 一个 `.trait.ct` 单元里**永远不会有 `impl`**；
2. 因此「拆哪些 trait」的判据不是「实现数」，而是「**这个 trait 的声明是否被其它单元共享**」——
   共享才有必要独立成契约层，只在本地用就内联在 `.type.ct`；
3. 若按 A 拆 20 个，会有 19 个单元拆出的 `.trait.ct` 里装的是本地 trait 声明，
   编译能过（只有 trait 声明），但**对契约共享没有任何收益**，纯属摊薄。

预测 3 可检验：拆完后统计有多少 `.trait.ct` 被 ≥2 个单元 import。若多数只会被 1 个
单元 import，证明拆错了。

## E4 — 代价量化

| 方案 | 拆出单元 | `.trait.ct` 内容 | 若错的后果 |
| --- | --- | --- | --- |
| A | 20 | 本地 trait 声明（impl 留在 type） | 19 个空转的契约层 |
| B | 1 | `FieldRowOps` 声明 | 几乎不产生 `.trait.ct` |
| **C（本席）** | **按共享度定** | 被多单元 import 的 trait 声明 | 需要普查「trait 被几个单元引用」 |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：「`ModuleBoundary` 把四后缀当互斥形态，所以拆文件是核心动作」。

**这个前提我接受，但结论不同**：把 `.h.ct` 拆成 `.type.ct` + `.trait.ct` 确实是核心动作，
但拆的是**类型与契约分离**（declaration vs definition），
不是「按 impl 数量切块」。

主张席的 A 方案会让 `Symbols.h.ct` 拆成 `.type.ct`（52 个类型 + 17 个 impl）
+ `.trait.ct`（16 个 trait 声明）。这在编译器规则下**完全合法**，
而且看起来正是提案想要的「契约层」——所以 A 不是荒谬的，
只是它把**所有** trait 声明都外置了，包括只在本单元用的。

**正确的判据应当是**：trait 声明是否被其它单元引用。这正好回到 LANG-73 的
`.trait.ct` import 白名单语义（跨单元依赖契约层）。

## 我的建议裁定

**A 和 B 都不采，改为按「trait 声明是否被跨单元引用」判定。**
但这需要一条**当前数据里没有的普查项**：每个 trait 被多少个单元 import。

若判定席认为这超出本次 battle 范围，退而求其次应采 **A**——
它是两读法中唯一与「`.trait.ct` 只含声明」自洽的：拆出去的是声明，实现留在原地。

- 席位：REQ（本会话席位；单会话偏离见 `question.md`）
