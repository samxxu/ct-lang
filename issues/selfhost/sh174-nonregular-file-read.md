# SH-174 · 目录/非普通文件输入导致 `ftell`/malloc 异常

| 项 | 值 |
| --- | --- |
| 模块 | build / Module::read_file |
| 严重度 | **P2** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 cb389dc4d、e2158bcd0；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 02-03～05（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-7 |

## 现象

`ct compile /tmp -o x.c`：

- `fseek/ftell` 未检查；
- `ftell` 返回 `LONG_MAX`；
- `malloc` 巨大值，Valgrind fishy size；
- 误导性 OOM。

另有 `>2GiB` 文件 `(int)sz` 截断风险。

## 修复

- 只接受普通文件；
- 检查 `fseek/ftell` 错误；
- 用 `size_t` 并检查上限；
- 目录/FIFO 负例。

## 验收

- 目录/FIFO 输入报固定错误；
- 正常文件不变；
- 大文件不截断。

## 处置（DEV，2026-12-21）

- 复现：目录输入只报 `short read`（OpenGroup 语义误导）；FIFO 输入**挂起**（10s 超时）。
- 修复：
  - `Module::read_file` 先 `stat` 并要求 `S_ISREG`，否则报 `the input is not a regular file`；同时检查 `fseek`/`ftell` 返回值，并用 `st_size > 2147483646` 拒绝超大输入（避免 `(int)` 截断）。
  - `cli::Driver` 的层预扫描在 `fopen` 之前同样做 `stat`/`S_ISREG` 判断——FIFO 就是在这一步挂起的。
- 红证：`test/ast/sh174_nonregular_input.sh`（`baseline: 97c77187e`；目录诊断不清、FIFO 超时）。
- 绿灯：夹具 3/3；`check-seed` 两轮逐字节；`g1`、p88（`emitted_after` 193632）、`check-all` 16 硬门禁通过。
