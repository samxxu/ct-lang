---
id: s0-audit-json-schema
head: cf483b72c
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, lib/**
---

# battle/s0-audit-json-schema — `ct audit --json` 输出什么

## 争点

SOURCE-AUDIT 的 S0 spike（12-22～23）交付物写的是：

> `ct audit --json Parser.h.ct`

**只有命令形态，没有 JSON 结构。** 而 S1（12-29）要「schema v1 全量 facts」——
`schema v1` 同样只在排期表里被提到，从未定义。

**S0 不过，S1 不开工。** 所以这条必须现在定，否则 12-22 那天 DEV 只能靠猜。

## 已有的数据（本席实查）

`test/planning/feature-audit-coverage.tsv` 是现有的唯一结构化数据：

```console
$ head -3 test/planning/feature-audit-coverage.tsv
# A1: F-ID -> existing fixture mapping (2026-12-10)
# status: candidate = path exists, not executed by A1; missing = no clear fixture; n/a = internal/compat
fid	feature	fixture	negative	status	note

$ wc -l < test/planning/feature-audit-coverage.tsv
61          <- 表头 3 行 + 57 条记录（F-01～F-57）
```

字段：`fid`（F-编号）/ `feature`（描述）/ `fixture`（路径）/ `negative`（负例）/
`status`（candidate/missing/n/a）/ `note`。

**这是「人工维护的映射表」，不是「编译器产出的事实」。** S0 要的 `ct audit`
显然是让**编译器**去看源码、产出 facts——两者是不同来源。

## 三条候选路线

| # | 做法 | 代价 |
| --- | --- | --- |
| **甲**：`ct audit` 只输出**代码结构事实**（每单元的符号、trait、impl、依赖） | 编译器已有大部分数据（普查工具证明了） | 需要定义 fact 的粒度；与 coverage.tsv 如何对接未定 |
| **乙**：`ct audit` 直接读 `coverage.tsv` 并输出它的结构 | 几乎无成本 | 那是**读表**不是**审计**，`ct` 变成表格美化器 |
| **丙**：两者的 join —— 代码事实 + fixture 映射 | 信息最全 | 最复杂；S0 是 spike，可能超范围 |

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | `schema v1` 是否在任何文档里被定义 | 全文档 grep |
| J-2 | S0 spike 的目标是什么（验证可行性 vs 定型 schema） | 读 D-075 与 rollout 文档的表述 |
| J-3 | 现有 `feature-audit-coverage.tsv` 的角色 | 读它的头注释与生成方式 |
| J-4 | 编译器现有能力能提供哪些 fact | 查 `--emit-model` 或普查工具已有的输出 |
| J-5 | S0 的「过/不过」怎么判 | 文档是否给了验收判据 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/** |

- 证据按 §7.7 E1–E5；最多 3 轮。
- **本 battle 不实现任何东西**，只裁定 S0 的输出契约。
- **单会话偏离**：三席同源，不得宣称独立复核。
