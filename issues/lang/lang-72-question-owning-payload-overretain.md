---
id: LANG-72
title: "`?` 错误传播对 owning payload 的 over-retain（`_ct_eN` 引用不释放）与值上下文缺 host Drop"
status: verified
area: lang
severity: P1
opened: 2026-12-12
source: TEST-35 §关联发现（USER 2026-12-12 批准立项）
window: "已完成 v1.7.18（2026-12-16，先红后绿 verified）——较 M2 provisional 窗提前约两周；M2 首项已消化"
---

# LANG-72 · `?` owning payload over-retain

## 现象

[TEST-35](../testing/test35-result-release-asymmetry.md) §关联发现记录的第二个缺陷（与
TEST-35 已修的"标量复合实参误清 owning 局部 AutoDrop 行"**不同源**）：

`emit/EmitWriters.h.ct` 的 `?` 错误传播边把 `qt.err` 浅拷贝到 `_ct_eN`、
将 `qt` 清零，再调 `Result::err(_ct_eN)`。工厂入口 retain / 出口 release
相抵后，result 的 elem retain 另加一，但 **`_ct_eN` 自己的那一次引用从未释放**。
值上下文（`long v = inner()?;`）还缺 host Drop。

repro 在修复后编译器（`CTC_VERSION 1.7.11`）上仍复现；原始记录见 TEST-35 卡内代码块。

## 期望行为

| # | 判据 |
| --- | --- |
| A1 | `?` 错误边的错误载荷恰好多保留一份（工厂转交那份），无泄漏（LSan/引用计数断言 0） |
| A2 | 值上下文 `T v = inner()?;` 在错误边释放临时 result 的 owning 载荷（host Drop 存在的类型） |
| A3 | 成功路径行为零变化；非 owning payload 的 `?` 生成 C 与 1.7.11 逐字节可比（或 golden 更新说明） |
| A4 | 负例固定：深传播链（≥3 层 `?`）每层恰一次 retain/release 对 |
| A5 | ASan/UBSan/LSan 干净；`check-all` 10 门绿 |

## 红证要求

开工前以 `CTC_VERSION` 当前 worktree 复跑 TEST-35 §关联发现的 repro，确认仍红并记录
commit；若已不红（被其他改动顺带修复），转 REV 复核后按 verified 收口。

## 范围外

- 不改 `?` 运算符语法与错误类型语义；
- 不做 Rc/Arc/Weak（MEM-OWN M2 主体）；
- 不重写 EmitWriters 错误边结构，只补齐 retain/release 对与 host Drop。

## 排期

**已完成 v1.7.18（2026-12-16）**——较 M2 provisional 窗（原 2027-01-01～05；2026-12-13 压缩排期前移）提前约两周。
归 [master-schedule](../../docs/planning/master-schedule.md) §5.2。

## 交叉引用

- [TEST-35](../testing/test35-result-release-asymmetry.md)（来源 + repro）
- [SH-156](../selfhost/sh156-struct-drop.md)（Drop 语义，M1 同片）
- [memory-model-roadmap](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) M2

## 处置（DEV，2026-12-16）

**红证**（baseline `d5a88d2ca`，v1.7.17 源码 + seed）：

```console
$ bash test/ast/lang72_try_owning.sh /tmp/ct-seed-s202
g ok=0 refs=2 live=1
g after release live=1
FAIL lang72: error payload retained 2 times (want 1)
FAIL lang72: leaked 1 String(s) after release (want 0)
rc=1
```

夹具 `test/ast/lang72_try_owning.sh`（红提交 `e268547ee`）。

**根因**：`emit/EmitWriters.h.ct` 的 `?` 错误边把 `qt.err` **浅拷贝**到
`_ct_eN`、把 `qt` 清零、再调 `Result::err(_ct_eN)`。`_ct_eN` 持有的那次引用
从未释放，而 `err()` 工厂又 retain 一次 → 多一份。

**修复**（`EmitWriters.h.ct` 的两处 `ety[0]` 分支，第二处 `ind + 1` 缩进的是
实际生效的那处）：先物化返回值 `_ct_retN = ct_R_err(_ct_eN)`（它自己持有一份
引用），再 `X_release(&_ct_eN)` 释放我们那一份，最后 `return _ct_retN`。
`vd`（`use Drop` 宿主）分支保持原有 host Drop 时序，只是改为在返回值物化之后。

**证据**：

```console
$ bash test/ast/lang72_try_owning.sh <新编译的 ct>
g ok=0 refs=1 live=1
g after release live=0
ok   error payload held once (refs=1)
ok   nothing leaks after release (live=0)
```

`emit` rc=0，`cc -Wall -Wextra` 零 warning；seed 重签 126 .c / 128 .h 两轮逐字节。

**未覆盖**：A2「值上下文 `T v = inner()?;` 补 host Drop」与字段宿主
`h.slot?` 的 host Drop 分支——本批只修了 A1（引用计数）与 A3 的发射时序。
A2/A3 的 golden 变化需随批核对；字段宿主形态登记为后续项。

## REV 复核（2026-12-16）

独立复现，不沿用处置段结论。被测编译器由 tip 源码现编（种子 `/tmp/ct-seed-s202`，
`cc -Wall -Wextra` 零告警）：

```console
$ bash test/ast/lang72_try_owning.sh /tmp/rev-ct
g ok=0 refs=1 live=1
g after release live=0
ok   error payload held once (refs=1)
ok   nothing leaks after release (live=0)
rc=0
```

`git show --stat`：红 `e268547ee` 只加夹具 42 行；实现 `b43fe5704`（父 `e268547ee`）
触 `selfhost/ct-ast/emit/EmitWriters.h.ct`（49 行）与 `EmitterTry.h.ct`（10 行），
两处 `try_release_payload(ety, "_ct_e"/eq, ...)` 与 DEV「两处 `ety[0]` 分支」一致。

判定：`verified`（**部分**）——A1（refs=1）与 A3 的发射时序已验；**A2「值上下文
补 host Drop」与字段宿主 `h.slot?` 未覆盖**，与处置段「未做」自述一致，仍留在正文。


## M2 收口复核补记（2026-12-20）

A2 的值上下文 host/字段宿主探针、A4 三层传播链、A5 ASan/UBSan 夹具已补入 `test/ast/lang72_try_owning.sh`；M2 第四轮 REV 复核 PASS（[M2 复核](../reviews/2026-12-20-m2-rev4.md)）。本卡仍保持 `verified`；正文早先“部分”表述保留为历史。
