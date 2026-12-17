---
id: s1a-core-fields
head: 76cb020ce
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s1a-core-fields — S1a 的 features 与 trait/interface/methods 算不算核心

## 争点

`s1-facts-scope` 把 S1a 核心写成「units / types / functions / 字段可见性 /
features」，并留下一句「具体哪些字段算 S1a 核心，REQ 可在 12-29 前调整」。
现在 S1a 已交：

- units、struct/union/enum + fields + visibility、自由函数（name/cname/
  visibility/returns/line/params）；
- **没有** features（`coverage.missing` 明列）；**没有** trait / interface /
  ADT 方法、`variants[]`。

要裁定：这些缺口是「S1a 未完」，还是「S1b 的字段，不算 S1a 核心」？

| 选项 | 内容 |
| --- | --- |
| **甲** | features 与 trait/interface/methods 都算 S1a 核心；S1a 直到齐备才算完 |
| **乙** | 二者都移到 S1b；S1a 以现有字段收口（`coverage` 明列缺口） |
| **丙（本席倾向）** | **features 移到 S1b**（需要 F-ID join/标注机制，S0 只到 16%）；**trait 及其方法留在 S1a**（编译器有 Trait/MethodSig 表）；inherent 方法与 ADT `variants[]` 可另议 |

## 背景与触发

- 触发：B-5（用户指令：排期推进 + 拿不准就 battle）。
- 当前 HEAD：`76cb020ce`。
- 相关：`battle/s1-facts-scope`（S1a/S1b 划分）、S0 报告（feature 覆盖率 16%）、
  D-070（types/functions/features 定义）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | S1a 核心原话与「可调整」条款 | `battle/s1-facts-scope/verdict.md` |
| J-2 | D-070 的 types / functions / features 字段定义 | `docs/decisions/D-070.md` |
| J-3 | feature 的 F-ID join 现状 | S0 报告 + `tools/ct_audit.py` |
| J-4 | 编译器里 trait 与方法的可用性 | `Symbols.h.ct` 的 Trait / MethodSig |
| J-5 | 当前 draft 的实际覆盖 | `EmitHeader.h.ct` 的 coverage 与输出 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 本 battle 只裁定字段边界；不改代码。
- 单会话偏离：三席同源。
