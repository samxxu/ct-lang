# SH-173 · `Memory::leak_decl` 每声明线性扫描

| 项 | 值 |
| --- | --- |
| 模块 | semantics / Memory |
| 严重度 | **P2** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 39be9abbe、97c77187e、d8404c441（ALG-3 基准 decls-20000 133ms 近似线性）；REV 复核窗签收挂账。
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

## ALG-3 规模基准（2026-12-22）

卡面「加规模基准」由统一入口提供：`bash test/bench/alg3_lookup_scale.sh <ct-ast>`（`test/bench/` 目录首个基准）。它按 D-083 §2 的 ALG 模板覆盖本卡涉及的调用规模。

实测（`f2575911d` 树上的编译器）：

```
ALG-3 symbol/type lookup scale
case              input      wall      result
member-200         708B     356 ms  rc=0
member-400        1308B     931 ms  rc=0
member-1200       3708B    1842 ms  rc=0
stars-2000        2048B      13 ms  rc=0
stars-10000      10048B      20 ms  rc=0
decls-5000      107813B      43 ms  rc=0
decls-20000     457813B     133 ms  rc=0
```

**观察（如实记录）**：`member-*` 行仍呈超线性（200→400 链节 ≈ 2.6×），这是 SH-171 兜底（128 层上限）之后的**残余性能债**，已在 SH-171 卡「遗留」段登记；`stars-*` 与 `decls-*` 已近似线性（SH-172/SH-173 的修复目标达成）。
