---
id: SH-144
title: "*p / field 覆写不释放旧 owning 值（P-4 R2）"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.1"
---

# SH-144 · R2：指针/字段覆写漏 release 旧值

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §3.4。

## 现状

`*p = J.JStr(...)`、`h->v = J.JStr(...)` 只赋值，不释放旧 owning 值；
各 1 leak / 32 B。整值局部赋值 `r = ...` 已有 `_ct_sold` + release，行为正确。

## 修复要求

- 与整值局部赋值一致：保留旧值、retain/写入新值、release 旧值；
- 未初始化/零值目标不得 release 垃圾；
- 处理自赋值/别名（`*p = *p`、`h->v = h->v`）不得先释放再读；
- 失败/部分写入路径不得泄漏。

## 验收

- `set_pointer`、`set_field` 单跑 `leaks` 均为 0；
- `r = make("new")` 现有 0 泄漏不回退；
- 负例：未初始化目标、自赋值、嵌套 ADT 字段。

## 红证（DEV，2026-12-09）

`baseline: 1ba688cc6`（SH-143 修复后、SH-144 修复前）。探针
`test/ast/sh144_ptr_field_release.sh` + 夹具
`test/ast/327_pointer_field_overwrite`；基线由 seed 重建 `ct-ast`：

```console
$ sh test/ast/sh144_ptr_field_release.sh <baseline>/ct
FAIL sh144: pointer target: no _ct_soldN hold of the old value
FAIL sh144: arrow field target: no _ct_soldN hold of the old value
FAIL sh144: String pointer target: no _ct_soldN hold of the old value
FAIL sh144: self-assign (ct_self_assign): the write can read a released value
FAIL sh144: self-assign (ct_self_assign_field): the write can read a released value
FAIL sh144: program output differs
  (-pointer len=7 live=1 / +pointer len=7 live=2, … 11 行 live 计数)
FAIL sh144: leaks --atExit found a leak
  Process: 9 leaks for 368 total leaked bytes.
  ROOT LEAK: <malloc in ct_Vec_J_push>
  ROOT LEAK: <malloc in ct_str_alloc>
ok   sh144: regression: whole-value local rebind still uses _ct_sold (8 holds)
rc=1
```

基线生成体：`{ (*p) = ((struct J){ … }); }` / `{ h->v = … ; }`，只写不
释放旧值；`*p = *p` 生成 `(*p) = ct_J_retain(&(*p))`，多 retain 无
release。
