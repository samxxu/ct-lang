---
id: SH-146
title: "ADT retain/release 缺少 Ct 源码表面入口（P-4 R4）"
status: open
area: selfhost
severity: P2
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.x 设计项；不阻塞 P-4"
---

# SH-146 · R4：ADT retain/release 表面入口

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §4.1。

## 现状

生成 C 有 `ct_J_retain` / `ct_J_release`，但 Ct 源码不能调用 `.retain()` / `.release()`；
跨文档共享只能用 `return *p` 触发隐式 retain。

## 建议

- 先明确 `return *p` 的隐式 retain 是文档化契约；
- 是否暴露 `.retain()`/`.release()` 作为 ADT 表面方法，另立 ADR；
- 不把该入口塞进 P-4 阻塞项。

## 验收

- 文档明确共享/借用/生命周期；
- 若暴露方法，正负例覆盖双释放/下溢；
- 不改变现有 C ABI。
