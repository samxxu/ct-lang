# battle oo-refactor-1

## 问题

`TModule` 的 6 个 accessor：

```text
stats_view / files_view / pools_view / body_view / adt_view / graph_view
```

应当：

A. 保留为 `TModule` 的只读 row-view；记录不对象化；
B. 把每个记录对象化，外部只能通过行为访问。

这是 OO 化程序中唯一会改变后续迁移形态的分歧：A 决定 row 继续存在，B 决定 TIR 表全部对象化。
