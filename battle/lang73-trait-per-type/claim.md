# battle/lang73-trait-per-type 主张席（DEV）— 采乙：宿主类型名 + Traits 后缀

## 立场摘要

USER 的两条指示——「一个 trait 一文件」与「基名用宿主类型名」——在**当前 loader 下不可兼得**。
我主张**采乙**：`.trait.ct` 的基名用 `<宿主类型名>Traits`，与宿主类型的 `.type.ct` 不同基名。
这满足互斥不变量，同时最大限度保留了「契约跟着宿主类型走」的 OO 语义。

## E1 — 命令与原始输出

**J-1 实测（本席构造最小用例）**：

```console
$ cat > Foo.type.ct   # namespace lib; pub struct Foo { int v; }
$ cat > Foo.trait.ct  # namespace lib; pub trait FooOps { int get(); }
$ ct build --emit-c -I test/m test/m/main.ct -o out
error: import 'Foo' is ambiguous: both test/m/Foo.type.ct and test/m/Foo.trait.ct exist
```

**「宿主类型名做基名 + 一 trait 一文件」直接违反 USER 12:35 的同基名互斥裁定。**

## E2 — 锚点

- **【决定性】** `selfhost/ct-ast/build/ModuleBoundary.h.ct:348`：`nh > 1` 即判歧义，
  与 12:35 裁定一致；上面的实测复现了它；
- **【支持乙】** `test/modules/lang73_trait_unit/lib/` 的夹具正是这个形态：
  `base.h.ct`（类型）+ `names.trait.ct`（trait），**不同基名**；
- **【不利于乙，我承认】** 夹具用的是 `names` 这种「按内容命名」，不是 `<类型名>Traits`。
  乙是在夹具基础上的**规范化**，不是照搬；
- **【对丙的分析】** 丙（放宽互斥）最合 OO 直感，但**直接推翻 USER 12:35 的裁定**，
  且需改 loader。本席无权限推翻用户裁定。

## E3 — 可证伪预测

若乙正确：

1. 按乙拆完，`symbols/` 下会出现 `ScopeTraits.trait.ct`、`TypeTableTraits.trait.ct`、
   `BareTableTraits.trait.ct`……同时保留 `Symbols.type.ct`；
2. 不出现任何 `X.type.ct` 与 `X.trait.ct` 同基名的组合（门禁可查）。

预测 2 是可机械验证的——`lang73_census.py` 可以加一条同名冲突检查。

## E4 — 代价量化

| 方案 | 互斥 | OO 语义 | 改动量 |
| --- | --- | --- | --- |
| 甲（裸基名，类型层不建同名） | ✅ | 中——契约名直指类型，但实现散在别处 | 小 |
| **乙（类型名 + Traits）** | ✅ | **较高**——契约名仍指向类型，且文件独立 | 小 |
| 丙（放宽互斥） | ❌ 需推翻裁定 | 最高 | 大（改 loader + 推翻 USER） |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「`ScopeTraits` 这个基名造了一个并不存在的概念——没有叫
`ScopeTraits` 的类型，它只是 `Scope` 的契约。文件名应当对应真实存在的实体。」

**我承认这一点是痛处。** 但它指向的是「用户的两条指示本身有张力」，
不是乙的独有问题：

- 甲（`Scope.trait.ct` + 实现散在 `Symbols.type.ct`）同样造了一个不直观的边界——
  `Scope` 这个类型一半在这里、一半在那里；
- 丙则需要用户收回 12:35 的裁定。

**乙是三方里代价最小的**：它只多加一个 `Traits` 后缀来满足互斥，
语义上「这是 Scope 的契约层」仍然成立。

**若判定席认为丙更合理**，那需要的是**用户重新裁定互斥不变量**，
不是本 battle 能决定的范围——我会把这条作为「需要用户裁定」写进建议。

## 关于 `FieldRowOps` 双宿主

16 个 trait 对应 17 个 impl，`FieldRowOps` 被 `StructDef` 与 `StructTmpl` 同时实现。
按乙：

- 「一个 trait 一文件」→ `FieldRowOps` 只该有一个文件；
- 「基名用宿主类型名」→ 它有两个宿主，**没有唯一的宿主类型名**。

**这一条乙也答不了。** 建议该 trait 用能力名：`FieldRowTraits.trait.ct`。
这也是判据 J-5 的答案：**规则需要一条「多宿主 trait 用能力名」的例外**。

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
