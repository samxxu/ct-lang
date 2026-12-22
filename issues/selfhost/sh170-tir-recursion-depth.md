# SH-170 · 默认 TIR 路径递归栈溢出

| 项 | 值 |
| --- | --- |
| 模块 | tir |
| 严重度 | **P1（DoS）** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 fb833a56e、917ac1b17；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | SEC 批 01-27～02-02（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-3 |

## 现象

默认 `compile`/`build` 在 `EmitInvariant` 前运行 TIR；以下递归无深度保护：

- unary `!`/`-`；
- C-style cast；
- 左结合 `+`/`,`。

3.7 KB 输入可 SIGSEGV；`--ir=off` 能干净拒绝。

## 验收

- 上述链在默认路径报固定“too deep”诊断；
- 不 SIGSEGV；
- 不改变合法程序输出；
- `--ir=off` 仍干净；
- 回滚/负例。

## 处置（DEV，2026-12-21）

- 复现：`!`×6000、`-`×6000、`(int)`×6000、`1+1+…`6000 项均 SIGSEGV（信号 11）。
- 修复：`ExprBuilder` 增走查游标 `depth`（不改 `TbState`，其字段预算已固定），`expr()` 入口检查 `depth >= 512` 即报 `expression nesting is too deep (limit 512)` 并置 `failed`，各返回路径成对递减；语句入口重置。
- 红证：`test/ast/sh170_recursion_depth.sh`（`baseline: 08b48c734`；4 项全部段错误）。
- 绿灯：夹具 4/4（均带深度诊断、无信号崩溃）；`check-seed` 两轮逐字节；`g1`、`type_cap_report --check`、p88（`emitted_after` 重 pin 193422）、`check-all` 16 硬门禁通过。
