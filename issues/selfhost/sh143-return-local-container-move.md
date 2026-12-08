---
id: SH-143
title: "return 局部容器构造 ADT 时漏 release（P-4 R1）"
status: open
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: P4-AB-2026-12-08
window: "v1.4.1；D-056 move"
---

# SH-143 · R1：`return JArr(v)` 漏 release

## 来源

[P-4 A/B 复跑](../../../trae-ws/ct-json/docs/review/2026-12-08-p4-storage-ab-rerun.md) §3.3；
[D-056](../decisions/D-056.md)。

## 现状

`return J.JArr(v)` 对局部 `Vec<J> v` 生成 `ct_Vec_J_retain(&v)`，但没有对应
release，导致 3 leaks / 176 B；`arr_staged` 中转局部后 0 泄漏。

## 决策

按 [D-056](../decisions/D-056.md)：局部容器在 `return` 构造中按 **move**，
不再 retain，返回值直接接管。

## 验收

- `arr_direct` 单跑 `leaks --atExit` 为 0；
- `p_lang27_cascade` 17/17；
- `arr_staged` 0 泄漏不回退；
- 生成 C 无“局部 retain 后无 release”。
