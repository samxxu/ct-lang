# SH-184 · `realpath()` 固定 4096 栈缓冲 + shim 重复声明

| 项 | 值 |
| --- | --- |
| 模块 | build / ModuleBoundary |
| 严重度 | P2（可移植性） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 9d888a222（红证）、280bebb86（修复：realpath(in, NULL) + shim 去重）；REV 复核窗签收挂账。
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)） |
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

## 处置（DEV，2026-12-20）

- 修复：`ct_norm_path` 改用 POSIX.1-2008 `realpath(in, NULL)`，不再使用固定 `char buf[4096]`；realpath 返回的分配块通过既有 `program::BuildTextNs::prog_text_free` 释放，避免新增直接 libc `free` 触发 SH-194 棘轮。
- shim 去重：`Module.shim.h` 删除重复的 `realpath` 声明，单一出处留在 `ModuleBoundary.shim.h`。
- 红证：`test/ast/sh184_realpath.sh`（`baseline: 008b8561e`，修复前失败：固定 4096 缓冲仍在）。
- 绿灯：该探针通过；`check-seed` 两轮逐字节；p88 `emitted_after` 重 pin 为 193242；`check-all` 16 硬门禁通过。
