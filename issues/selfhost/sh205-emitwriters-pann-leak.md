# SH-205 · EmitWriters `pann` 错误路径泄漏

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/emit/EmitWriters.h.ct` |
| 严重度 | P2（堆泄漏，仅错误路径） |
| 状态 | open |
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-09（`gcc -fanalyzer` malloc-leak 人工甄别） |

## 现象

EmitWriters.h.ct:5387-5455：`pann = calloc(nargs, sizeof(*pann))` 后，
参数循环内多处 `return -1` 早退未 `free(pann)`。

## 修复方向

- 所有早退路径统一跳 cleanup label 或补 `free(pann)`。

## 验收

- ASan 下错误路径注入 0 leak；seed 两轮逐字节；`check-all` 绿；独立 PATCH。
