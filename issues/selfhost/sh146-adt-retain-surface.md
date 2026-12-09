---
id: SH-146
title: "ADT retain/release 缺少 Ct 源码表面入口（P-4 R4）"
status: verified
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

## 处置（DEV，2026-12-09，文档/设计，不改代码）

R4 是设计项，v1.4.1 不写代码。结论：

1. **`return *p` 的隐式 retain 已是文档化契约**，不是“技巧”：
   [language-spec §4.72](../language-spec.md) 写明非局部 owning `return`
   （含解引用 / 字段）`retain` 一份交给调用方，局部 `return` 是 move；
   [idioms](idioms.md) 的所有权表新增“成员共享”一行，把
   `return *p` / `return h->v` = retain、`return 局部` = move、
   `return` 构造 ADT 的局部容器 = move（D-056）三者并列。
2. **不新增 `.retain()` / `.release()` 作为 ADT 表面方法**：
   那会扩大语言表面与生成 C 的 ABI，需要单独的 ADR（与 D-056 的
   move 语义、SH-143/144 的自动路径配套），且不是 P-4 的阻塞项。
   跨文档共享可继续用 `return *p`；若将来确实要显式方法，按
   “正负例覆盖双释放/下溢 + 不改现有 C ABI”的验收另立 ADR。
3. 本轮**未改 C ABI**，未新增代码路径。

未决（不在 v1.4.1）：显式 `.retain()` / `.release()` 是否值得暴露；
留给 v1.4.x 设计项 / ADR。

## 处置（2026-12-09，v1.4.1）

- 文档/只读验证已随 v1.4.1 交付：`2cf21afa2`（v1.4.1 后续项文档化）、`cf03cdcad`（guide 文档化）。
- 未改代码；契约/告警口径见 memory-guide / package-guide。
