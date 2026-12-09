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

## 红证（DEV，2026-12-09）

`baseline: 55fa860a2`（SH-147 修复后、SH-145 修复前）。探针
`test/ast/sh145_adt_field_drop.sh` + 夹具
`test/ast/328_use_drop_adt_field`；基线由 seed 重建 `ct-ast`：

```console
$ sh test/ast/sh145_adt_field_drop.sh <baseline>/ct
FAIL sh145: direct ADT field releases through the ADT glue
  no 'ct_J_release(&_self->root);' in the glue
FAIL sh145: Option<J> instance glue releases its ADT payload
  no 'ct_J_release(&_self->value);' in the glue
FAIL sh145: program output differs
  -after tree live=0        +after tree live=1
  -after zero tree live=0   +after zero tree live=1
  -after grove live=0       +after grove live=2
  -after option live=0      +after option live=3
FAIL sh145: leaks --atExit found a leak
  Process: 2 leaks for 64 total leaked bytes.
  ROOT LEAK: <malloc in ct_str_alloc>
ok   sh145: nested use-Drop host recurses
ok   sh145: container of ADT keeps the LANG-27 element release
ok   sh145: negative: explicit impl Drop owns its body
ok   sh145: negative: no use Drop -> no glue
rc=1
```

`ct_Tree_Drop_drop` / `ct_Option_J_Drop_drop` 的体只有
`(void)_self;`：ADT 既不是内置容器、也不是 `uses_drop` struct，
字段分类把两者都跳过。
