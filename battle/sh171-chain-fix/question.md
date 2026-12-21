---
id: sh171-chain-fix
head: 8db07967f
trigger: B-5
proposer: DEV
opposition: REQ
judge: EDITOR
forbidden: selfhost/**, test/**, docs/**
---

# battle/sh171-chain-fix — 成员链类型推断 O(N²) 的修法

## 争点

`q->p->p->...->v` 600 链节 3.3s、1200 链节 19.7s（超线性）。采样热点在 `TypeInfer.tc_expr_type_text` → `tc_expr_member_or_arrow`：每层 `malloc(TEXT_LIMIT)` 并从根重算。DEV 加按节点 memo 后夹具 35ms、红证转绿，但 **`ct-ast` 无法自举**（`Symbols.type.ct:1724 cannot infer the receiver type for a type-host map`），只缓存成功结果仍失败。备选：B 迭代化（自底向上一次遍历缓存子节点），C 不改（记为性能债，红证保留），D 收紧链长上限（超限即拒绝）。

## 判据（J-1…J-5）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 消除超线性（600/1200 近似线性） | 夹具 |
| J-2 | 自举与 check-seed 仍绿 | check-seed |
| J-3 | 类型推断语义不变（goldens/诊断不变） | check-all |
| J-4 | 不引入时序依赖或隐藏副作用 | 评审 |
| J-5 | 可在单任务内收口并回滚 | 提交范围 |

- 证据按 E1–E5；最多 3 轮。
