---
id: oo-refactor-1
head: 8162ba31d
trigger: TModule 6 accessor 的 row-view / 对象化分歧
proposer: claim-oo-1
opposition: counter-oo-1
judge: EDITOR
forbidden: 不改源码；不静默改 type-cap baseline
---

# battle oo-refactor-1

## 问题

`TModule` 的 6 个 accessor：

```text
stats_view / files_view / pools_view / body_view / adt_view / graph_view
```

应当保留为只读 row-view，还是把记录对象化？

## 判据

| ID | 判据 | 通过条件 |
| --- | --- | --- |
| J-1 | 保留 row，不强行对象化 | 6 个记录无独立生命周期/不变量，保持 row |
| J-2 | 只读可执行 | 6 个 view 为 `const`；写穿 view 为 0 |
| J-3 | 写者收回 owner | 写操作只经 `TModule` 行为方法 |
| J-4 | 可回滚 | 单批 diff 可 revert，check-ast 可复跑 |
