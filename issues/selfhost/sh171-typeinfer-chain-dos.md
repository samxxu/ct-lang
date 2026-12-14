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
