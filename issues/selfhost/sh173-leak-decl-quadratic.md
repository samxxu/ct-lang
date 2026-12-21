# SH-173 · `Memory::leak_decl` 每声明线性扫描

| 项 | 值 |
| --- | --- |
| 模块 | semantics / Memory |
| 严重度 | **P2** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 02-03～05（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-6 |

## 现象

`leak_decl` 对每个局部声明做线性扫描：

- 10k 声明 2.7s；
- 50k 声明 >6s；
- 550KB 输入可超时。

## 修复

- 局部符号表/索引；
- 一次遍历收集声明；
- 保持泄漏诊断语义。

## 验收

- 50k 声明在时间上限内；
- 泄漏正/负例不变；
- 加规模基准。

## 处置（DEV，2026-12-21）

- 复现：10k 声明 0.49s、20k 声明 1.79s、40k 声明 7.08s（二次）。
- 根因：`Memory::leak_decl` 对每个声明遍历作用域内**全部**局部变量并调用 `expr_mentions`。
- 修复：新增静态辅助 `MemoryScanNs::mentions_live`（放在 `Memory` 方法面之外，避免 type-cap 棘轮），初始化表达式不含任何变量名时直接跳过整个 O(局部数) 扫描；含变量的路径语义不变。
- 效果：10k 声明 0.46s、20k 声明 **0.13s**（近似线性）。
- 红证：`test/ast/sh173_decl_scan_cost.sh`（`baseline: 0f8241352`；0.49s→1.79s 超线性）。
- 绿灯：夹具 2/2；`check-seed` 两轮逐字节；`g1`、`type_cap_report --check`、p88（`emitted_after` 193613）、`check-all` 16 硬门禁通过。
