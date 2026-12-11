# 反对 B / 收窄为 A+

## E1 复现现状

```sh
grep -cE '^impl ct_Tmod' selfhost/ct-ast/tir/TModule.h.ct
```

## E2 不利锚点

**不利于己方**：对象化不能兑现字段私有性；`pub struct` 仍可被直接写。锚点：`docs/design/oo-type-spec.tsv:185`、`docs/decisions/D-087.md:29`。

## E3 理由

问题不是 row，而是可变返回；应把 view 改成 `const`，并把 141 处写者收回 `TModule` 行为，而不是造 6 个贫血对象。

## E4 迁移后果

A+ 只改 view 签名、写者调用和 `graph_has_cycle`；B 要改 333 个读点并新增 6 个无不变量的对象。

## E5 验收

6 const views；141 写穿归零；`graph_has_cycle` 存在；结构门禁通过。
