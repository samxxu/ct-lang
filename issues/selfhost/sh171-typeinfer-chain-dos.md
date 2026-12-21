# SH-171 · TypeInfer 链式输入 O(N³) 超时

| 项 | 值 |
| --- | --- |
| 模块 | semantics / TypeInfer |
| 严重度 | **P1（DoS）** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | SEC 批 01-27～02-02（master-schedule §5.2） |
| 来源 | [稳健性审计](../../docs/reviews/2026-12-11-antigravity-robustness-audit-evaluation.md) R-4 |

## 现象

- `q->p->p...` 300 节点 >3s；
- `p[0][0]...` 1000 节点 >6s；
- `tc_expr_type_text` 每层 malloc 64KB，并重走前缀；
- <1KB 输入可 CPU DoS。

## 修复

- memoize 链式类型；
- 避免每层 `TEXT_LIMIT` 分配；
- member/arrow/deref/index 改迭代；
- 加规模基准。

## 验收

- 1KB/10KB 链在时间上限内；
- 输出语义不变；
- 无新增泄漏；
- benchmark 进 ALG-3。

## 处置（DEV，2026-12-21）

- 复现：`q->p` 600 层 3.3s、1200 层 19.7s（超线性）；采样热点 `TypeInfer.tc_expr_type_text` → `tc_expr_member_or_arrow`，每层 `malloc(TEXT_LIMIT)` 且从根重算。
- 尝试：按节点 memo 使夹具降到 35ms，但**自举失败**（`Symbols.type.ct:1724 cannot infer the receiver type for a type-host map`），已回退（battle `sh171-chain-fix` 明令禁止该路线）。
- 采用 battle 裁决的兜底 D：`tc_expr_member_or_arrow` 对超过 **128 层**的成员链报 `member chain is too long (limit 128); split it into intermediate locals`，把 DoS 变成可诊断的拒绝。
- 红证：`test/ast/sh171_chain_type_cost.sh`（`baseline: 8db07967f`；1200 链节 19.7s）。
- 绿灯：夹具 3/3（1200 层带诊断拒绝、600/1200 近似线性、1200 层 8s 内）；`check-seed` 两轮逐字节（自举不受影响）；`g1`、`type_cap_report --check`、p88（`emitted_after` 193433）、`check-all` 16 硬门禁通过。
- 未做：真正的线性化（迭代式前缀求值）仍为性能债，需另立卡。
