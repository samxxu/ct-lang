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
