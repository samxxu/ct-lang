---
id: sh209-dg09-scope
head: 3e6d11b8b
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh209-dg09-scope — DG-09「文件级可变状态」的判定口径：(a) 值形态 vs (b) 单例存储

## 争点

DG-09 前五片按“一个文件一片”把值形态的文件级 `g_*` 收进记录字段后，第五片在卡面提出**实测更正**：按同一口径重扫
`selfhost/ct-ast/**` 仍有约 55 个文件带文件级数据定义，其中绝大多数是 `struct X g_emit` / `struct Parser g_parse`
一类**单例存储**（状态已被类型拥有，文件级只剩那一个实例）。据此提出二分：

- **(a) 值形态** `g_*`（`g_slice_used`、`g_lir_range_k`、`g_ct_cname_buf`、`g_deny_deprecated`）：真余量，逐片收进记录字段。
- **(b) 单例存储**（`g_emit`/`g_parse`/`g_lir`/`g_arena`/`g_diag`…）：不算 DG-09 的“藏状态”，不按本条清零；若要动另立卡
  （涉及 `get()` 形态与 ABI）。

争议点：该二分是否成立？DG-09 的验收口径应否覆盖 (b)？后续 `Diag.h.ct` / `ParseUnit.h.ct` / `Intern.h.ct` 三片按哪个口径判？

- 方案 A：采纳 (a)/(b) 二分——DG-09 只收 (a)，(b) 登记为独立问题（另立卡/决策），本卡不按文件计数清零。
- 方案 B：不采纳二分——DG-09 应覆盖全部文件级可变状态（含单例存储），后续片继续迁移 `g_emit`/`g_parse` 等。
- 方案 C：部分采纳——只把“文件级裸标量/指针”算 (a)，“struct 单例”算 (b)，但要求卡面给出可执行的定量基线与退出条件。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`3e6d11b8b`。
- 相关 Issue/CR：[SH-209](../../issues/selfhost/sh209-arch-hygiene-backlog.md)、[D-116](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-116.md)、
  battle `sh209-dg09-receiver`、[D-112](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-112.md)（路线型判决先例）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前文件级可变状态的**真实数量与构成**（值形态 vs struct 单例 vs 裸指针）可复现 | 用脚本对 `selfhost/ct-ast/**` 去注释后统计文件作用域非 `const` 数据定义，分类计数并给命令 |
| J-2 | 「单例存储」是否已满足 DG-09 的原始指控（零字段 `Ns` 藏状态）；`check-naming.py` 的 `ns_behavior` 与评审原文如何界定 | 引评审报告 DG-09 原文、`ns_behavior` 规则、前五片实际形态 |
| J-3 | 方案 A/B/C 的可行性与影响面（seed 重签、`get()` 形态、ABI、`--emit-c` 产物集、成本） | 估算迁移 `g_emit`/`g_parse` 一类的工作量与风险；对照前五片成本 |
| J-4 | 需要什么验收/退出条件与登记方式（卡面口径、是否需新 accepted D、owner/窗口） | 给可执行的定量基线与退出判据；对照 D-112/D-116 先例 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
