# battle/lang73-trait-per-type 反对席（REQ）— 采甲：trait 用裸基名

## 立场摘要

反对乙。`ScopeTraits` 这个基名造了一个**并不存在的实体**——仓库里没有叫 `ScopeTraits`
的类型，它只是 `Scope` 的契约。文件名应当对应真实存在的东西。

我主张**采甲**：`.trait.ct` 用**宿主类型的裸基名**（`Scope.trait.ct`），
而 `.type.ct` 保持「一个包一个」（`Symbols.type.ct` 装该包全部类型与实现）。
这样 `Scope` 这个基名只出现在一个文件上，互斥不变量满足。

## E1 — 命令与原始输出

主张席的 J-1 实验我复现了，结论一致——但**他的实验只证了一半**：

```console
$ ls test/modules/lang73_trait_unit/lib/
base.h.ct
names.trait.ct
```

这个夹具说明：**trait 文件的基名可以与类型完全无关**（`Base` 类型在 `base.h.ct`，
trait 在 `names.trait.ct`）。既然无关也行，凭什么非要加 `Traits` 后缀去**假装**它相关？

## E2 — 锚点

- **【支持甲】** `test/modules/lang73_trait_unit/lib/base.h.ct` 与 `names.trait.ct`：
  类型与 trait 分居两个文件、**基名无关联**——这是仓库里**唯一**的 `.trait.ct` 实例；
- **【支持甲】** `selfhost/ct-ast/grammar/Parser.h.ct:1143`：
  `.trait.ct` 的白名单是 `tok_is("trait")`——它只关心**文件里装什么**，不关心**文件叫什么**。
  命名规则没有编译器层面的强制力；
- **【不利于甲，承认】** `Scope.trait.ct` 与 `Scope.type.ct` 若同时存在仍会撞互斥，
  所以甲必须配合「类型层不分文件」——即 `Symbols.type.ct` 一个包一个文件；
- **【不利于乙】** `ScopeTraits` 在全仓不存在该类型名，是臆造的实体。

## E3 — 可证伪预测

若甲正确：

1. 拆完 `symbols/` 下只会有 `Symbols.type.ct`（一个包一个）+ `Scope.trait.ct`
   `TypeTable.trait.ct` 等多个 trait 文件；
2. 不会出现 `Symbols.type.ct` 与 `Symbols.trait.ct` 同基名并存（因为包级 trait 不存在）。

预测 1 有个风险：`Symbols` 包里 16 个 trait 意味着 16 个小文件，
加上类型层 1 个大文件——**目录会碎**。这一点我承认。

## E4 — 代价量化

| 方案 | 文件数（symbols/） | 互斥 | 命名真实性 |
| --- | --- | --- | --- |
| 甲 | 1 类型 + 16 trait = 17 | ✅ | ✅ 基名都是真实类型名 |
| 乙 | 1 类型 + 16 trait = 17 | ✅ | ❌ `ScopeTraits` 不真实 |
| 丙 | 16 对 = 32 | ❌ 需推翻裁定 | ✅ |

甲与乙文件数相同，差别只在命名真实性。

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：「甲让 `Scope` 这个类型一半在这里、一半在那里，边界不直观。」

**这个批评成立**，但乙并不更好：`ScopeTraits.trait.ct` 里的 `ScopeTraits` 让人以为
存在一个叫 `ScopeTraits` 的类型，去仓库里搜会**搜不到**。这是一种**主动误导**，
比「实现散在包文件里」更糟——后者只是不直观，前者是让人以为存在不存在的东西。

**我的替代建议**：若坚持「文件与类型一一对应」，那就必须采**丙**（放宽互斥，
允许 `Scope.type.ct` + `Scope.trait.ct`）。丙才是 OO 精神的正解，
只是它需要 USER 重新裁定 12:35 那条不变量。

**所以真正的选择是**：
- 要么接受「命名不完美」（甲：裸基名 + 包级 type 文件）；
- 要么去请用户放宽互斥（丙，最理想但需新裁定）；
- **乙是两头不讨好的中间态**：既造了假实体，又没换来真正的「一类型对两文件」。

## 关于 `FieldRowOps`

主张席已指出它有双宿主。在甲之下这个问题的答案更自然：
trait 文件用**它自己的能力名**——`FieldRow.trait.ct`。因为 `.trait.ct` 的基名本来
就**不需要**对应宿主类型（夹具已示范 `names.trait.ct`）。

乙把「基名 = 宿主类型名」当规则，才需要为多宿主开例外；甲不需要例外。

- 席位：REQ（本会话席位；单会话偏离见 `question.md`）
