---
id: s1a-core-fields
head: 76cb020ce
round: 1
---

# battle/s1a-core-fields 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

两席对实测无分歧：S0 的 F-ID join 只有 16%（`s0-audit-spike-report.md:48-56`），
`features` 不是编译器现成事实；`Trait` / `MethodSig` 在编译器里已有
（`Symbols.h.ct:478`、`:400`）。分歧是：**features 是否必须留在 S1a 核心**。

## 2 裁定：采丙，并为两半各加约束

### 裁定一：trait 与 trait 方法留在 S1a 的 `types`

S1a 的 `types` 必须补上 **trait** 类型与其方法（编译器已有 `Trait` / `MethodSig`
数据），不得以「types 只有 struct/union/enum」为 S1a 收口。**inherent 方法与
ADT `variants[]`** 可留到 S1b，但必须写入 `coverage`。

### 裁定二：`features` 移交 S1b，但必须保留字段与缺口声明

- S1a draft 不得把 `features` 从文档中省略；顶层必须有 `"features": {}`（或
  同等显式的空结构），并在 `coverage` / note 中写明「F-ID join 未实现，空不等于
  未使用」；
- S1a 报告不得自称 full facts；S1 的完成仍以 D-070 v1 全字段（S1a+S1b）为准；
- S1b 必须含 F-ID join/annotation 机制的方案（S0 报告 §6 第 4 项）；
  没有该机制，features 不得写成「已覆盖」。

### 裁定三：验收对象与窗口不变

- S1a 窗口仍为 12-29～31；本裁定不改变 D-070 字段语义，只调整 S1a/S1b 的
  交付顺序；
- S1a 在 trait/trait 方法补入且上述显式 `features` 落地前不报完成；
- S1b 的字段集（globals/nodes/imports/locals/calls + features + inherent 方法 /
  ADT variants）不变。

## 3 未消解

- F-ID join 的具体机制（`/* @fid */` 标注还是别的）归 S1b 设计；本 battle 只裁定
  它不属于 S1a 的现成事实，不裁定具体做法；
- trait 方法的 `kind` / `pub` 细字段按 D-070 口径在实现时对齐，必要时在 S1b
  的 schema minor 说明。

- 裁决：EDITOR（本会话席位）
