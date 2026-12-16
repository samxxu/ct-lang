# SH-202 · `Pkg` 写盘 `fflush` 失败短路 `fclose`（FILE\* 泄漏）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/pkg/Pkg.h.ct` |
| 严重度 | P2（资源泄漏，CWE-775；ENOSPC 场景） |
| 状态 | open |
| 窗口 | **M1/M2 批间空隙随批清，余量随 SH-195 窗（03-09～04-24）**（D-25 2026-12-16 USER 批准，比照 D-16 SH-199/200 先例；原"S7 后队列"作废——S7 已于 12-16 收口） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-06（`gcc -c -O1 -fanalyzer` file-leak） |

## 现象

Pkg.h.ct:915：`if (fflush(f) != 0 || fclose(f) != 0)` —— `||` 短路，
`fflush` 失败（如磁盘满）时 `fclose(f)` 被跳过，`FILE*` 句柄泄漏。

## 修复方向

- 无条件求值：`int fl = fflush(f); int cl = fclose(f); if (fl != 0 || cl != 0) {...}`。

## 验收

- 注入 fflush 失败负例 → fd 关闭（ASan 无 file-leak）；SEC 回归全绿；独立 PATCH。
