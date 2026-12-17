---
id: s0-audit-json-schema
head: cf483b72c
round: 1
---

# battle/s0-audit-json-schema 裁决（EDITOR）

## 0 席位声明

三席同源（`deviation: single-session-workflow`），不构成独立复核；以可复跑证据为据。

## 1 争点收敛

两席一致同意：**输出必须来自源码，不能读 `coverage.tsv`**。
分歧在 S0 是否要演示「代码事实 ↔ F-编号」的关联（join）。

**本席采反对席的加强版**，理由见裁定二。

## 2 关键事实

| 事实 | 出处 |
| --- | --- |
| `schema v1` 全仓只有一处提及（S1 那格），**从未定义** | `feature-audit-rollout.md:123` |
| S0 只有「1 unit」与闸门，**没有验收判据** | `D-075.md:13`、`:22` |
| SOURCE-AUDIT 的终点是 `R feature_usage` | `feature-audit-rollout.md:124` |
| 编译器已能产出代码结构（普查工具为证） | `tools/gates/lang73_census.py` |
| `coverage.tsv` 是人工维护的 F→夹具映射，不含代码结构 | `test/planning/feature-audit-coverage.tsv` |

## 3 决定性的判断（采纳反对席）

> **编译器吐代码事实没有风险**——普查工具已经证明它做得到。
> **有风险的是「F-编号 ↔ 代码符号」的映射**——F-编号是人类给的标签，编译器不知道。

而 S1 只有 **3 天**（12-29～31），S0 有 **2 天**（12-22～23）。
把 join 风险留在 S1，等于用 3 天做 2 天都未必够的事。

## 4 裁定

### 裁定一：`ct audit` 的输出必须来自源码

不得读 `coverage.tsv` 来填充 facts。判据：**改一处源码，输出必须跟着变**。
（读表方案的输出与源码无关——这是二者的分水岭。）

### 裁定二：S0 必须演示一次 join

S0 的交付不只有代码事实，还要**挑一个 F-编号做样本**，把它的代码侧事实关联起来。
建议用 **F-44（字段可见性）**——D-075 里已有它的夹具安排，是最现成的样本。

**只做一个**，不做全部 57 条。目的是证明「这条路走得通」，不是走完全程。

### 裁定三：schema 的最终形态归 S1

S0 产出的 JSON 是**草案**，可以是主张席提议的那个最小集
（`unit` / `symbols` / `impls` / `imports`）。S1 有权改动它。
**S0 只证明可行，不定型。**

这与 D-075「S0 spike（1 unit）」一致，也回应了主张席
「现在 join 等于同时定型两个不稳定物」的顾虑——**演示 ≠ 定型**。

### 裁定四：S0 的验收判据（补上 D-075 缺的那一条）

> S0 通过 = ①`ct audit --json <unit>` 产出合法 JSON；
> ②输出随源码变化（改一处 trait，JSON 跟着变）；
> ③ JSON 里有至少一个 F-编号与代码符号的关联，且该关联可由人工核对为真。

三条都可机械验证。**这是 D-075 与 rollout 文档都缺的东西**，本裁定补上。

## 5 未消解

- **F-44 的样本具体怎么关联**：需要知道 F-44 对应代码里的哪个符号。本席没查
  （`coverage.tsv` 里 F-44 那行值得先看）——这是 S0 开工第一步；
- **`ct audit` 的实现路径未定**：是在 `Driver.h.ct` 加子命令，还是独立单元？
  取决于编译器现有的符号表能不能直接被读。本席未验；
- **JSON 输出用什么生成**：仓里有 `put_json_parse`（`ParseSupport.h.ct`）用过，
  但那是转义工具不是序列化器。是否需要引入结构化的做法未定；
- **57 条 F-编号里有多少能自动关联**：本席只裁定了「演示一个」，没评估规模化。

## 6 对 S0 窗口的直接影响

12-22～23 两天，DEV 的活变成三块：

1. `ct audit --json <unit>` 子命令（主体）；
2. 从源码收集 facts（普查工具可以直接复用其扫描逻辑）；
3. F-44 一个样本的 join 演示。

**比「只做代码事实」多一项，但少掉了 S1 撞墙的风险。**

- 裁决：EDITOR（本会话席位）

## 7 裁定后补充：F-44 的 join 已经找到机械依据（DEV，2026-12-17）

裁定五说「F-44 对应代码里的哪个符号本席没查」。查了，结果比预期好：

```console
$ grep "F-44" test/planning/feature-audit-coverage.tsv
F-44  字段级可见性  test/ast/p73_export.sh  test/ast/lang51_export_layout.sh  candidate  ...

$ sed -n '18p' selfhost/ct-ast/symbols/Field.type.ct
    int  is_pub;                /* PH-73: only `pub` fields enter the public header */
```

**F-44 的夹具名里有 `p73`，代码注释里有 `PH-73`** —— 两边用同一个 phase 编号，
**join 可以机械对上，不需要人工标注**。

进一步统计这类线索的覆盖面：

```console
$ grep -rho "PH-44\|PH-73\|LANG-51\|PH-59\|PH-74" selfhost/ct-ast/*/*.ct | sort | uniq -c
  50 LANG-51
   1 PH-44
   2 PH-59
   1 PH-73
   1 PH-74
```

**结论**：join 的机制是「用 phase 编号对上代码注释与夹具名」。

**但覆盖率实测后必须更正上文的乐观说法**（2026-12-17 复核）：

```console
F 编号总数 57
fixture 名里带 phase 编号的: 13 (23%)
能与代码注释对上编号的:      9 (16%)
```

**只有 16%（9/57）的 F 编号能靠 phase 编号机械对上。**

进一步查过另外两条可能的线索，都不成立：

| 线索 | 是否可用 |
| --- | --- |
| fixture 名 ↔ feature 描述 | ❌ 无对应（`13_builder_chain` ↔ 「paths 两档写法」） |
| fixture 路径 ↔ 代码文件路径 | ❌ 夹具在 `test/`，代码在 `selfhost/`，无结构对应 |

**所以：「机械 join」只能覆盖六分之一，其余 84% 仍需要人工判定**
（或者需要一种新的标注机制——那是 S1 之后的事）。

**这对 S0 判据的影响**：裁定四第 ③ 条「至少一个 F 关联可人工核对为真」
仍然成立（`F-44 ↔ Field.is_pub` 确实是真关联），但**不能据此宣称
「join 已机械化」**——它只证明了「存在可机械发现的关联」，没证明「大多数能自动」。

**对 S0 判据的细化**：裁定四第 ③ 条「至少一个 F 关联可人工核对为真」，
现在有具体样本：`F-44 ↔ Field.is_pub`（`symbols/Field.type.ct:18`）。
