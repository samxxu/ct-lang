---
id: lang73-trait-per-type
head: 60e3b6437
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, tools/**
---

# battle/lang73-trait-per-type — 一个 trait 一文件 与 同基名互斥 的冲突

## 争点

USER 在 2026-12-17 12:35 裁定**同基名互斥**：

> `X.h.ct` / `X.type.ct` / `X.trait.ct` / `X.m.ct` **四者同一包内不得并存**

USER 本轮又指出：`.trait.ct` 的拆分粒度应**一个 trait 一个文件**，基名用**宿主类型名**
（例：`TypeTable.trait.ct`）。

**两者直接冲突**。

以 `symbols/Symbols.h.ct` 为例。它声明 16 个 trait、有 17 个 impl，实测每个 trait
恰好对应一个宿主类型：

```console
$ grep -E "^impl .* for " selfhost/ct-ast/symbols/Symbols.h.ct
MethodSigOps   for MethodSig
FieldRowOps    for StructDef
FieldRowOps    for StructTmpl      <-- 唯一的多实现
ScopeCoreOps   for Scope
DeclOps        for ParseCtx
TypeOps        for TypeTable
NameOps        for BareTable
...
```

按「宿主类型名 + 一 trait 一文件」，应产出：

```text
Scope.trait.ct        (ScopeCoreOps)
TypeTable.trait.ct    (TypeOps)
BareTable.trait.ct    (NameOps)
...
```

但 `Scope` 这个**基名**同时也要有自己的实现文件（`Scope.type.ct` 或留在 `Symbols.type.ct`）。
`Scope.trait.ct` + `Scope.type.ct` **同基名并存 → 违反互斥不变量**。

## 三种可能的解法

| 方案 | 形态 | 问题 |
| --- | --- | --- |
| **甲：trait 用裸基名，类型层不建同名文件** | `Scope.trait.ct` + `Symbols.type.ct`（Scope 的实现也在后者） | 互斥满足（`Scope` 只有一个后缀）；但「Scope 的实现在 Symbols.type.ct 里」，单元边界不直观 |
| **乙：trait 文件加后缀区分基名** | `ScopeTraits.trait.ct` + `Scope.type.ct` | 不同基名，互斥满足；但基名不是「宿主类型名」而是「宿主类型名 + Traits」，与 USER 本轮指示有偏差 |
| **丙：放宽互斥**，允许 `.type.ct` + `.trait.ct` 同基名并存 | `Scope.type.ct` + `Scope.trait.ct` | 最符合 OO 直感；但**直接推翻 USER 12:35 的裁定**，且需要改 loader（当前 `nh>1` 报歧义） |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 「宿主类型名做基名」与「同基名互斥」是否真的不可兼得 | 构造 `Scope.type.ct` + `Scope.trait.ct`，实测 loader 行为 |
| J-2 | 现有夹具（`base.h.ct` + `names.trait.ct`）用的是哪种解法 | 逐字读夹具，看基名关系 |
| J-3 | 若采甲，一个 `.type.ct` 装多个类型的实现，是否违反 `.type.ct` 的定位 | 查 `.type.ct` 的白名单语义（只禁自由函数） |
| J-4 | 若采丙，改 loader 的风险与 USER 12:35 裁定的关系 | 引裁定原文；说明推翻需要谁签字 |
| J-5 | 16 个 trait 对应 17 个 impl（`FieldRowOps` 双宿主）在三种方案下各自怎么落 | 逐案说明 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, tools/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不实施拆分**，只裁定粒度与命名的可执行形态。
- **单会话偏离**：三席同源，不得宣称独立复核。
