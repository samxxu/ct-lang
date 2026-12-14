# SH-174 · 目录/非普通文件输入导致 `ftell`/malloc 异常

| 项 | 值 |
| --- | --- |
| 模块 | build / Module::read_file |
| 严重度 | **P2** |
| 状态 | **open** |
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
