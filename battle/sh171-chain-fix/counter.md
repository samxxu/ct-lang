# 反对席（REQ）

采 D：先收紧链长上限（例如 128 层）给明确诊断，把性能优化交给后续专项，避免在自举敏感区做结构性改动。

## E1

```console
$ bash test/ast/sh171_chain_type_cost.sh <ct-head>
FAIL 1200-link chain within 8s: 19791ms
```

## E2

- `selfhost/ct-ast/semantics/TypeInfer.type.ct:729` 的每层 `TEXT_LIMIT` 分配。
- `selfhost/ct-ast/symbols/Symbols.type.ct:1724` 是自举失败的证据点。
- **不利于己方**：D 会拒绝合法的长链代码（语义收紧）。

## E3

若采 D，1200 链节应在 128 层处报明确诊断，构建失败且耗时可忽略。

## E4

D 只需十几行和一条诊断；B 要改推断递归，风险与改动面都更大。

## E5

主张席的“1KB 输入 19.7s 是 DoS”成立；但 D 已消除 DoS，B 可作为后续性能任务。
