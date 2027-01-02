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

- [x] 最小复现夹具（Counter even/odd）编译运行通过；
- [x] D-116 判据同源，其卡面 open 项关闭；
- [x] 五线/四线口径全绿（含 seed 两轮逐字节）；
- [x] SH-209 DG-09 塌缩解禁（队列 deps 链生效：本行 done=1 后下一轮可派发）。

## 关联

[SH-209](../selfhost/sh209-arch-hygiene-backlog.md)（DG-09 塌缩）·
[D-107](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-107.md)（触发式改名链尾）·
[D-137](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)（裁定七 seat-map）· USER 2027-01-02 裁 A


## 处置（DEV，2027-01-02）

- **前向可见性**：`selfhost/ct-ast/grammar/Parser.h.ct` 的固有 `methods` 方法体全部延迟到单元顶层声明完成后再回放（去掉 LANG-80 迁移标记门与 16 参/512 上限；`l80_def` Vec 无固定容量），同块兄弟方法可互相前向调用；`emit/DeclWriter.type.ct` 的私有前向原型在 build/compile 两模式均按方法节点的 bit8 按需发射（无前向调用的既有 C 输出逐字节不变）。
- **D-116 同批**：`grammar/Expr.h.ct` 的 `pf_call_inherent` 读取 N_METHOD 自身的 `.c`（`static` 位）；`static` 方法经实例句柄（`.`/`->`）调用时改发 `aux=11` 静态调用并丢弃接收者，不再物化 `_ct_tmpN`；原型/定义/调用点三处同读 `.c` 位。
- **夹具**：新增 `test/ast/ctc_fwd_methods.sh`（A Counter even/odd 编译运行；B D-116 S2 多单元 `Pool::get()->text(n)`；C D-116 S5b 私有 static helper），接 `selfhost/check-ast.sh`；红提交 `02c52ea65`（baseline `5056d58d4`，rc=1，0 passed/3 failed）→ 绿（4 passed/0 failed）。
- **验收**：两段自举 seed 重签 + `check-seed` 两轮逐字节；`check-ast` / 定向夹具 / 全门禁见提交正文；`p88_metrics` live pin 141676→141682，`lang73-census` Parser/Expr 行更新；`docs/language-spec.md` 与 `.en.md` 记录前向可见与 static 接收者判据。
