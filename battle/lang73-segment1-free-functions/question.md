---
id: lang73-segment1-free-functions
head: ad0b2ef63
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/lang73-segment1-free-functions — 段1的 Driver/Diag 顶层函数如何处置

## 争点

LANG-73 段 1 计划把 13 个 `.h.ct` 改名为 `.type.ct`，但 `.type.ct` 硬拒绝任何顶层函数定义；`cli/Driver.h.ct` 有 3 个带 `ct-free: callback/ffi` 的顶层函数（`drv_lir_body`、`ct_driver_bind`、`ct_driver_run`），`diag/Diag.h.ct` 有 1 个带 `ct-free: callback` 的顶层函数（`diag_loc`）。Q1 已签收“callback/ffi 定义留在 `.h.ct`，行为 host”，与段 1 的 13 个机械改名冲突。DEV 需要决定：A 方法化/去标签后迁 13；B 保持 Driver/Diag 为 `.h.ct`，只迁其余 11；C 把 4 函数拆到单独 `.h.ct` 再迁类型壳。

## 背景与触发

- 触发：B-5（段 1 预检发现 check-seed 失败；用户要求遇阻即 battle）。
- 当前 HEAD：`ad0b2ef63`。
- 相关：LANG-73 卡、Q1 事实签收、D-36/D-38、docs/planning/lang73-segment1-readiness.md、tools/p85_inventory.py。

## 逐条判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 不违反 Q1「callback/ffi 定义留在 `.h.ct`」的签收 | Q1/卡面 |
| J-2 | `.type.ct` 硬拒绝顶层函数，段 1 改完后 check-seed/自举通过 | 复跑 |
| J-3 | 段 1 的 13 个迁移目标或修订后的段计划可被 `lang73_census`/check-ast 机械核对 | census/门禁 |
| J-4 | 不扩大 SH-209/SH-195 的方法化范围，不新造 C ABI 破坏 | 报告 |
| J-5 | 段 1 的收口路径与 `docs/planning/lang73-segment1-readiness.md` 一致 | 文档 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
