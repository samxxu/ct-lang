# SH-170 · 默认 TIR 路径递归栈溢出

| 项 | 值 |
| --- | --- |
| 模块 | tir |
| 严重度 | **P1（DoS）** |
| 状态 | **open** |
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
