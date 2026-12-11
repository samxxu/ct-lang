# 主张 A：row-view

## E1 复现现状

```sh
grep -c 'pub static struct TModule \*get' selfhost/ct-ast/tir/TModule.h.ct
```

## E2 不利锚点

**不利于己方**：当前没有 `_view`，只有 6 个可变 accessor；文档目标与源码不一致。锚点：`docs/design/oo-type-spec.tsv:186`、`selfhost/ct-ast/tir/TModule.h.ct:460`。

## E3 理由

TIR 表是同一 session 内的行数组，靠 id 交叉引用；拆分对象会破坏 id/生命周期一致性。

## E4 迁移后果

删除 6 个 facade、保留记录、增加 `const` view；按 unit 编译，可回滚。

## E5 验收

`check-ast` 0 failed；6 个 const view；写穿 view 为 0。
