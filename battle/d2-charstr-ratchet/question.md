---
id: d2-charstr-ratchet
head: 27335d28b
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**
---

# battle/d2-charstr-ratchet — D2 收敛 grower 与 SH-227 `char *` 棘轮冲突时怎么解

## 争点

SH-195 D2 的收敛做法是「一个单元只留一处 `realloc`」，需要引入一个带指针形参的 grower
（`T *rows, int *cap, …` 或 `void *rows, …`）。SH-227 的 `charstr` 棘轮把 `char *` 拼写钉成
只降不升。在 `build/AmalgamWriter.h.ct`（成熟测试：build 域 `realloc` 10 → 7）上实测出现：

- 用 `int *` 作形参 → 每个调用点多一个 `(char *)` / `(char **)` 转型 → 本单元 `char *` **285 → 286**，13h 判红；
- 再补一个「指针行专用 grower」→ 又 +6（净 292），更糟；
- 换 `void *` 形参则 `char *` 不增，但该单元 `void *` 记录从 0 → 4（libc-ratchet 需登记）。

两个方案：

- **P1（DEV）**：允许**一次**「为 D2 收敛引入的指针形参」把相应单元的 `char *` 基线 +1 并记录
  理由（同 `void *` 登记例外的形式），此后仍只降不升。
- **P2（ARCH）**：不改棘轮。D2 收敛一律用 `void *` 形参（`void *` 在 libc-ratchet 里登记），
  `char *` 一律不得为收敛涨价。

## 背景与触发

- 触发：B-5（USER 2026-12-25「继续，不要停」/「不确定的就 battle」）。
- 当前 HEAD：`27335d28b`。
- 相关：SH-195 D2（slice ⑫ 实测）、SH-227、`tools/gates/charstr-ratchet-baseline.tsv`、
  `tools/gates/libc-ratchet-baseline.tsv`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 两种形参在 `AmalgamWriter` 上的实际计数增量 | `python3 tools/gates/charstr_ratchet_check.py . --report`、`bash tools/check.sh libc-ratchet` |
| J-2 | 两种做法的 D2 收益是否相同 | `sh test/gates/d2_build_realloc.sh`（build realloc 目标 7） |
| J-3 | 登记例外是否已有先例与格式 | `tools/gates/libc-ratchet-baseline.tsv` 的手工 pin 行 + 卡面记录 |
| J-4 | 对 seed / p88 / type_cap 的影响 | `gen-seed`、`test/ast/p88_metrics.sh`、`type_cap_report.py` |

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | ARCH |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/** |
