# SH-185 · `ct_runtime.c/.h` 缺 `LICENSE.EXCEPTION` banner

| 项 | 值 |
| --- | --- |
| 模块 | build / 生成器（AmalgamWriter / Module） |
| 严重度 | P2（合规） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 aa197c252（红证）、408d06202（修复：ct_runtime banner + goldens/p39 重钉）；REV 复核窗签收挂账。
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)） |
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

## 处置（DEV，2026-12-20）

- 修复：`Module` 的 `ct_runtime.c` / `ct_runtime.h` 生成 banner 加入 `LICENSE.EXCEPTION` 第二行；两个 runtime 产物均由 `ct_amalgam_source`/`ct_amalgam_header` 写入。
- 红证：`test/ast/sh185_runtime_banner.sh`（`baseline: 280bebb86`，修复前 ct_runtime.c 缺 banner；需用新构建编译器运行）。
- 绿灯：新编译器 c20 运行探针通过；`check-seed` 两轮逐字节；`check-emit-goldens` 的 sh130 multi runtime goldens 已更新；p39 r8 baseline 重签；`check-all` 16 硬门禁通过。
