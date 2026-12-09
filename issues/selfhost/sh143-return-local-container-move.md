---
id: SH-143
title: "return 局部容器构造 ADT 时漏 release（P-4 R1）"
status: verified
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

## 处置（DEV，2026-12-09）

`fixed` 主张：D-056 的 move 语义落地在 ADT 构造器唯一发射点
（`em_expr_adtctor`）。判据不是“这是 return”，而是所有权行的既有决定：
一个 automatic-drop 局部（`Vec` / `Map` / `Box` / `Option` / `Result`）
的 `own` 位已被 return 边清掉（返回值接管）时，构造器不得再
`retain` —— 值直接搬进 payload。这样既没有多余 retain，也不会对同一
容器重复 release；`own` 位仍在（普通局部构造）时照旧 retain，语义不变。

改动：`selfhost/ct-ast/emit/EmitWriters.h.ct`；重生成
`bootstrap/ct-ast/EmitWriters.c` 与 `bootstrap/MANIFEST.sha256`。

绿证：

```console
$ sh test/ast/sh143_return_move.sh .temp/build/ct-ast-v141
ok   sh143: shape: returned local container is neither retained nor released
ok   sh143: behaviour: arr_direct / arr_staged both end at 0 live buffers
ok   sh143: leak check: leaks --atExit reports 0 leaked bytes
ok   sh143: regression: LANG-27 container cascade suite stays green
OK sh143 (move shape, zero-live behaviour, leak check, cascade)
rc=0
$ bash selfhost/check-goldens-ast.sh .temp/build/ct-ast-v141-wrap
check-goldens-ast: 33/33
archive-manifest: OK (46 files)
check-emit-goldens: 4/4
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

生成体变为 `.v = (v)`，`arr_direct` 内无 `Vec_J_retain` / `Vec_J_release`。
`test/ast/300_adt_payload_glue`（工厂 / match 绑定 / Vec 级联 / Box 载荷）
输出不变；`arr_staged` 既有形态保持 0 泄漏。
