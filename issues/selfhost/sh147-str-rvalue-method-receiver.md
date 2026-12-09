---
id: SH-147
title: "Str 返回调用直接 .to_string() 生成非法 C（P-4 R5）"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.1 独立 codegen 修复"
---

# SH-147 · R5：`val_of(j).to_string()` 生成取址临时值

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §4.3。

## 现状

```ct
m.put(key_of(j), J.JStr(val_of(j).to_string()));
```

生成 `ct_Str_to_string(&ct_val_of(j))`，C 编译报
`cannot take the address of an rvalue of type 'struct Str'`。先落局部 `Str v = val_of(j);`
再 `.to_string()` 可绕过。

## 修复要求

- 返回 `Str`/`String` 的调用结果作为方法接收者时，先生成临时对象，再取地址；
- 不改变已有局部变量路径；
- 覆盖 `Str`/`String`/`U16Str`/`U16String` 返回。

## 验收

- 最小 repro 编译通过；
- 先落局部的写法不回归；
- 生成 C 无 `&<call>` 取址。

## 红证（DEV，2026-12-09）

`baseline: e337b9253`（SH-144 修复后、SH-147 修复前）。探针
`test/ast/sh147_str_rvalue_receiver.sh` + 夹具
`test/ast/329_str_rvalue_receiver`；基线由 seed 重建 `ct-ast`：

```console
$ sh test/ast/sh147_str_rvalue_receiver.sh <baseline>/ct
FAIL sh147: the emitted C takes the address of a call
  2429:    struct String _ct_argtmp0 = ct_String_to_string(&ct_string_of());
  2432:    struct U16String _ct_argtmp1 = ct_U16String_to_utf16(&ct_u16string_of());
  2439:    struct String _ct_argtmp2 = ct_Str_to_string(&ct_val_of());
FAIL sh147: no named receiver temporary (struct Str _ct_tmp)
FAIL sh147: no named receiver temporary (struct String _ct_tmp)
FAIL sh147: no named receiver temporary (struct U16Str _ct_tmp)
FAIL sh147: no named receiver temporary (struct U16String _ct_tmp)
FAIL sh147: a borrowed-view receiver was not fed from its temporary
FAIL sh147: an owning-return receiver was not hoisted (String / U16String)
FAIL sh147: generated C did not build warning-free
  error: cannot take the address of an rvalue of type 'struct Str'
rc=1
```

根因：owning 实参的 `_ct_argtmpN` 声明用 `emit_expr` 直接打印 actual，
绕过了语句级 `hoist_scan`；`Str`/`String`/`U16Str`/`U16String` 返回的
方法调用接收者因此没有临时名，直接取了调用结果的地址。
