# battle/fieldrow-trait-basename 反对席（REQ）— 采乙但要求规范补一条

## 立场摘要

我**不反对修夹具**（主张席 J-4 的证据成立，那个夹具确实违反两条规范）。
但我**采乙**：文件名用 `FieldRow.trait.ct`，理由是 USER 的口头指示是最新、最直接的意志，
而**规范可以先改**——与其让 DEV 猜用户的简写是不是笔误，不如把规范锚定放宽为
「基名 = trait 名**去掉 `Ops` 后缀**」，这样 `FieldRow.trait.ct` 合法，且与 D-37 的
`XxxOps` 清理方向一致。

## E1 — 命令与原始输出

**主张席的核心证据我确认成立**：

```console
$ grep -c "^pub trait " test/modules/lang73_trait_unit/lib/names.trait.ct
2
$ grep -E "^pub trait " test/modules/lang73_trait_unit/lib/names.trait.ct
pub trait Named {
pub trait ReadsBase {
```

夹具确实违反「一文件一 trait」与命名锚定。**这一点我不辩护。**

但我认为主张席**跳过了一个选项**：不是「甲 vs 乙」二选一，而是**规范本身要不要改**。

## E2 — 锚点

- **【支持乙】** `docs/planning/task-dispatch-2026-12-13.md` D-38 行：USER 原话
  「`FieldRow.trait.ct` 也要完成」——这是**最新的直接指令**；
- **【支持乙】** D-37 ⑤：「未来真 trait 命名原则入规范 §5：trait 必须描述特征
  （Comparable 式），**禁 `XxxOps`** 操作打包式命名」——USER 已经明确要清掉 `Ops`；
  那么 `FieldRowOps.trait.ct` 这个文件名**与 D-37 的方向相反**；
- **【不利于乙，承认】** `docs/language-spec.md:227-229` 是成文规范，甲完全符合它；
- **【不利于乙，承认】** 主张席 J-3 成立：`FieldRowOps` 是双实现，D-37 的折叠
  **不涉及它**，所以「折叠后会改名」不是理由——`FieldRow` 只是**去 Ops**的命名清理，
  与折叠批次无关。

## E3 — 可证伪预测

若乙正确：

1. 规范 §1 的命名锚定应被改写为「基名 = trait 名（去 `Ops`/`Core`/`Aux` 等无信息后缀）」；
2. 段 0 的示范件是 `FieldRow.trait.ct`，内含 `pub trait FieldRowOps`；
3. 将来 D-37 清理 160 个 `*Ops` 时，trait 名变 `FieldRow`，**文件名不需要再改一次**。

预测 3 是乙的实质优势：**甲要改两次名**（现在 `FieldRowOps.trait.ct`，D-37 后再变
`FieldRow.trait.ct`），乙一次到位。

## E4 — 代价量化

| 方案 | 现在 | D-37 之后 | 总改名次数 |
| --- | --- | --- | --- |
| 甲 | `FieldRowOps.trait.ct` | `FieldRow.trait.ct` | **2** |
| 乙 | `FieldRow.trait.ct` | 不变 | **1** |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：「用户在同一句里既给了文件名又给了规则，两者冲突，
应按用户自己立的成文规则执行。」

**这个论点的前提是「规则优先于一次性表述」，但这里有个额外的信号他没考虑**：
USER 在 D-37 里已经裁定 `XxxOps` 是**要清掉的坏命名**。

那么：

- 现在按规范造一个 `FieldRowOps.trait.ct`，等于**用一个即将被废弃的名字命名文件**；
- 六个月后 D-37 清理时，这个文件又要改名一次。

**主张席的甲方案在逻辑上正确，在时间线上不经济。**

### 我的收窄立场

我不坚持「DEV 可以无视规范」。我主张：

> **采乙，但以「规范先改」为前提**——把 §1 命名锚定改为
> 「`.trait.ct` 基名 = trait 名去掉无信息后缀（`Ops`/`Core`/`Aux`/`Mgr`）」，
> 并在同一改动里说明为什么。

这样：
1. USER 的字面指示被遵守；
2. 规范与 D-37 的方向一致；
3. 文件名一次到位，不用二次改名。

**若判定席认为「规范不能为了让一个文件名合法而改」，那就必须采甲**——
我会接受，但请在同一裁定里说明「D-37 清 `Ops` 时 `FieldRowOps.trait.ct` 要再改一次」，
把二次改名的成本记账。

## 关于夹具

**同意主张席：必须改。**

| 现在 | 应改为 |
| --- | --- |
| `names.trait.ct`（2 个 trait） | `Named.trait.ct` + `ReadsBase.trait.ct` |

这一条我没有异议，且它正是 D-38 段 0 第 2 项的要验证的东西。

- 席位：REQ（本会话席位；单会话偏离见 `question.md`）
