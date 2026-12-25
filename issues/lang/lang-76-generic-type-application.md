---
id: LANG-76
title: "泛型类型应用语法缺口：`Node<T>*`、`Vec<Tree<T>>` 解析失败"
status: open
area: lang
severity: P2
opened: 2026-12-24
confirmed-by: USER（2026-12-24 排期批“其他的是不是可以先安排”）
window: 02-17～02-19
---

# LANG-76 · 泛型类型应用语法缺口

## 背景

[2026-12-02 通用树评审](../docs/reviews/2026-12-02-generic-tree-support-review.md) §3.1⑦
指出：`Node<T> *`、`Vec<Tree<T>>` 直接 parse 失败（`expected a field name` /
`expected '>'`）。2026-12-24 在 v1.9.0 复核仍复现：

```ct
struct Node<T> { T value; Node<T> *next; }
// gen.ct:5:9: error: expected a field name
```

这是**纯 parser 类型应用缺口**（与已 verified 的 LANG-51 导出头泛型布局是两条独立轨，
不在同一处修）。roadmap「未排期（治理项）」此前挂「无独立卡，是否开卡或并入 LANG-51
由所有者裁定」；2026-12-24 USER 批排期，立本卡独立承接。

## 范围

- 类型位置（字段/局部/参数/返回/类型实参）的泛型类型应用：`Node<T>`、`Node<T> *`、
  `Node<T> *` 嵌套、`Vec<Tree<T>>`、`Vec<Node<T> *>`；
- 递归/自引用结构（`struct Tree<T> { Vec<Tree<T>> children; }`）经实例化后能发射并运行；
- 不做 TypeId 图重构（归 LANG-66，trigger D-088）。

## 边界

- **锁形（02-03）前不动语法面** → 窗口排 02-17～02-19（D-77 顺延，原 D-72 窗 02-12～02-14；
  Ct 版 `ct fmt` 插队 02-04～02-08）；
- 不改变非泛型类型应用语义与既有诊断；
- 跨单元导出布局若暴露问题，归 LANG-51 口径或随本卡记录后继，不扩范围。

## 验收

- A1：`Node<T> *` 解析通过（红→绿）
- A2：`Vec<Tree<T>>` 解析通过（红→绿）
- A3：递归自引用 `Tree<T>` 实例化 + 发射 + 运行正例
- A4：非法类型应用负例诊断不变
- A5：spec 类型应用段更新 + golden 重签
- A6：seed 两轮逐字节 + check-all 绿

## 关联

[2026-12-02 通用树评审](../docs/reviews/2026-12-02-generic-tree-support-review.md) ·
[LANG-51](lang-51-exported-header-generic-layout.md)（泛型导出布局，已 verified，独立轨）·
[LANG-66](lang-66-typeid-graph.md)（长期 TypeId 图重构，trigger）·
[LANG-74](lang-74-methods-impl-split.md) / [LANG-75](lang-75-charstr-mutable-split.md)（同为锁形后语法面）
