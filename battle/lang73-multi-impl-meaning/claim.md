# battle/lang73-multi-impl-meaning 主张席（DEV）— 读法 A：按文件

## 立场摘要

我提议裁定为**读法 A（按文件）**：一个文件内 trait 实现数 ≥2，就把它拆出 `.trait.ct`。
但我要先承认：**我一开始按 A 算（20 个），中途改成 B 算（1 个），现在又回到 A**——
这个摇摆本身说明原文确实有歧义，所以这场 battle 是必需的。

## E1 — 命令与原始输出

**J-5 是最硬的证据：编译器已经实现了，而且实现的是读法 A。**

`selfhost/ct-ast/grammar/Parser.h.ct:1131-1143`：

```c
/* LANG-73: a `.trait.ct` unit is the shared contract layer. Its ... */
if (ul > 9 && strcmp(PsUtilNs::path() + ul - 9, ".trait.ct") == 0
    && ...)
    return ...(
        "a .trait.ct unit may only declare traits", PsUtilNs::path());
```

**判据是文件内容**（这个单元里只许有 trait 声明），
**不是**「某个 trait 被几个类型实现」。若按读法 B，
`FieldRowOps` 在 `Symbols.h.ct` 里有两个 impl，那仍是一个文件内的事——
要么把它们两个都搬进 `.trait.ct`（此时里面有两个 impl，一个 trait），
要么都不搬。两种做法读法 A 都能解释，读法 B 解释不了为什么要搬。

**J-3 两种读法的实际数量**：

```console
$ python3 tools/gates/lang73_census.py --by-target
  rename only (.type.ct)   108
  split (.type.ct+.trait)   20

$ # 读法 B：同一 trait 被多个类型实现
含「同一 trait 被多类型实现」的单元: 1
  symbols/Symbols.h.ct    impl=17  FieldRowOps
```

## E2 — 锚点

- **【支持 A】** LANG-73 卡原文：「`.trait.ct` **只含 trait 声明**，import 白名单按……判定」
  ——「只含 trait 声明」是**文件级**约束；
- **【支持 A】** D-36 原文：「仅多实现**文件**强制拆分」——主语是文件；
- **【支持 A，决定性】** `selfhost/ct-ast/build/ModuleBoundary.h.ct:298` 的 loader 把四种后缀视为**同一单元的互斥形态**
  （「the four importable suffixes in one root are an ambiguity」）。
  既然 `.trait.ct` 是 `.type.ct` 的互斥替换而不是补充，那「一个文件拆成两个文件」
  就是这次迁移的核心动作；按 B 只拆 1 个，这个动作几乎不存在；
- **【支持 B，我承认的弱点】** 「单实现 trait 内联」字面上确实可以读成按 trait 计
  （`selfhost/ct-ast/symbols/Symbols.h.ct:130` 的 trait 声明段）；
- **【不利于己方】** `selfhost/ct-ast/build/ModuleBoundary.h.ct:298` 只说四后缀互斥，
  **没有说拆分粒度**——用它证明「按文件」是我的推断，不是它的字面主张。

## E3 — 可证伪预测

若 A 成立：

1. 按 A 拆完，`Symbols.h.ct` 会产出 1 个 `.type.ct` + 1 个 `.trait.ct`
   （而不是把 17 个 trait 各建一个文件）；
2. 若实际按 B 实施，段 2 的 5 个、段 3 的 14 个单元都不会拆——
   届时 `--by-target` 的 20 与实际的 1 会长期矛盾，门禁必然报警。

预测 2 是可检验的：读法选错，普查表与迁移结果会对不上。

## E4 — 代价量化

| 读法 | 拆分单元 | 若选错的后果 |
| --- | --- | --- |
| A（20 个） | 工作量较大 | 若原意是 B，多做了 19 个拆分 |
| B（1 个） | 工作量极小 | 若原意是 A，迁移完成后 `.trait.ct` 几乎为空，提案的「共享契约层」没有落地，等于白迁 |

**B 选错的代价更重**：迁移是不可逆的大动作（128 个文件改名 + 分段 + 收口），
做完发现目的没达到，无法回退。

## E5 — 对反对席最强论点的 steelman 回应

反对席会说：「一个文件里有 5 个 trait、每个只被一个类型实现，把它们全搬进 `.trait.ct`
是把本该内联的强制外置，与『内联』的初衷相反。」

**这个论点成立，但它描述的场景并不存在。** 实测数据：

- 含多实现的 20 个文件里，`EmitWriters` 有 20 个实现、`Symbols` 有 17 个——
  这些文件的 trait 数量本身就是多个；
- 一个文件里「5 个不同 trait、每个只被一个类型实现」这种情况，
  按 A 会拆成 1 个 `.trait.ct`（装这 5 个 trait 及其实现），**不是 5 个文件**。

也就是说 A **并不会**把每个 trait 都外置，它外置的是「这个单元里那一组 trait 声明」。
反对席担心的碎片化在 A 下不会发生。

## 我的摇摆记录

- 第一版方案：A → 41 个 mixed 全拆（错，忘了单实现内联规则）；
- 第二版：A → 20 个；
- 读到「同一 trait 被多类型实现只有 1 处」后：动摇到 B → 1 个；
- **现在：A** —— 因为 J-5（编译器已按文件内容判定）是硬证据，
  而 B 只是我对措辞的另一种读法。

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
