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

## 处置（DEV，2026-12-31）

实施提交：本轮 `feat(lang76)`（红提交 `f97b2bccb test(ast): LANG-76 红`，
`baseline: c666825bd`）。

- **A1（`Node<T> *`）**：`parse_record_def` 在解析模板体之前先登记模板行，
  模板体内自引用 `Node<T>` 按符号实例解析，实例化后字段记为 `struct Node_int *`；
  `Node<int>` 的指针链编译并运行通过。
- **A2（`Vec<Tree<T>>`）**：`expr_generic_param` 改为按完整标识符词扫描类型拼写，
  嵌套应用 `Tree<T>` 在模板体内保持符号形态（不提前实例化未绑定 `T` 的 `Vec`）；
  嵌套实例实参在实例行里解析成 C 标签（`struct Tree_int`），`Vec<Tree<int>>`
  与源拼写共用同一实例身份。
- **A3（递归 `Tree<T>` 运行）**：plain `.ct` 模板实例的嵌套元素归属判定补上
  “无头可发布布局 → 属于命名单元”，`Vec<Tree<int>>` 与 `Tree<int>` 同单元按依赖
  顺序发射，`Tree<int>` 的 `Vec<Tree<int>>` 字段先于外层 struct 定义；运行输出
  `tree 5 9 14`。
- **A4（负例诊断不变）**：`Pair<int>` / `G<int, char>` 仍报
  `generic struct '<Name>' takes <n> type arguments, <m> given`；
  `test/errors` 主动语料 41 active / 26 retired 全绿。
- **A5（文档）**：`docs/language-spec.md` §4.51 补自引用/嵌套泛型类型应用与嵌套实参
  C 拼写口径；`tools/gates/lang73-census.tsv` 按新行数重签（`Parser.h.ct` 7285→7299、
  `EntryWriter.h.ct` 2458→2474）；`docs/history/p88_metrics.md` `emitted_after`
  重签 133229→133383。
- **A6（seed / 门禁）**：`ct_inst_resolve` 的临时缓冲改用 `Scratch` 池（不新增 direct libc，
  hybrid libc-ratchet 与 source-audit H 基线均回到 0 over baseline）；seed 重签
  129 `.c` + 131 `.h`，`bash selfhost/check-seed.sh`
  `OK (two rebuild rounds byte-identical)`；`g0/g1/g2/g4/g5/g6/g7/g8/g9`、`oo-gates`、
  `check-warnings` 777/0、`source-audit` 0 over baseline 全绿。

**红→绿证**（`.temp/LANG-76/lang76.red.out` / `.temp/LANG-76/lang76.final.out`）：

- `baseline: c666825bd`（红提交 `f97b2bccb`）
- red：`bash test/ast/lang76_generic_type_application.sh <baseline-seed>` → `rc=1`，
  `2 passed, 2 failed`：A1 `main.ct:3:9: error: expected a field name`；
  A3 `main.ct:3:13: error: expected '>' after the type arguments`。
- green：`bash test/ast/lang76_generic_type_application.sh <seed-final>` → `rc=0`，
  `6 passed, 0 failed`；关联夹具 `p86_adt_generic` 14/0、`lang36_s1` 13/0、
  `lang36_s2` 33/0、`lang75_charstr` 11/0 全绿。
