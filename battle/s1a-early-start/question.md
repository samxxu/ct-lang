---
id: s1a-early-start
head: b668eea46
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/s1a-early-start — S1a 能不能在 12-18～24 的空窗提前开工

## 争点

`battle/s1a-facts-scope` 把 S1 定为 S1a（12-29～31）+ S1b（不得晚于 01-05）。
现在（12-18）12-18～24 的 **selfhost 源码线实际腾空**（SH-190 已由执行方落卡，
SH-203 已修，SH-206 仍等 REV），而 S1 原窗 12-29 才开始。

**问题**：S1a 是否允许提前利用 12-18～24 的空窗开工？

| 选项 | 内容 | 代价 / 风险 |
| --- | --- | --- |
| **甲 提前开工** | 12-18 起做 S1a；若 REV 裁决 SH-203/206 插队，S1a 让位 | 若 REV 插入新 P1，S1a 半做；跨窗需让路 |
| **乙 等原窗** | 12-18～24 不碰 selfhost 源码线，等 12-29 再开 S1a | 8 天空窗（D-19 教训：空窗就是浪费） |

## 背景与触发

- 触发：B-5（用户指令：排期推进 + 拿不准就 battle）。
- 当前 HEAD：`b668eea46`。
- 相关：`battle/s1-facts-scope`（S1 范围）、D-42（S0 已完成）、D-38（12-18～24
  源码线实际腾空 + REV 裁决后 203/206 插队）、D-19（窗口不浪费）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | S1 原窗与当前日期 | `master-schedule.md:37` |
| J-2 | 12-18～24 源码线是否实际腾空 | `task-dispatch-2026-12-13.md:45`（D-38） |
| J-3 | 提前开工是否与已裁定的 S1 分步冲突 | `battle/s1-facts-scope/verdict.md:40-47` |
| J-4 | SH-206 仍是 open 且等 REV | issue 头 |
| J-5 | 「空窗不浪费」的先例 | D-19/D-28 记录 |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REQ |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, test/**, docs/** |

- 本 battle 只裁定排期；不改代码/文档。
- 单会话偏离：三席同源。
