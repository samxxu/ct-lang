# battle/s1-facts-scope 反对席（REQ）— S1 不能把 v1 缩成「核心子集」，只能重排窗口

## 立场摘要

我反对把「S1 交 schema v1 全量 facts」改写成「S1 交核心子集」。
D-070 是 USER accepted 的 schema；S1 的分期只能在**不改变验收对象**的前提下做；
否则应报 USER/REQ 重定窗口，而不是由 DEV 自行降格；同时 S1 必须是编译器侧
单次全量路径，不能退回逐单元。

## E1 — 命令与原始输出

主张席的实测复核成立：

```console
$ ct build --emit-c -o dir --emit-model dir/m.json -I selfhost/ct-ast selfhost/ct-ast/main.ct
model keys: ['schema','schema_version','compiler','file','structs','enums','functions']
```

```console
$ time (ct build ... )
real 0m46.614s
```

```console
$ grep -n 'types\|functions\|globals\|nodes\|features' docs/decisions/D-070.md
14:1. 事实摘要：units / types / functions / globals / features；
15:2. 选中结构节点：`nodes`，只含规则需要的 AST 结构；
```

## E2 — 锚点

- **【核心】** `docs/decisions/D-070.md:14-15`：v1 的字段集包含 `globals` / `nodes`；
- **【核心】** `docs/planning/feature-audit-rollout.md:130`：「S1 不过，S2 不开工」——
  `nodes`/`globals` 缺了，S2/S3 的 H/W 规则**没有输入**；
- **【核心】** `docs/decisions/D-069.md:37`：「单次全量 audit < 5 秒」——它要求的是
  全量路径，不是逐单元 build；
- **【不利于我，承认】** 46.6s/单元、128 单元远超 5s 是实测；S1 的 3 天窗口确实
  装不下一个全新的全量 AST 导出 + 全部字段。

## E3 — 可证伪预测

若我的方向正确：

1. S1 若只交核心子集，S2 的 H/W 规则会在 `nodes`/`globals` 处**实际开工失败**——
   这会以 S2 的依赖缺口表现出来；
2. S1 若把核心子集标成 `schema: ct-audit/v1`，下游会把缺字段误当完整（这正是
   D-070:117 的 minor 条款反过来用的坏例子）；
3. 若 3 天窗口装不下，报 REQ 重排后 S1 仍在原验收对象下完成，不会牺牲字段。

## E4 — 代价量化

| 方案 | 代价 | 最坏结果 |
| --- | --- | --- |
| **按反对席：不缩对象、窗口/阶段重排** | S1 延期或 S2 顺延 | 时间变长，但 schema 与 S2 输入完整 |
| **按主张席原乙：S1 交 1.0 核心算完** | 短期快 | 下游拿 v1 缺字段；S2/S3 再补一轮 |
| 丙 外部扫描 | 违反 D-069:29 | 第二套 parser，长期分叉 |

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点：**「17.5s/次（实测 46.6s/次）×128 远超 5s；3 天装不下全量，
分层是让 S2 按期开工的唯一路径。」**

**这个实测我接受，但它恰好支持我的结论而不是「缩减字段」**：
D-069 的 <5s 要求已经明说了全量路径，S1 的验收对象本来就包括这个难点。
如果装不下，就应当把 S1 窗口/阶段重排，让 S1 在完整 v1 目标下完成；
而不是把 `nodes` 从 v1 里拿去换时间。**主张席修订后的说法（验收对象不缩、
S1 在 S1a+S1b 都完成前不算完、装不下报重排）我可以接受**——这就是我的位置。

- 席位：REQ（本会话，单会话偏离见 `question.md`）
