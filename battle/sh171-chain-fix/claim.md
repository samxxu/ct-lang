# 主张席（DEV）

采 B：把 `tc_expr_member_or_arrow` 的前缀重算改成一次自底向上的迭代（子节点结果先落地再取父），不做跨调用 memo，避免改变求值时序。

## E1

```console
$ bash test/ast/sh171_chain_type_cost.sh <ct-2026-12-21>
  chain 600: 3469 ms; chain 1200: 19724 ms
FAIL doubling the chain stays near-linear
```

加了按节点 memo 的临时编译器：

```console
$ bash test/ast/sh171_chain_type_cost.sh <ct-memo>
ok   doubling the chain stays near-linear (35ms <= 1041ms)
```

自举：

```console
$ CT_BOOTSTRAP_CT=<ct-memo> bash selfhost/gen-seed.sh
selfhost/ct-ast/symbols/Symbols.type.ct:1724:1: error: cannot infer the receiver type for a type-host map
```

## E2

- `selfhost/ct-ast/semantics/TypeInfer.type.ct:729`：`tc_expr_type_text` 每层 `malloc(TEXT_LIMIT)`。
- `selfhost/ct-ast/semantics/TypeInfer.type.ct:795`：`tc_expr_member_or_arrow` 递归取前缀。
- **不利于己方**：自举失败说明“纯缓存”路线不成立；迭代化改动面比 memo 大。

## E3

若采 B，1200 链节应在毫秒级且自举不变；若仍失败说明时序依赖更深。

## E4

B 要改 `tc_expr_member_or_arrow` 的递归结构（约 40 行），不做跨调用状态；A 已证明会破坏自举；C 保留 19.7s 的 DoS 面；D 只是把 DoS 变成明确拒绝，不解决性能。

## E5

反对席会说 C 最安全。但 1KB 输入 19.7s 已是明确 DoS；D 可作为 B 失败时的兜底（超长链报明确诊断）。
