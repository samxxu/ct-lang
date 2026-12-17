---
id: fieldrow-trait-basename
head: 34cb675db
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**
---

# battle/fieldrow-trait-basename — `FieldRow.trait.ct` 还是 `FieldRowOps.trait.ct`

## 争点

D-38（USER 2026-12-17，段 0 命令）写：

> **`FieldRow.trait.ct` 示范迁移**（Symbols.h.ct 的 `FieldRowOps` → 独立
> `FieldRow.trait.ct`，……**基名=trait 名**）

**同一句话里有两处互相矛盾**：

- 给出的文件名是 `FieldRow.trait.ct`；
- 括注说「**基名 = trait 名**」，而 trait 名是 **`FieldRowOps`**。

语言规范 §1 命名锚定（USER 同日裁定）是权威：

> `.trait.ct` 的 trait 名必须与文件基名一致（`Foo.trait.ct` 内恰为 `trait Foo`）

按规范，文件应为 **`FieldRowOps.trait.ct`**。

## 为什么这不是小事

段 0 是**明天（12-18）开工**的第一个迁移批次，`FieldRow.trait.ct` 是它的示范件。
基名选错会有两个后果：

1. 示范件本身违反刚立的命名锚定，后续 175 个 trait 有样学样；
2. 若将来加「基名 = trait 名」的门禁，这个示范件立刻红。

## 已有的反例：夹具本身就违反规范

`test/modules/lang73_trait_unit/lib/names.trait.ct` 里装了**两个 trait**：

```ct
pub trait Named { ... }
pub trait ReadsBase { ... }
```

- 基名 `names` 与 `Named` / `ReadsBase` **都不一致**；
- 文件里有**两个** trait，违反「一个 `.trait.ct` 只允许一个 trait」。

**D-38 段 0 的「1a 白名单收紧（一文件一 trait）」正是要修这个。**
所以本次争点不只是 `FieldRow`，而是**夹具要不要一起改**。

## 两种读法

| 读法 | 文件名 | 依据 |
| --- | --- | --- |
| **甲** | `FieldRowOps.trait.ct` | 规范命名锚定「基名 = trait 名」 |
| **乙** | `FieldRow.trait.ct` | D-38 字面 + USER 简述；且 `FieldRowOps` 将来随 D-37 折叠可能改名 |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 规范命名锚定的原文与优先级 | 引 `docs/language-spec.md:227-229`；规范 vs D-38 谁更权威 |
| J-2 | D-38 原文是否自相矛盾 | 逐字引 D-38，指出「文件名 vs 基名=trait 名」的冲突 |
| J-3 | D-37 折叠后 `FieldRowOps` 会不会改名 | `FieldRowOps` 是双实现，D-37 只折叠单实现——查它是否受影响 |
| J-4 | 现有夹具 `names.trait.ct` 违反几条规范 | 数 trait 个数、比基名与 trait 名 |
| J-5 | 若采甲，段 0 的示范件与夹具要改什么 | 给出具体文件清单 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何文件**，只裁定基名与夹具处置。
- **单会话偏离**：三席同源，不得宣称独立复核。
