---
id: SH-140
title: "Symbols ct_impl_matches / ct_method_bind 在提前返回时泄漏 vals/set"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: REVIEW-bootstrap-c-2026-12-05
window: "v1.3.8 资源路径修复合集"
---

# SH-140 · Symbols 临时 `vals`/`set` 泄漏

## 来源

[2026-12-05 bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md)
P1-3；[2026-12-08 复核](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md)。

## 现状

`selfhost/ct-ast/symbols/Symbols.h.ct:4505-4575`：

- `ct_impl_matches` 在 `nt > 0` 时分配 `vals = ct_rows_reserve(...)` 与
  `set = calloc(...)`；
- `!vals || vcap < nt || !set` 直接 `return 0`；
- 后续 `impl_match` 失败、`!set[k]` 等提前 `return 0` 也没有释放；
- `ct_method_bind` 同样在提前 `return -1` 前未释放。

## 影响

不只在 OOM：普通 impl 匹配失败也会泄漏，取决于匹配频率；这是本轮
5 个 P1 中优先级最高的一条。

## 修复要求

- 所有提前返回统一释放 `vals`/`set`；
- 或改由调用方提供临时数组，避免每次匹配分配；
- 不改变匹配结果/诊断。

## 验收

- 构造多次 impl 匹配失败的路径，泄漏不随次数增长（ASan/LSan 或等价检查）；
- 既有 l29b2/l29b3 等 impl 回归绿；
- 不直接改 `bootstrap/**`。
