---
id: lang73-multi-impl-meaning
head: 5dccc277e
round: 1
---

# battle/lang73-multi-impl-meaning 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争议最终收敛成什么

两席各自往前走了一步，结果是**原争点的两个选项都站不住**：

- 主张席（A：按文件 impl 数）——推对了「拆的是文件」；
- 反对席（B 被否，提出 C：按跨单元共享度）——推对了「`.trait.ct` 里没有 impl」。

**决定性事实**（本席亲跑，`Parser.h.ct` 只读）：

```c
/* .trait.ct: "a .trait.ct unit may only declare traits"  <- 只放行 tok_is("trait") */
/* .type.ct : "a .type.ct unit cannot define a function"  <- 只禁自由函数定义 */
```

`impl T for X` 既不是 `trait` 声明、也不是自由函数：
- 放不进 `.trait.ct`（第一条硬错）；
- **可以**留在 `.type.ct`（第二条不拦）。

所以「拆 `.trait.ct`」搬的**是 trait 声明，不是实现**。A 与 B 都假定搬实现，双双失准。

## 2 对方案 C 的检验

反对席的 C（按「trait 是否被跨单元引用」判定）我实测了：

```console
声明 trait: 181
被多处使用(>=3 次提及): 181
只在声明处出现: 0
```

**181 个 trait 全部被多处提及，无一例孤立。** 该判据没有区分度——
按它判，181 个 trait 全都要独立成 `.trait.ct`，比 A 的 20 个还激进。

**C 不可采。**

## 3 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 原文关键词 | D-36 用「多实现**文件**」；LANG-73 用「`.trait.ct` **只含 trait 声明**」。两处指向不同层面：前者说**哪些文件要动**，后者说**动完是什么样** |
| J-2 | `.trait.ct` 白名单粒度 | **按文件内容**（`tok_is("trait")`）；不是按 impl 数 |
| J-3 | 两读法的拆分件数 | A=20，B=1；C 实测无区分度（181） |
| J-4 | `.trait.ct` 会不会空转 | 按 A 拆，20 个单元各产出一个装 trait 声明的 `.trait.ct`，**不会空转** |
| J-5 | 编译器按哪种实现 | **已实现**：`.trait.ct` 只许 trait 声明、`.type.ct` 只禁自由函数（`Parser.h.ct:1131`、`:5034`） |

## 4 裁定

**采 A（按文件），并补一条实现细则。**

理由：J-5 证明编译器已按「文件内容」判定；A 是唯一与之自洽的读法——
它拆的是**声明**，实现留在 `.type.ct`，正好落在两条白名单的缝隙里。
B 与 C 都要求搬实现，在编译器规则下不成立。

### 裁定二：拆分动作的准确定义（这条是本裁决的主要产出）

> 对一个含 ≥2 个 trait 实现的 `.h.ct` 单元：
> **把该单元内声明的 `trait` 块移入 `.trait.ct`；`impl T for X` 与类型声明全部留在 `.type.ct`。**

这解释了为什么「单实现 trait 可以内联」——单实现时，把 trait 声明搬出去没有收益
（`.type.ct` 里本来就只多几行声明）。而多实现单元里 trait 声明数量可观，
外置能让契约层独立。

### 裁定三：**不得**为每个 trait 建一个文件

A 的 20 个拆分件 = 20 个单元各产出**1 个** `.trait.ct`，不是 181 个文件。
反对席担心的碎片化在 A 下不发生（主张席 E5 的回应成立）。

## 5 未消解

- **`.trait.ct` 的 import 白名单语义尚未验证**：LANG-73 说它「依赖数据放行、
  依赖行为硬错」，但本席未查 `types.tsv` 在该检查中如何被使用（J-2 只查了
  顶层 token 白名单，没查 import 白名单）；
- 本裁定**未验证**按 A 拆完 20 个单元的真实编译结果（只在 `SymRows` 小样本上验过拆分可行性）；
- A 的一个副作用未评估：`Symbols.h.ct` 拆出 `.trait.ct` 后，其 16 个 trait 声明
  与 17 个 impl 分居两个文件，**impl 所在文件必须 import `.trait.ct`**——这会增加 import 边。

## 6 对普查工具的直接影响

`--by-target` 的 20 个 `split-trait` 分类**维持不变**（判据是 impl 数 ≥2，与 A 一致）。
无需改工具，但 README/报告里要按本裁定的准确定义说明「拆什么」——
先前写「拆出 trait 实现」是错的，应为「拆出 trait 声明」。

- 裁决：EDITOR（本会话席位）
