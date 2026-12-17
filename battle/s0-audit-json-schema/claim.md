# battle/s0-audit-json-schema 主张席（DEV）— 采甲：只输出代码结构事实

## 立场摘要

**采甲**：`ct audit` 输出**编译器看到的代码结构事实**，不读 `coverage.tsv`。

理由：S0 是 **spike**——它的价值在于验证「编译器能不能吐出可审计的事实」，
不在于「把人工表美化一遍」。

## E1 — 命令与原始输出

**J-1：`schema v1` 与 S0 的判据都没有定义。**

```console
$ grep -rn "schema" docs/planning/feature-audit-rollout.md
123:| S1 | 12-29 ～ 12-31 | schema v1 全量 facts |      <- 唯一出处，只是排期表的一格

$ grep -n "S0" docs/decisions/D-075.md
13:S0 spike（1 unit）                                    <- 只有「1 unit」
22:**S0 不过，S1 不开工。**                               <- 只有闸门，没有判据
```

**J-3：`coverage.tsv` 是人工维护的映射表。**

```console
$ head -3 test/planning/feature-audit-coverage.tsv
# A1: F-ID -> existing fixture mapping (2026-12-10)
fid  feature  fixture  negative  status  note
```

它是「F-编号 → 夹具路径」的表，**不含任何代码结构信息**——
它与「编译器看源码」是两回事。

## E2 — 锚点

- **【核心】** `docs/planning/feature-audit-rollout.md:121`：S0 只有 `ct audit --json Parser.h.ct`；
- **【核心】** `docs/decisions/D-075.md:13`：S0 只有「1 unit」，没有验收判据；
- **【支持甲】** 既是 spike，就应当**先证明能力**：编译器能不能对一个单元吐出结构化事实；
  若 S0 只做「读表输出」，它证明不了任何编译器能力，S1 的「全量 facts」就无据可依；
- **【不利于甲，承认】** 「代码结构事实」的粒度没定——符号级？trait 级？依赖边级？本席没答案。

## E3 — 可证伪预测

若甲正确：

1. `ct audit --json Parser.h.ct` 能在**不改动 `coverage.tsv`** 的情况下产出 JSON；
2. 该 JSON 的内容随**源码**变化而变（改一处 trait，输出跟着变）——
   这是「读表方案」做不到的，也是二者的分水岭；
3. S1 可以在这个 JSON 上扩展，而不需要重新设计。

预测 2 是判定甲乙的关键：**读表方案的输出与源码无关**。

## E4 — 代价量化

| 方案 | S0 工作量 | 对 S1 的价值 |
| --- | --- | --- |
| **甲 代码事实** | 中（要遍历符号表） | **高**——S1 是它的扩展 |
| 乙 读表输出 | 极小 | **零**——S1 仍要从头做 |
| 丙 join | 大 | 高但可能超 spike 范围 |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「S4 要产出 `R feature_usage` 报告，而 `feature_usage` 天然要
把**代码事实**与 **F-编号**关联——只输出代码事实，S1 之后还得再补一次 join。」

**这个论点成立，而且我接受它的方向。** 但我坚持 S0 不做 join，理由：

- **spike 的判据是「验证能力」**，不是「一次做完」。D-075 明说 S0 是「1 unit」；
- join 的前提是**两边都有稳定格式**。`coverage.tsv` 是人工表、`facts` 还没有格式——
  现在 join 等于同时定型两个不稳定的东西；
- S4 距 S0 有一个月（12-22 → 01-19），足够再补。

**若判定席认为 S0 就该做 join**，我不反对，但要求：join 的**输入 schema**
（代码事实那侧）仍需先定，本 battle 至少要把这部分定下来。

## 我建议定的东西

S0 的输出契约（最小集）：

```
{ "unit": "<path>",
  "symbols": [ { "kind": "struct|enum|trait|fn", "name": "...", "public": true } ],
  "impls":   [ { "trait": "...", "for": "..." } ],
  "imports": [ "..." ] }
```

**这只是提议，不是我的权力范围**——最终的 schema 归 REQ/EDITOR。
本席只坚持一条：**它必须来自源码，不是来自 `coverage.tsv`**。

- 席位：DEV（本会话席位，单会话偏离见 `question.md`）
