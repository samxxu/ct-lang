---
id: SH-124
title: "ct 接受 cast 到 struct/未知类型并 emit 非法 C，ct check 仍 rc=0"
status: open
area: selfhost
severity: P2
opened: 2026-11-28
confirmed-by: battle/string-cast-1
---

# SH-124 · struct/未知类型 cast 被静默接受

## 来源

[battle/string-cast-1](../../battle/string-cast-1/verdict.md)；v1.2.0 实测。

## 现象

```ct
String t = (String)v;     /* v: Str */
Str u = (Str)s;           /* s: String */
```

- parser 接受任意 type text 的 cast；
- `ct compile` rc=0，发射 `(struct String)(v)`；
- cc 报 `used type 'struct String' where arithmetic or pointer type is required`；
- `(NoSuchType)n` 也被接受；
- `ct check` / `ct check --types` 均 rc=0。

## 期望

- 非标量 cast 在 ct 层硬错；
- 未知类型 cast 硬错；
- String/Str 的 cast 不在本缺陷中“实现语义”；见 battle 判决（不做 cast 糖）；
- 负例覆盖：struct cast、未知类型、`(String)String` 同 struct（若语法保留也必须明确语义）。

## 验收

- `ct compile` 对上述 cast rc!=0，不落 `.c`；
- 诊断指向 cast 的 `(` 或类型；
- `ct check`/`--types` 一致；
- 不改变现有标量 cast 行为；golden 不变。

## 范围

P2；类型/诊断修复，不涉及 String/Str 转换语义。
