# SH-185 · `ct_runtime.c/.h` 缺 `LICENSE.EXCEPTION` banner

| 项 | 值 |
| --- | --- |
| 模块 | build / 生成器（AmalgamWriter / Module） |
| 严重度 | P2（合规） |
| 状态 | **open** |
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](../../docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-6（外部报告 P2-1，本地复核确认） |

## 现象

全部 122 个编译器 `.c` 文件第 2 行带
`/* Generated output is not covered by the GPL and may be used without restriction (LICENSE.EXCEPTION). */`
（例 `Driver.c:2`）；`ct_runtime.c` / `ct_runtime.h` 缺该行，
与 [AGENTS.md](../../AGENTS.md) §7"输出例外必须随产物走"冲突。

## 修复方向

在 `selfhost/ct-ast/build/AmalgamWriter.h.ct` / `Module.h.ct` 的
`ct_runtime` 生成路径补 banner 行。

## 验收

- 再生成后所有 123 个 `.c` 与全部 `.h` 第 2 行（或头两行内）均含 `LICENSE.EXCEPTION`；
- `check-all` 绿；seed 两轮逐字节。
