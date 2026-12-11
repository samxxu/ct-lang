# 主张 A：row-view

- TIR 表是同一 `TModule` session 内的行数组，不是独立生命周期对象；
- `stats/files/pools/body/adt/graph` 之间靠 id 交叉引用，拆成对象会破坏一致性；
- 外部消费者是 verifier/emitter，需要读行，不需要表自身行为；
- 只读 `_view` 已把“可修改”收回到 `TModule` 行为方法；
- 对象化会把 6 个数据记录变成 6 个贫血对象，只是把 struct 换成 class。

结论：保留 view，禁止 setter，禁止在 view 上挂行为。
