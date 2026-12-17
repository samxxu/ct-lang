---
id: lang73-trait-per-type
head: 60e3b6437
round: 1
---

# battle/lang73-trait-per-type 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

两席都同意「一 trait 一文件」和「不造不存在的实体」。分歧在**如何绕开同基名互斥**：

- 主张席乙：`ScopeTraits.trait.ct` + `Symbols.type.ct`——不造假的**类型**，但造了假的**名字**；
- 反对席甲：`Scope.trait.ct` + `Symbols.type.ct`——基名都是真实类型名；
- 反对席同时指出**丙（放宽互斥）才是 OO 正解**，本席认同，并实测了它的成本。

## 2 关键实验（本席亲跑）

**J-1：同基名确实不可兼得。**

```console
$ # Foo.type.ct (struct Foo) + Foo.trait.ct (trait FooOps)
$ ct build --emit-c ...
error: import 'Foo' is ambiguous: both test/m/Foo.type.ct and test/m/Foo.trait.ct exist
```

**丙的成本（本席新查）**：`ModuleBoundaryNs::ct_root_find` 的签名是

```c
pub static int ct_root_find(const char *root, const char *rel, char **out,
                 int *is_hdr, int *is_map, char **err)
```

`char **out` **只返回一个路径**。允许 `.type.ct` + `.trait.ct` 并存，就要返回两个，
并改 `Module.h.ct:2099`、`:2158` 等所有调用点。**这是接口级改动，不是一处判定。**

## 3 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 两条指示能否兼得 | **否**。实测同基名报 ambiguous |
| J-2 | 现有夹具用什么形态 | `base.h.ct` + `names.trait.ct`，**基名无关联**——支持甲 |
| J-3 | 甲的 `.type.ct` 装多类型是否违反定位 | 不违反——`.type.ct` 只禁自由函数（`Parser.h.ct:5043`），装多少类型都行 |
| J-4 | 丙的成本与裁定关系 | 推翻 USER 12:35；且 `ct_root_find` 签名要改，波及全部调用点 |
| J-5 | `FieldRowOps` 双宿主 | 甲下自然：用能力名 `FieldRow.trait.ct`；乙下需要开例外 |

## 4 裁定

**采甲（trait 用裸基名），并明确一条命名规则与一条待用户确认项。**

### 裁定一：`.trait.ct` 的基名规则 —— **2026-12-17 12:47 已被规范取代**

本席原裁「基名 = 宿主类型名」（`Scope.trait.ct`），**与随后落地的语言规范冲突**。
规范 §1「类型文件家族」的**命名锚定**是权威：

> `.trait.ct` 的 trait 名必须与文件基名一致（`Foo.trait.ct` 内恰为 `trait Foo`）

即 **基名 = trait 名**，不是宿主类型名：

| trait | 宿主类型 | **规范要求** | 本席原裁定（作废） |
| --- | --- | --- | --- |
| `ScopeCoreOps` | `Scope` | `ScopeCoreOps.trait.ct` | `Scope.trait.ct` ✗ |
| `TypeOps` | `TypeTable` | `TypeOps.trait.ct` | `TypeTable.trait.ct` ✗ |
| `FieldRowOps` | `StructDef` + `StructTmpl` | `FieldRowOps.trait.ct` | `FieldRow.trait.ct` ✗ |

**按规范，多宿主 trait 的问题自动消失**——不需要「能力名」例外，
因为基名本来就取 trait 名，与宿主个数无关。本席原裁定的裁定一第 2 条（多宿主用能力名）**一并无必要**。

**本裁定的第 1、2 条作废，以语言规范为准。** 第 3 条（`.type.ct` 包级）与第 4 条
（不采 `XxxTraits`）已由规范确认，继续有效。

### 裁定二：`.type.ct` 保持包级

为满足同基名互斥，`.type.ct` **不按类型分文件**——一个包一个（`Symbols.type.ct`）。
`.type.ct` 的白名单只禁自由函数，装多个类型是合法的（J-3）。

**这与「基名 = 宿主类型名」不冲突**：`.trait.ct` 用类型名，`.type.ct` 用包名，两者基名天然不同。

### 裁定三：不采乙

`ScopeTraits` 这种基名**在仓库里找不到对应类型**，会让搜索者以为存在一个叫
`ScopeTraits` 的实体。反对席这一点成立，且甲的代价并不比乙高（文件数相同）。

### 裁定四：丙是最理想形态，但须用户裁定

放宽互斥让 `Scope.type.ct` + `Scope.trait.ct` 并存，是 OO 精神的正解。
但它**推翻 USER 12:35 的裁定**，且要改 `ct_root_find` 的返回签名（波及全部调用点）。
**本席无权推翻用户裁定**，故列为「待用户确认」，作为裁定一的升级选项。

## 5 未消解

- **丙是否推进**：需要 USER 明确「是否允许放宽同基名互斥」。若不推进，裁定一长期有效；
- **目录碎片化**：`symbols/` 将出现 16 个 trait 文件 + 1 个 type 文件。未评估对构建时间的影响；
- **未验证**按裁定一真拆一个完整包的编译结果（`PkgStore` 的试验卡在循环 import，
  见 SH-218；裁定一不解决那个环，两个问题独立）。

## 6 对现有产物的影响

- `docs/planning/lang73-symbols-split.md` §2.7 里我写的 `PkgStoreTraits.trait.ct`
  **不符合裁定一**，应改为 `PkgStoreShaNsRec.trait.ct` 等按宿主类型命名的形式；
- 普查工具 `--by-target` 的「15 个 split-trait」不变（那是**单元级**判定，
  一个单元拆出多少个 trait 文件是另一层）。

- 裁决：EDITOR（本会话席位）
