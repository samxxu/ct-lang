---
id: SH-145
title: "use Drop 宿主的 ADT 字段不级联（P-4 R3）"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.1"
---

# SH-145 · R3：`use Drop` 宿主的 ADT 字段漏 release

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §3.5。

## 现状

`struct Tree { J root; } use Drop` 生成的 `ct_Tree_Drop_drop` 为空体，
`root` 未 release；1 leak / 32 B。

## 修复要求

- `use Drop` 宿主的 owning ADT 字段生成 `ct_J_release(&_self->root)`；
- 带零值守卫；
- 覆盖嵌套 ADT、`Option`/`Result`、容器内 ADT 字段；
- 不改变已有 String/Box/Vec/Map 字段级联。

## 验收

- `delete t` 后 `leaks` 为 0；
- `p_lang27_cascade` 字段形状断言全绿；
- 负例：无 `use Drop` 不生成胶水；显式 `impl Drop` 不重复生成。
