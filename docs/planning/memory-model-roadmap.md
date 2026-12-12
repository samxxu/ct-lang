# MEM-OWN · 所有权/内存模型路线

| 项 | 值 |
| --- | --- |
| 状态 | 已定方向（2026-12-11）；M0/M1 已排期，M2–M6 provisional |
| 性质 | 维护工作流；不占 phase、不 bump |
| 目标 | 从“有 own/Drop”到“自洽、可诊断、可审计的所有权模型” |
| 原则 | 不做完整 borrow checker；不牺牲 C ABI/零 runtime |

## 1 阶段

| 阶段 | 内容 | 交付 | 窗口 |
| --- | --- | --- | --- |
| **M0** | 内存模型规范 | `docs/memory-model.md`：值/own/Rc/Arc/Weak/Str/裸指针/unsafe | **12-15～12-17** |
| **M1** | 当前正确性收口 | SH-156 Drop、SH-153 race、SH-155 OOM、SH-165/166 | **12-18～12-31**（与 CRITICAL-FIX 同步；SH-153 W4） |
| M2 | RC 类型家族 | `Rc<T>` 同布局别名（`Box` 1.x 仍规范名）；`Arc`/`Weak` 语义定稿（2.0 才实现）；OOM 语义 | 2027-01-18～01-29（provisional） |
| M3 | 显式 `unsafe` 边界 | C/FFI 裸指针、C 调用、`#ct-raw` 的调用边界标记；Ct 自有 `T *` 仍 safe | 02-01～02-12（provisional） |
| M4 | 逃逸/生命周期诊断 | LANG-62：Str/slice/interface 逃逸 | 02-15～02-26（provisional） |
| M5 | 线程文档 + TSan | ThreadAffine/ThreadSafe 文档标签；TSan 夹具；不做类型标记 | 03-01～03-12（provisional） |
| M6 | Dogfooding | 关键 selfhost 模块用安全类型 | 03-15～03-26（provisional） |

## 2 依赖

```text
M0 → M1 → M2 → M3 → M4 → M5 → M6
```

- M0 不写源码；
- M1 依赖 SH-156/153/155 修复；
- M2 是命名别名，不改 ABI；`Box`→`Rc` 硬切在 2.0；
- M3 依赖 M2 的 RC 分类；
- M4 依赖 M3 的 unsafe/borrow 边界；
- M5 依赖 M4 的借用模型；
- M6 依赖 REF-3c 的 unit 收口。

## 3 与 O7/质量门禁冲突

- M1–M6 触碰 `selfhost/**`/`lib/core`，与 REF-3c O7.x 单写者冲突；
- M2–M6 的 provisional 窗口与 O7.3–O7.8 重叠：**不得并行**；
- 若 O7 保持现排期，M2–M6 顺延到 O7.11 后（2027-04-20 起）；
- 若优先内存安全，则显式后移 O7.3+，不静默改期。

## 4 验收总则

- 不承诺 Rust 级安全；
- 每个阶段有正/负例；
- 不改变合法程序行为；
- 不新增 runtime；
- 文档明确“借用无全量检查”。

## 5 不做什么

- 不做 borrow checker；
- 不做全量生命周期参数；
- 不强制所有 C 指针 `unsafe` 到不可用；
- 不为安全牺牲 C ABI/零 runtime；
- 不静默与 O7 并行。
