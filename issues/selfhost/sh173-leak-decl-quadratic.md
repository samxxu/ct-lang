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
