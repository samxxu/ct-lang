# SH-184 · `realpath()` 固定 4096 栈缓冲 + shim 重复声明

| 项 | 值 |
| --- | --- |
| 模块 | build / ModuleBoundary |
| 严重度 | P2（可移植性） |
| 状态 | **open** |
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](../../docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-5（外部报告 P1-5，本地复核确认） |

## 现象

- `bootstrap/ct-ast/ModuleBoundary.c:712-713`：`char buf[4096]; if (realpath(in, buf))`
  假设 `PATH_MAX <= 4096`。POSIX 允许 `realpath` 写至 `PATH_MAX`（且部分平台
  `PATH_MAX` 未定义或更大），存在越界写风险；
- `Module.shim.h:12` 与 `ModuleBoundary.shim.h:13` 逐字重复
  `extern char *realpath(const char *path, char *resolved);`。

## 修复方向

- 改用 POSIX.1-2008 `char *rp = realpath(in, NULL);`，用后 `free(rp)`；
- shim 去重（单一出处）。

## 验收

- `PATH_MAX` 论证或超长路径负例（容器内 `PATH_MAX` 受控环境可测）；
- 上游 `.ct` 修改 + seed 再生成；`check-all` 绿；seed 两轮逐字节。
