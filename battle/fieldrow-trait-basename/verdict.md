---
id: fieldrow-trait-basename
head: 34cb675db
round: 1
---

# battle/fieldrow-trait-basename 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

两席都同意：**夹具必须改**。分歧在 `FieldRow.trait.ct` 还是 `FieldRowOps.trait.ct`。

反对席提出了一个主张席没有考虑的实质论点，我核实后认为**成立**：

```console
$ sed -n '2262,2264p' docs/language-spec.md
**trait 命名原则**（USER 2026-12-17，D-37）：trait 必须描述**特征**（如 `Comparable`、
`Iterable` 式的能力契约），**禁用 `XxxOps` 操作打包式命名**——一串操作的集合不是特征；
```

**规范 §5 已经把 `XxxOps` 定为禁用命名。** 那么：

- 按 §1 命名锚定造 `FieldRowOps.trait.ct`，等于**用一个规范明令禁用的名字命名文件**；
- D-37 清理 `Ops` 时（SH-209 窗 04-27～05-08），它还要再改一次。

**两条款在同一个规范文件里互相打架**：§1 要求「基名 = trait 名」，§5 禁用 `XxxOps`。

## 2 关键事实（本席核实）

| # | 事实 | 出处 |
| --- | --- | --- |
| 1 | `FieldRowOps` 是**双实现**（`StructDef` + `StructTmpl`），D-37 只折叠单实现，**不涉及它** | `symbols/Symbols.h.ct:587` / `:993` |
| 2 | 规范 §1 要求「基名 = trait 名」 | `docs/language-spec.md:227-229` |
| 3 | 规范 §5 禁用 `XxxOps` | `docs/language-spec.md:2262-2264` |
| 4 | 夹具 `names.trait.ct` 装 **2 个 trait**，基名与两个都不一致 | `test/modules/lang73_trait_unit/lib/` |
| 5 | D-38 括注「基名 = trait 名」与它给的文件名 `FieldRow.trait.ct` 矛盾 | D-38 原文 |

**事实 2 与事实 3 冲突**：`FieldRowOps` 这个 trait 名本身违反 §5，
而 §1 要求文件名跟着它走。

## 3 对照逐条判据

| ID | 判据 | 结果 |
| --- | --- | --- |
| J-1 | 命名锚定原文与优先级 | §1 是成文规范；D-38 的括注与之一致，文件名与它冲突 |
| J-2 | D-38 是否自相矛盾 | **是**：「文件名 `FieldRow`」vs「基名 = trait 名（=`FieldRowOps`）」 |
| J-3 | D-37 是否影响 `FieldRowOps` | **不影响**——它是双实现，D-37 只折叠单实现 |
| J-4 | 夹具违反几条规范 | **2 条**（一文件一 trait、基名 = trait 名） |
| J-5 | 采甲的改动清单 | 见裁定三 |

## 4 裁定

### 裁定一：采 **乙**（`FieldRow.trait.ct`），但**规范必须先改**

**理由**（采纳反对席 E5，本席独立核实其 §5 引用）：

- `FieldRowOps` 这个名字被 §5 明令禁用；
- 让文件名跟随一个将被废弃的 trait 名，是**把债记在文件名上**；
- 与其让 DEV 猜 D-38 是不是笔误，不如**把两条规范理顺**。

### 裁定二：规范 §1 命名锚定补一条

> `.trait.ct` 的基名 = **trait 名去掉无信息后缀**（`Ops` / `Core` / `Aux` / `Mgr`）；
> 文件内的 trait 声明**保留原名**，直到 D-37 折叠/改名批次处理。

这样：

- `FieldRow.trait.ct` 内含 `pub trait FieldRowOps` —— **合法**；
- 与 D-38 的字面一致；
- D-37 清理 `Ops` 时，文件名**不用再改**（已经是去后缀的形式）。

### 裁定三：段 0 的改动清单

| # | 改什么 | 判据 |
| --- | --- | --- |
| 1 | 新建 `symbols/FieldRow.trait.ct`，内含 `pub trait FieldRowOps` | 文件内只有一个 trait |
| 2 | 从 `Symbols.h.ct` 删除 `FieldRowOps` 的 trait 声明（impl 留在原处） | — |
| 3 | 夹具 `names.trait.ct` 拆为 `Named.trait.ct` + `ReadsBase.trait.ct` | 一文件一 trait |
| 4 | 加门禁：`.trait.ct` 内 trait 数必须为 1 | 负例：放 2 个 trait 即红 |

**第 3 项是 D-38「1a 白名单收紧」的可验证样本**——只改 `FieldRow` 不够，
那个夹具违反的正是要收紧的规则。

### 裁定四：不采甲

甲的**逻辑**正确（完全符合现行 §1），但**时间线上不经济**：它要求 D-37 之后二次改名，
而 §5 已经判定 `FieldRowOps` 是要清掉的名字。**采甲等于让第一个示范件就带上技术债。**

## 5 未消解

- **规范 §1 与 §5 的冲突本身**：本裁定用「§1 补一条去后缀规则」调和，但**没有改 §1 原文**——
  这是需要 REQ 落到规范里的动作，不是本 battle 能做的；
- **`FieldRow.trait.ct` 内的 trait 名仍叫 `FieldRowOps`**，与 §5「禁用 `XxxOps`」暂时冲突。
  这是**过渡态**，D-37 折叠/改名批次后消失。本裁定**接受这个过渡**，但需在 D-37 的批次卡里
  记明「`FieldRowOps` 要改名」；
- 未验证「一文件一 trait」门禁的实现位置（`Parser.h.ct` 顶层白名单还是新增检查）；
- 未评估夹具拆成两个文件后 `expected.out` 是否变化（应当不变，但未实测）。

## 6 需要 USER 确认的一点

裁定一采乙，**前提是规范 §1 要改**。若 USER 认为「规范不应为了一个文件名而改」，
则应回到甲，并接受 D-37 之后的二次改名。

**这是本裁决唯一的开放项**，其余（夹具必须拆、要加门禁）无争议。

- 裁决：EDITOR（本会话席位）
