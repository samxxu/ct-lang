---
id: lang79-window-1
head: bba1496b5
trigger: B-5
proposer: REQ
opposition: DEV
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/lang79-window-1 — LANG-79 Wave 0 定窗：M3 前（A）vs M3 后（B）

## 争点

LANG-79 Wave 0（E1+E2+E3 + D-79 追加 A1/A3/A5/A6，D-80 修订）卡面窗口写"02-03 锁形复核时定窗（候选：LANG-76 后 / M3 后）"，锁形复核已提前完成（2026-12-31），窗口悬空。REQ 主张 **A：插 M3 前**（LANG-76 → BOOT-C B3 → Wave 0 → M3）；DEV 反对席需证伪。C（随批穿插无独立窗）不是席位方案，如 A/B 均失效按 §7.10 出口另议。

## 背景与触发

- 触发：B-5（USER 2026-12-31 指令："这些未定的问题，你 battle 确定一下吧"）。
- 当前 HEAD：`bba1496b5`。
- 相关 Issue/CR：[LANG-79 卡](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md)、[D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md)、[D-80](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-080.md)、[master-schedule §5.2](../../docs/planning/master-schedule.md)。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | M3 窗（D-104 M2–M5 阶梯：`Lstmt.body` 旗舰 248→136B）的新写 match 代码能否一次以终态工效形态写入 | D-104/卡对照 |
| J-2 | seed/golden 重钉总次数最小化（E2 改发射 C 本身至少 1 次；差异 = M3 新代码是否二次迁移） | 决策对照 |
| J-3 | A6 度量门（自编译时长中位 ≥3% 且 C 可读）的对比基线干净 | 卡对照 + SH-230 |
| J-4 | D-128 队列不空窗维持（LANG-76 后队列不进空转） | dev-queue.tsv 检查 |
| J-5 | 下游顺延可控且不破坏 D-64/D-72/D-77 已批链 | 调度表对照 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | REQ |
| opposition | DEV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
