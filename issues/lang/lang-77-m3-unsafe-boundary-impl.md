---
id: LANG-77
title: "M3 显式 `unsafe` 边界实施（LANG-71 设计落地）"
status: open
area: lang
severity: P1
opened: 2026-12-24
confirmed-by: USER（2026-12-24 排期批“其他的是不是可以先安排”）
window: 02-20～03-16
---

# LANG-77 · M3 显式 `unsafe` 边界实施

## 背景

LANG-71 已把 unsafe 边界**设计定稿并 verified**（方案
[docs/design/lang71-unsafe-boundary-plan.md](../docs/design/lang71-unsafe-boundary-plan.md)，
USER 8 项 D1–D8 确认，REV 终审 `0c2efc14d`），但 1.x 尚未实现：目前没有 `unsafe`
关键字，只有 strict C 边界。memory-model-roadmap 的 M3 阶段此前 provisional
05-11～05-29；2026-12-24 USER 批「其他的是不是可以先安排」，P4 链前移，本卡独立承接实施。

## 范围（按 LANG-71 验收口径，LANG-70 D1–D8）

把以下操作收进显式 `unsafe`（调用边界）：

- C/FFI 来源的裸指针解引用（含 `void *`；Ct 自有 `T *` 解引用仍 safe）；
- C 函数调用（shim / `.m.ct` / `extern`）；
- `#ct-raw`；
- 手工内存操作（`malloc`/`free` 等）；
- FFI 回调 context。

## 迁移与兼容

- 1 MINOR warning（strict 模式下已有 C 边界硬错口径不变），下个 MAJOR 硬错；
- `unsafe` 块/函数可搜索/审计（`grep -n unsafe`）；
- 不改 C ABI、不改 `T *` 语义、不要求全量生命周期。

## 窗口

**02-20～03-16**（D-77 顺延，原 D-72 窗 02-17～03-13；原 provisional 05-11～05-29；
依赖 M2 RC 分类已完成；M3 新语法面在 fmt 最终复核锁形之前）。LANG-71 卡面窗口字段同步统一为本窗。

## 验收

- A1：safe 代码调用 shim/`.m.ct`/`extern` C 函数 → 负例硬错（红→绿）
- A2：safe 代码手工 `malloc`/`free`、解引用 `void *` → 负例硬错
- A3：Ct 自有 `T *` 解引用仍 safe（正例不误报）
- A4：`unsafe` 块/函数可 `grep -n unsafe` 审计
- A5：与 `.m.ct`/`.shim` 边界一致；迁移窗负例/正例
- A6：spec / memory-model §8 对齐 + golden + seed 两轮逐字节；E-PARSE-024 等码位按
  LANG-71 非阻断项在开卡时取下一个空闲码

## 关联

[LANG-71](lang-71-unsafe-boundary.md)（设计 verified，本卡实施）·
[LANG-70](lang-70-memory-model-spec.md)（memory-model §8）·
[memory-model-roadmap](../../docs/planning/memory-model-roadmap.md) M3 ·
[LANG-62](lang-62-lifetime-diagnostics.md)（M4，依赖 M3）
