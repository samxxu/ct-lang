---
id: SH-214
title: "LwStmtRec 迁 companion 后 LIR 降低报 39 处 E-IR-103（批 2/3 同形态却成功）"
status: open
area: selfhost
severity: P3（阻断 S7-02 批 4，不影响已发布行为）
opened: 2026-12-16
confirmed-by: DEV（本会话）
---

# SH-214 · 同形态迁移在 LowerStmt 上无法通过 LIR 降低

## 现象

按批 3（`LowerTypes.h.ct` 的 `LwTypesRec` → `LwTypesStep`）**完全相同**的形态迁移
`LowerStmt.h.ct` 的 `impl LwStmtRec for LowerSession`（8 方法 / 465 行 / 142 处
`self->`）后，编译在 LIR 降低阶段失败：

```console
$ TMPDIR=/tmp/p4 /tmp/ct-seed-s202 build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/p4
selfhost/ct-ast/lir/LowerStmt.h.ct:937:0: error: call has no resolved target [E-IR-103]
...
39 个同类错误（列号均为 0）
rc=1
```

对照：批 2（`LwExprRec` 26 方法 / 1063 行）、批 3（`LwTypesRec` 8 方法）用同一
recipe 一次通过，`check-ast` 1898/0。

## 已排除

| 假设 | 试验 | 结果 |
| --- | --- | --- |
| 注入 `struct LowerSession *st` 局部 | 批 3 实际**没有** `st`（0 处），批 2 才有 | 去掉 `st` 后仍 39 错 |
| 链式接收者 `self->s->X()` 不被接受 | `LowerTypes.h.ct` 有 22 处活的 `self->s->` | 假设不成立 |
| 字段名 `s` 与参数 `s` 遮蔽 | 把宿主字段改名 `session` | 仍 39 错 |
| 括号失衡 | 每步断言 depth 不变 | 均通过 |
| 方法被吞 | 方法数断言恒为 8 | 均通过 |

## 影响

- S7-02 LowerSession 停在 **105**（批 1/2/3 已交付 160→139→113→105）；
- 批 4 目标 105→97 未达成，SH-179 收口延后；
- **不影响**已发布行为：`check-ast` 1898/0、seed 两轮逐字节都在 HEAD 上成立。

## 下一步（留给后续会话）

最小复现：把 `LowerStmt.h.ct` 的 8 个方法逐个搬到一个**只含 1 个方法**的
trait host，确认单独迁移是否能过 LIR 降低；逐步加到 8 个，定位触发阈值。
`LowerStmt` 与 `LowerTypes` 的关键差异是前者方法体里**嵌套块**
（`{ int sk = ...; }`）更多，且互相递归更密。
