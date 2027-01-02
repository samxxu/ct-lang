---
id: LANG-78
title: "M5 线程文档 + TSan 夹具"
status: open
area: lang
severity: P2
opened: 2026-12-24
confirmed-by: USER（2026-12-24 排期批“其他的是不是可以先安排”）
window: 05-14～05-25
---

# LANG-78 · M5 线程文档 + TSan 夹具

## 背景

memory-model-roadmap M5 阶段：线程文档 + TSan，最轻的一步。原 provisional
08-03～08-14，无独立卡；2026-12-24 USER 批 P4 链前移，立本卡承接。
输入材料：[thread-language-support.md](../docs/planning/thread-language-support.md)。

## 范围

- `ThreadAffine` / `ThreadSafe` 文档标签（仅文档口径，不做类型系统标记）；
- TSan 夹具：覆盖 race 负例与安全正例（与既有 `test/testing/test34-tsan-thread-negative`
  或同类夹具接线，查重后复用）；
- **不做**：`Send`/`Sync` 类型检查、线程安全借用检查（LANG-70 D7 口径）；
- 不改 C ABI、不改任何运行时布局。

## 窗口

**05-14～05-25**（D-77 顺延，原 D-72 窗 05-11～05-22；原 provisional 08-03～08-14；
依赖 M4/LANG-62 收口）。

## 验收

- A1：ThreadAffine/ThreadSafe 文档标签段落入 spec/最佳实践，含判定指引
- A2：TSan 夹具正例 + 负例可跑（红→绿）
- A3：不做类型标记的口径在 spec 写明（对齐 LANG-70 D7）
- A4：check-all 绿 + seed 两轮逐字节

## 关联

[memory-model-roadmap](https://github.com/samxxu/ct-governance/blob/main/docs/planning/memory-model-roadmap.md) M5 ·
[thread-language-support.md](../docs/planning/thread-language-support.md) ·
[LANG-70](lang-70-memory-model-spec.md)（D7）·
[LANG-62](lang-62-lifetime-diagnostics.md)（M4，前置）
