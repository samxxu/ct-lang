---
id: CTC-FWD-METHODS
title: "ctc 编译器能力：methods 成员表前向可见性（+ D-116 同批）——SH-209 DG-09 塌缩前置"
status: open
area: compiler
severity: P1（SH-209 DG-09 塌缩 180 单实现 trait 的硬前置）
opened: 2027-01-02
confirmed-by: USER（2027-01-02 裁 A："按你的建议来选 A 吧"）
---

# CTC-FWD-METHODS · methods 前向可见性修复单

## 裁定来源

SH-209 DG-09 塌缩前置阻塞实测（`6dd84d397`，pi 最小复现）→ 三选一裁决，
USER 2027-01-02 批 **A**（先立独立 ctc 修复单，一次解锁全部塌缩，不采 B 半成品路线）。

## 缺陷实测（pi，HEAD seed 编出的 /tmp/ct209）

```ct
struct Counter { int n; }
methods Counter {
    int even(int k) { if (k == 0) return 1; return self->odd(k - 1); }
    int odd(int k)  { if (k == 0) return 0; return self->even(k - 1); }
}
// $ ctc main.ct -o main.c
// main.ct:8:1: error: no method 'odd' for type 'struct Counter'  (rc=1)
```

- `methods` 成员表**按声明顺序解析**，后声明方法对先声明方法不可见（无前向可见性）；
- `odd` 先定义、`even` 后定义 → `odd` 行报 `no method 'even'`（同根因，非顺序特例）；
- **自递归已可用**（`self->down(k - 1)` 编译运行成功）——只缺同块内兄弟方法前向调用。

## 修复口径

1. **前向可见性**：`methods` 块成员表先收集全部方法签名再解析调用点（或等价前向
   声明机制）；语义不变，仅解析序放宽；
2. **D-116 同批**：`impl` 内 `static` 经实例句柄调用时原型/定义/调用点判据不同源
   （[ct-ast-static-instance-receiver.md](../selfhost/ct-ast-static-instance-receiver.md)，open）；
3. 红→绿：卡面留最小复现红证 + 修复后绿证；check-all / seed 两轮逐字节；
4. 修后解锁：SH-209 DG-09 塌缩（180 单实现 trait 删除、methods 直接定义，USER
   2027-01-02 裁定）按文件/域分片执行。

## 验收

- [ ] 最小复现夹具（Counter even/odd）编译运行通过；
- [ ] D-116 判据同源，其卡面 open 项关闭；
- [ ] 五线/四线口径全绿（含 seed 两轮逐字节）；
- [ ] SH-209 DG-09 塌缩解禁（队列 deps 链生效）。

## 关联

[SH-209](../selfhost/sh209-arch-hygiene-backlog.md)（DG-09 塌缩）·
[D-107](../../docs/decisions/D-107.md)（触发式改名链尾）·
[D-137](../../docs/decisions/D-137.md)（裁定七 seat-map）· USER 2027-01-02 裁 A
