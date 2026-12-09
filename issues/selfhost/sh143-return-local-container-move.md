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

## 红证（DEV，2026-12-09）

`baseline: 7393010c4`（v1.4.1 开工基线）。探针
`test/ast/sh143_return_move.sh` + 夹具 `test/ast/326_return_local_container`；
基线用 `git archive` 重放后由 seed 重建 `ct-ast`：

```console
$ sh test/ast/sh143_return_move.sh <baseline>/ct
FAIL sh143: the returned local container is retained (D-056 says move)
FAIL sh143: program output differs
  --- prog.expected.out
  +++ prog.out
  @@ -1,4 +1,4 @@
   direct len=2
  -after direct live=0
  +after direct live=2
   staged len=1
  -after staged live=0
  +after staged live=2
FAIL sh143: leaks --atExit found a leak
  Process: 4 leaks for 208 total leaked bytes.
  ROOT LEAK: <malloc in ct_Vec_J_push>
ok   sh143: regression: LANG-27 container cascade suite stays green
rc=1
```

生成体为 `struct J _ct_retvalN = ((struct J){ .tag = 1, .u = { .JArr = {
.v = (ct_Vec_J_retain(&v)) } } });`，`v` 的 scope release 被 return
边的“返回值接管”抑制 —— retain 无 release。
