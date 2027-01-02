---
id: sh199-200-closeout
head: cb18cb971
trigger: B-5
proposer: REQ
opposition: REV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh199-200-closeout — SH-199/200 能否仅凭 D-64 账面收口翻 verified，还是必须补独立 PATCH/注入证据

## 争点

SH-199（`lw_session_new` 解引用前未判空）与 SH-200（`set_source` 返回值丢弃）的代码修复、红/绿夹具、seed/check-all/CI 均已通过，但两卡验收包含「独立 PATCH」，且 SH-200 卡面要求 `fail_at=60/43` OOM 注入实跑证据。两卡均未 bump `CTC_VERSION`（仍 `1.9.0`）、无 CHANGELOG 条目；SH-200 的 fail_at 注入原始输出未归档。D-64 ⑧ 写「SH-224/225/199/200 账面收口（翻 verified）随批清」。

- 方案 A（主张）：D-64 ⑧ 是 USER 的账面收口授权，允许两卡直接翻 `verified`，独立 PATCH/OOM 细节留后续或在卡上记残余。
- 方案 B（反对）：卡面验收是硬判据，D-64 ⑧ 只授权收口动作、不豁免具体验收；必须先补 V-3/V-5 的独立 PATCH，并补 SH-200 的 fail_at 注入证据，才能 `verified`。

## 背景与触发

- 触发：B-5（用户指令或 §7.2 的 B-1…B-5）。
- 当前 HEAD：`cb18cb971`。
- 相关 Issue/CR：[SH-199](../../issues/selfhost/sh199-lower-session-deref-before-null.md)、[SH-200](../../issues/selfhost/sh200-setsource-return-ignored-sigsegv.md)、D-64 ⑧（[task-dispatch](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | D-64 ⑧ 的文本是否构成对 SH-199/200 独立 PATCH 验收的明确豁免 | 引 D-64 ⑧ 原文、SH-199/200 验收原文；区分「账面收口」与「验收豁免」 |
| J-2 | 两卡「独立 PATCH」是否已满足 | 检查 `CTC_VERSION`、`CHANGELOG.md`、tag/commit 关系 |
| J-3 | SH-200 的 `fail_at=60/43` OOM 注入证据是否已归档并可复现 | 检查夹具/输出；区分 checker 自建 DYLD 注入与卡面口径 |
| J-4 | 若需补 PATCH，是否可在不重写既有修复历史的前提下按 V-3/V-5 完成 | 查 AGENTS V-3/V-5 与 g8-version 的判定规则、已有补救先例 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
