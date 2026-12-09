# v1.4.2 · Result by-value 泛型载荷所有权修复

| 项 | 值 |
| --- | --- |
| 版本 | `1.4.2`（PATCH） |
| 状态 | 已排期（2026-12-09，v1.4.1 审计后） |
| 范围 | 仅 SH-151；不改语法/ABI |
| 依据 | `issues/selfhost/sh151-result-byvalue-payload-leak.md`、v1.4.1 P-4 证据 |

## 验收

- `Result<Vec<int>,int>::ok(v)` / err / String / ADT 四种载荷 `leaks` 0；
- 递归 Result 与 `?` 传播无泄漏；
- check-all 10、seed 两轮、goldens、pkg、security、sanitizer；
- tag v1.4.2。
