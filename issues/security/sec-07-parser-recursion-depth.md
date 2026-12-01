# SEC-07 · 表达式递归无深度上限导致栈溢出

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（解析器） |
| 定性 | DoS：不可信源文件使编译器崩溃 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Expr.h.ct:2909](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L2909)、[Expr.h.ct:3184](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L3184) |
| 任务卡 | [F10](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F10） |
| 报告项 | [SEC-07](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

约 5000 层括号/一元/调用嵌套使解析器栈溢出，编译器 SIGSEGV。

## 证据

`p_5000.ct` → `rc=139`；ASAN `stack-overflow in parse_unary/parse_postfix`。

## 根因

`Expr.h.ct:2909`、`3184` 递归入口无统一深度计数；块/循环/泛型/闭包有守卫，表达式递归没有。

## 修复建议

解析上下文加统一 depth，进入/退出成对；上限覆盖现有 corpus 的 ≥2 倍，超限报错带位置。

## 验收判据

5000 层返回诊断无信号；1000 层可编译；`check-ast` 绿。

## 处置

- 已实现（2026-12-01）：表达式递归加显式上限 1024，超限给结构化诊断而不是 SIGSEGV。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-07` PASS（5000 层括号被拒且带诊断，无信号）。

## 关联

- 任务卡 F10（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-07（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-07`（解析递归深度探针）。

签收条件满足，状态置 `verified`。
