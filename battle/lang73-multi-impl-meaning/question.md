---
id: lang73-multi-impl-meaning
head: 5dccc277e
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, tools/**
---

# battle/lang73-multi-impl-meaning — 「多实现 trait」指什么

## 争点

D-36 ② 与 LANG-73 卡的原文是：

> **单实现 trait 内联**（随宿主留 `.type.ct`），**多实现 trait 必须独立 `.trait.ct`**
> —— 分类判定闭合，仅多实现文件强制拆分

这句话有两种读法，**结论差 20 倍**：

| 读法 | 「多实现」指 | 需拆 `.trait.ct` 的单元数 |
| --- | --- | --- |
| **A：按文件** | 该文件里有 ≥2 个 trait 实现 | **20** |
| **B：按 trait** | 某个 trait 被 ≥2 个类型实现（即文件内出现 `impl T for X` 与 `impl T for Y`） | **1** |

实测数据（`tools/gates/lang73_census.py`，128 个单元）：

```console
$ # 读法 A：文件内 trait 实现数 > 1
108 个 rename-only / 20 个 split

$ # 读法 B：同一 trait 被多个类型实现
含「同一 trait 被多类型实现」的单元: 1
  symbols/Symbols.h.ct    impl=17  FieldRowOps
```

全仓 `impl <Trait> for <Type>` 的出现次数统计：

```console
$ grep -rn "^impl .* for " selfhost/ct-ast/ | awk '{print $2}' | sort | uniq -c | sort -rn | head
   2 FieldRowOps
   1 ct_UnitGraphNsRecOps
   1 ...
```

**只有 `FieldRowOps` 被两个类型实现**（`StructDef` 与 `StructTmpl`）。

## 为什么这必须裁定

- 读法 A → 段 1 拆 1 个、段 2 拆 5 个、段 3 拆 14 个；
- 读法 B → 全仓只拆 `symbols/Symbols.h.ct` 一个单元。

差 19 个单元的拆分工作量，且决定 `.trait.ct` 这种文件类型**是否真的会被用上**
（若读法 B，迁移完成后仓库里可能只有 1 个 `.trait.ct`，甚至 0 个——
`FieldRowOps` 的两个实现都在同一个文件里，也可以不拆）。

## 双方论点

### 读法 A（按文件）的理由

1. D-36 用了「多实现**文件**」这个词——"仅多实现文件强制拆分"，主语是文件；
2. 提案的目标是「`.type.ct` 禁自由函数 + `.trait.ct` 只含 trait 声明」——
   `.trait.ct` 的白名单语义（依赖数据放行、依赖行为硬错）**按文件判定**，
   所以一个文件里只要 trait 实现多，把它拆出去才有意义；
3. 读法 B 下 `.trait.ct` 几乎用不上，新增的文件类型近乎空转，与提案动机不符。

### 读法 B（按 trait）的理由

1. 「单实现 trait 内联」的自然反义是「多实现 trait 不内联」——「实现」修饰的是 trait；
2. 若一个文件里有 5 个不同 trait、每个只被一个类型实现，把它们全搬进 `.trait.ct`
   是把「本该内联的」强制外置，与「内联」的初衷相反；
3. `.trait.ct` 的语义是「trait 声明 + 其实现」，一个 trait 只有一处实现时，
   它和宿主类型是绑定的，拆开增加往返。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | D-36 / LANG-73 原文的关键词是什么 | 逐字引用两处原文，标出「文件」与「trait」各自出现在哪 |
| J-2 | `.trait.ct` 的白名单语义按什么粒度判定 | 查 LANG-73 卡「`.trait.ct` 只含 trait 声明，import 白名单……」原文；按文件还是按 trait |
| J-3 | 两种读法在迁移后产生的 `.trait.ct` 数量 | 用普查数据算出两边的数字 |
| J-4 | 若 `.trait.ct` 最终 ≤1 个，这个文件类型还成立吗 | 说明对提案动机的影响 |
| J-5 | 已收口的 v1-PH-8 编译器支持面按哪种读法实现 | 查 `v1-PH-8` 卡片与 `selfhost` 里 `.type.ct`/`.trait.ct` 的现有检查代码 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, tools/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不实施任何迁移改动**，只裁定口径。
- **单会话偏离**：三席同源，不得宣称独立复核。
