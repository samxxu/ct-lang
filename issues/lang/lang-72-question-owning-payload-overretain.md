---
id: LANG-72
title: "`?` 错误传播对 owning payload 的 over-retain（`_ct_eN` 引用不释放）与值上下文缺 host Drop"
status: open
area: lang
severity: P1
opened: 2026-12-12
source: TEST-35 §关联发现（USER 2026-12-12 批准立项）
window: "MEM-OWN M2 第一项（provisional 2027-01-01～05）；M1 提前收口已满足，REV 12-18～24 交接确认后即开工"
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

MEM-OWN M2 第一项（provisional 2027-01-01～05；2026-12-13 压缩排期前移）。
归 [master-schedule](../../docs/planning/master-schedule.md) §5.2。

## 交叉引用

- [TEST-35](../testing/test35-result-release-asymmetry.md)（来源 + repro）
- [SH-156](../selfhost/sh156-struct-drop.md)（Drop 语义，M1 同片）
- [memory-model-roadmap](../../docs/planning/memory-model-roadmap.md) M2
