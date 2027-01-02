# SH-198 · SEC-09 harness 在 UTF-8 locale 下选错样本文件（防路径注入断言空转）

| 项 | 值 |
| --- | --- |
| 模块 | `test/security/run.sh` |
| 严重度 | **P2**（测试 harness 缺陷：SEC-09 实测的是 `ct_runtime.c` 2 行 banner，而非生成的用户样本——断言长期空转） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 7c1f9ebf1（红证）、9f0972ea0（修复）；REV 复核窗签收挂账。
| 窗口 | **01-13～15**（审计快赢包扩容，pass-2 审计 2026-12-13 USER 批准） |
| 锚点 | `b44096aff`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | bootstrap 审计第二轮报告（外部，bonus finding） |

## 现象

`test/security/run.sh:236` 用 `ls "$d/out/"*.c | head -1` 取样本：UTF-8 collation 下
`ct_runtime.c` 排在 `'*x.c'` 之前，脚本实际检查的是 runtime banner 文件而非
含路径净化断言（`from *x.ct`）的生成样本。

## 修复方向

- 过滤掉 `ct_runtime.c`，或取样本前 `LC_ALL=C`；
- 属 `test/**`，[DEV 职责](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)，不触 bootstrap。

## 验收

- UTF-8 locale 下 SEC-09 实际检查对象为生成的 `.c` 样本；
- `test/security` 13 探针全 PASS（含 GCC 12 环境口径，见 [SH-191](sh191-stmtmatch-format-truncation-gcc12.md)）；
- 独立 PATCH。

## 处置（DEV，2026-12-20）

- 修复：`test/security/run.sh` 的 SEC-09 样本改为 `find "$d/out" -maxdepth 1 -type f -name '*.c' ! -name 'ct_runtime.c' -print | LC_ALL=C sort | head -1`，不再用 `ls | head -1` 受 locale 影响取错 `ct_runtime.c`。
- 红证：`test/ast/sh198_sec09_harness.sh`（`baseline: d46f67b3c`，修复前仍用 ls 取首个 .c）。
- 绿灯：结构探针通过；`test/security/run.sh` 13 探针 PASS；`check-all` 16 硬门禁通过。
