# battle/fieldrow-trait-basename 主张席（DEV）— 采甲：`FieldRowOps.trait.ct`

## 立场摘要

**采甲。** 规范命名锚定是 USER 同日裁定的**成文权威**（「基名 = trait 名」），
D-38 那句 `FieldRow.trait.ct` 与它括号里的「基名=trait 名」**自相矛盾**，
按成文规则应取 `FieldRowOps.trait.ct`。

同时：**现有夹具 `names.trait.ct` 必须一起改**——它违反了两条规范。

## E1 — 命令与原始输出

**规范（权威）：**

```console
$ sed -n '227,229p' docs/language-spec.md
必须独立 `.trait.ct`。**命名锚定**（USER 2026-12-17）：`.trait.ct` 的 trait 名必须与文件
基名一致（`Foo.trait.ct` 内恰为 `trait Foo`）；...
```

**D-38（同一句话自相矛盾）：**

> **`FieldRow.trait.ct` 示范迁移**（Symbols.h.ct 的 `FieldRowOps` → 独立
> `FieldRow.trait.ct`，……**基名=trait 名**）

- 文件名写的是 `FieldRow`；
- 括注说「基名 = trait 名」，而 trait 名是 `FieldRowOps`。

**两者不能同时成立。**

**J-4 夹具违反规范（实测）：**

```console
$ grep -c "^pub trait " test/modules/lang73_trait_unit/lib/names.trait.ct
2
$ grep -E "^pub trait " test/modules/lang73_trait_unit/lib/names.trait.ct
pub trait Named {
pub trait ReadsBase {
```

- **两个 trait** 违反「一个 `.trait.ct` 只允许一个 trait」；
- 基名 `names` 与 `Named` / `ReadsBase` **都不一致**，违反命名锚定。

## E2 — 锚点

- **【支持甲，决定性】** `docs/language-spec.md:227-229`——**成文规范**，且是 USER 同日裁定；
- **【支持甲】** D-38 自己的括注「基名=trait 名」，与甲一致、与它的文件名不一致；
- **【排除乙的主要论据】** **J-3**：`FieldRowOps` 是**双实现**
  （`impl FieldRowOps for StructDef` / `for StructTmpl`），D-37 只折叠**单实现** trait，
  **不适用于它**——`FieldRowOps` 这个名字不会因为折叠而消失，所以「将来会改名，
  先叫 FieldRow」的论据不成立；
- **【不利于甲，承认】** USER 口头表述就是「`FieldRow.trait.ct` 也要完成」，
  字面上支持乙。

## E3 — 可证伪预测

若甲正确：

1. 段 0 的示范件是 `FieldRowOps.trait.ct`，内含 `pub trait FieldRowOps`；
2. 若将来加「基名 = trait 名」门禁，该文件通过、`FieldRow.trait.ct` 会被判红。

预测 2 可验证：写一个检查「文件名前缀 == 文件内唯一 trait 名」的门禁，跑一遍即可。

## E4 — 代价量化

| 方案 | 改文件名 | 与规范的一致性 | 门禁风险 |
| --- | --- | --- | --- |
| 甲 `FieldRowOps.trait.ct` | 1 个 | ✅ 完全一致 | 无 |
| 乙 `FieldRow.trait.ct` | 1 个 | ❌ 违反命名锚定 | 将来加门禁即红 |

代价完全相同，差别只在是否守规范。

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「USER 明确说了 `FieldRow.trait.ct`，DEV 无权改写用户的字面指示。」

**我不改写指示，我指出指示内部矛盾。** 用户在同一句里既给了文件名、又给了规则
（「基名=trait 名」），两者冲突。此时应当**按用户自己立的成文规则执行**，
而不是按那句可能是简写或笔误的文件名。理由：

1. 成文规范是 USER 裁定的**一般规则**，适用于全部 175 个 trait；
2. `FieldRow.trait.ct` 是**一次性**的字面表述，更可能是简写（用户在口头说「FieldRow 的
   trait 文件」）；
3. 若按乙执行，示范件本身违反刚立的规则，反而**背离用户的裁定意图**。

**若判定席认为应当按乙**，请同时在裁定里说明「命名锚定对示范件例外」——
否则段 0 之后第一个照规范命名的 trait 与示范件就不一致了。

## 关于夹具

**必须一起改**（J-4 实测它违反两条规范）：

| 现在 | 应改为 |
| --- | --- |
| `names.trait.ct`（含 `Named` + `ReadsBase` 两个 trait） | `Named.trait.ct` + `ReadsBase.trait.ct` |

这正是 D-38 段 0 第 2 项「1a 白名单收紧（一文件一 trait）」要做的。
**若只改 `FieldRow` 不改夹具，"一文件一 trait" 的收紧就没有可验证的样本。**

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
