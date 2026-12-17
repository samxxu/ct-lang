# battle/s1a-core-fields 反对席（REQ）— 采甲：S1a core 仍含 features 与完整 types

## 立场摘要

**采甲**。`s1-facts-scope` 的 S1a 核心明确包含 `features`；S1a 现在只交了
struct/union/enum 与自由函数，这离「types / functions / features」还有缺口。
提前开工的 11 天不是放宽验收的理由，而正是补完的机会；把 features 推到 S1b，
会让 S1 的收口对象与排期表脱节。

## E1 — 命令与原始输出

```console
$ sed -n '40,47p' battle/s1-facts-scope/verdict.md
- **S1a（12-29～31）**：编译器侧单次全量路径 + 核心事实（units / types /
  functions / 字段可见性 / features）；...
```

```console
$ sed -n '48,56p' docs/planning/s0-audit-spike-report.md
| F 编号侧 | **9/57 = 16%** | 多少 F 编号能找出对应文件 |
- 三条 join 路径测过：phase 编号 **16%**；...
- **空 `features` 的意思是「关联不到」，不是「未使用」。** S1 不能反着读。
```

## E2 — 锚点

- **【核心】** `battle/s1-facts-scope/verdict.md:42-43`：S1a 核心白纸黑字含
  `features`；
- **【核心】** `battle/s1-facts-scope/verdict.md:68-69`：REQ 可在 12-29 前调整
  ——但调整的入口是 REQ，不是 DEV 先做完再补；
- **【核心】** `docs/decisions/D-070.md:71-76`：`features` 是按 F-ID 计数，
  不是可选字段；
- **【不利于我，承认】** S0 报告实测 F-ID join 只有 16%；把 features 做齐
  确实需要新的 annotation/join 机制，不是 S1a 的现成能力。

## E3 — 可证伪预测

若甲正确：

1. S1a draft 在 12-29 前会出现 `features` 的计数（或明确由 REQ 签字的空字段
   政策），而不是只剩一个 `coverage.missing`；
2. trait/interface/methods 会进入 `types`；
3. 若到时 features 仍只有 16% 的启发式，S1a 不应被报成完成。

## E4 — 代价量化

| 方案 | 后果 |
| --- | --- |
| **甲 保持候选核心** | S1a 可能晚于 12-31；但 S1 验收对象不漂移 |
| 丙 features 推 S1b | S1a 快；features 从 S1 顶层事实里消失，S4 feature_usage 没有输入 |
| 乙 全推 | 最少工作，最大对象漂移 |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：**「features 的 F-ID join 只有 16%，S0 已证明它不是现成事实；
把 trait 留在 S1a、features 放 S1b，是对两条证据最贴合的切法。」**

**「16%」这个实测我完全接受**；但我认为它证明的是「需要把 join 机制列为 S1a
的一部分」，而不是「features 可以离开 S1a」。S1a 的排期是 12-29～31；若现在
（12-18）就决定把 features 推到 S1b，等于在窗口开始前先放弃对象的 1/3。
我接受把 **annotation 机制的实现** 留给 S1b，但 S1a 的 `features` 必须以
**明确不完整、带 `coverage` 与 reason** 的形态保留，并由 REQ 在收口时签认；
不能只有一句「S1b 再做」。

- 席位：REQ（本会话，单会话偏离见 `question.md`）
