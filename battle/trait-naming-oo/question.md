---
id: trait-naming-oo
head: 93144c3b9
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, lib/**
---

# battle/trait-naming-oo — `XxxOps` 是否违背 OO，以及是否值得改

## 争点

USER 指出：

> `ScopeCoreOps` 这种命名有问题。`XxxOps` 根本不是 OO 的方式。作为一个 trait，
> 它要描述的是一种**特征**，而不是宽泛地说它是一系列操作的打包。

现状数据（本席实测）：

```console
$ # selfhost/ct-ast 全仓
trait 总数 182
  带 Ops 后缀  160  (88%)
  不带          22

$ # lib/ 里的用户可见 trait
pub trait CharStr
pub trait Drop
pub trait Handback      <-- 一个 Ops 都没有
```

**`selfhost/` 与 `lib/` 是两套命名习惯**：库层用名词/能力名，编译器内部 88% 用 `*Ops`。

`ScopeCoreOps` 里装的是 `grow()`、容量管理这类**分散操作**，不描述 `Scope` 的任何特征：

```ct
pub trait ScopeCoreOps {
    int  grow(void);
    int  reserve_vars(int need);
    ...
}
```

## 争点拆成两问

| # | 问题 | 影响面 |
| --- | --- | --- |
| **Q1** | `XxxOps` 是否真的违背 OO 精神（命名是否应表达特征） | 概念层，无成本 |
| **Q2** | 若是，**现在**是否值得改这 160 个名字 | 160 个 trait + 全部 impl + 全部调用点 |

**Q1 与 Q2 的答案可能不同**——违背归违背，何时改是另一回事。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 项目内已有的 OO 命名惯例是什么 | 对比 `lib/` 与 `selfhost/` 的 trait 名单；`lib/` 是用户可见面，代表项目对外风格 |
| J-2 | `XxxOps` 里的成员是否真的只是「操作打包」 | 抽 3 个 trait 逐条读成员：`ScopeCoreOps` / `TypeAliasOps` / `MethodSigOps` |
| J-3 | 语言规范或 CG 条款是否已有 trait 命名要求 | 查 `docs/language-spec.md` trait 章节、`ct-package-coding-general.md` CG-1 |
| J-4 | 改名的时间窗口在哪 | 查 D-36 段划分，看能否搭 LANG-73 迁移的车（迁移本就要碰每个文件） |
| J-5 | 若改名，怎么命名才表达「特征」 | 给出可机械执行的新名生成规则，并对 3 个样例示范 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不改任何名字**，只裁定「是否违背」与「何时改、怎么改」。
- **单会话偏离**：三席同源，不得宣称独立复核。
