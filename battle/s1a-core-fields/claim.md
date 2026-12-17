# battle/s1a-core-fields 主张席（DEV）— 采丙：features 让 S1b，trait/方法留在 S1a

## 立场摘要

**采丙**。

1. `features` 不是编译器今天能直接产出的事实：D-070 要的是**按 F-ID 的计数**，
   而 F-ID join 只有 phase 标签 16% 覆盖（S0 已测），S1a 没有可用的编译器侧
   关联机制。它应随 S1b 的 join/标注工作一起做。
2. `trait` 与 trait 方法不是「关联不到」：编译器已有 `Trait` 行（name / methods /
   line / path）与 `MethodSig`（name / ret / params）。这是**编译期已有的事实**，
   属于 S1a 的 `types` 核心；把它和 features 一起推走是搭便车。

## E1 — 命令与原始输出

```console
$ grep -n 'features' docs/planning/s0-audit-spike-report.md
48:| F 编号侧 | **9/57 = 16%** | 多少 F 编号能找出对应文件 |
56:- **空 `features` 的意思是「关联不到」，不是「未使用」。** S1 不能反着读。
```

```console
$ grep -n 'coverage\|features' selfhost/ct-ast/emit/EmitHeader.h.ct
515:               listed in `coverage.missing`). */
521:            fputs("\",\n  \"coverage\": {\"missing\": [\"globals\", \"nodes\", \"imports\", \"locals\", \"calls\", \"features\"],\n", f);
```

## E2 — 锚点

- **【核心】** `battle/s1-facts-scope/verdict.md:42-43`：S1a 核心含 features；
- **【核心】** `battle/s1-facts-scope/verdict.md:68-69`：「具体哪些字段算 S1a 核心」
  留待 REQ 在 12-29 前调整（本 battle 即该调整）；
- **【支持丙】** `docs/planning/s0-audit-spike-report.md:48-56`：F-ID join 仅 16%，
  空 features 不能当未使用——features 是一个**尚未解决的 join 问题**；
- **【支持丙】** `selfhost/ct-ast/symbols/Symbols.h.ct:478`（`struct Trait`）与
  `selfhost/ct-ast/symbols/Symbols.h.ct:400`（`struct MethodSig`）：trait/方法事实在编译器里已经存在；
- **【不利于丙，承认】** D-070 的 `features` 是 v1 顶层节；把它留给 S1b，
  S1a 的 draft 就不是完整的「事实摘要」。

## E3 — 可证伪预测

若丙正确：

1. S1a 在不实现 F-ID join 的情况下，能在 12-29 窗口内把 trait/interface 类型
   与方法补进 `units[].types`；
2. features 仍为空时，下游按 `coverage.missing` 读，不会把它当「未使用」；
3. S1b 若没有 annotation/join 机制，features 仍只能为 16% 覆盖或空。

若甲正确：S1a 在补完 trait/方法后，还会被 features 卡住直到 join 机制出现，
S1a 窗口被迫延长或 S2 顺延。

## E4 — 代价量化

| 方案 | S1a 交付 | 代价 |
| --- | --- | --- |
| 甲 全留 | units/types/functions/visibility + features + traits/methods | features join 未解，S1a 高概率不能按 12-29 收口 |
| 乙 全推 | 现有字段 | trait 事实明明存在却被推到 S1b，S2 的类型输入更晚 |
| **丙 features 推、trait 留** | units/types/functions/visibility + traits/methods | features 仍空（但 `coverage` 明示） |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点：**「D-070 的 v1 是整体；把 features 从 S1a 拿走，会让人把
不完整 draft 当 S1a 收口；而且 S1a 提前开工了 11 天，时间足够。」**

**第一条成立，我接受它的约束**：本席不主张把 S1a 标成「full facts」；
`features` 继续留在 `coverage.missing`，S1a 报告必须写明它不是 D-070 v1 全量。
但第二条不成立：时间是够写代码，不够凭空造出 F-ID join/标注机制——
S0 已用实测把这条路定死在 16%。把 features 留到 S1b，不等于降低 v1 的验收对象，
只是把它放到它本来该在的 join 批次（S4 feature_usage 之前）。

- 席位：DEV（本会话，单会话偏离见 `question.md`）
