---
id: SH-144
title: "*p / field 覆写不释放旧 owning 值（P-4 R2）"
status: verified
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
  Process: 12 leaks for 544 total leaked bytes.
  ROOT LEAK: <malloc in ct_Vec_J_push>
  ROOT LEAK: <malloc in ct_str_alloc>
ok   sh144: regression: whole-value local rebind still uses _ct_sold (8 holds)
rc=1
```

基线生成体：`{ (*p) = ((struct J){ … }); }` / `{ h->v = … ; }`，只写不
释放旧值；`*p = *p` 生成 `(*p) = ct_J_retain(&(*p))`，多 retain 无
release。

## 处置（DEV，2026-12-09）

`fixed` 主张：`*p = …`（N_DEREF / TK_DEREF）与 `h->v = …`（N_ARROW /
TK_FIELD op=2，宿主是具名局部 / 全局指针）按整值局部赋值的同一形状执行
「保留旧值 `_ct_soldN` → retain（或 move）新值 → 写入 → release 旧值」。
AST（`sb_assign`）与 LIR（`LowerStmt` 的 `LS_ASSIGN`）各自发出同一字节
形状，`--ir=on` 的逐字节判据保持（test/ir 全绿）。

安全性：
- 零值目标：`String.ptr == 0` / ADT tag 0 的 release 是 no-op，fixture 的
  `zero` / `zero field` 两段验证；
- 自赋值 / 别名：`_ct_sold` 先拷贝、右值先 retain、最后才 release，
  `*p = *p` / `h->v = h->v` 不先释放再读；
- 未初始化存储：C 层契约（与局部 rebind 相同）。`own T *p = malloc(…)`
  首次写 owning 字段前必须零值化；规范 §4.72 已写明。仓内随新契约把
  `examples/40_str_ownership` 与 3 个夹具的 `malloc` 改为 `calloc`，
  `p80_retain` 的 `field_ptr` 从“登记泄漏”改为正向用例；
- `own T *p = malloc(…)` 的声明走 vptr 快路径、原先绕过 `sb_decl`，
  planner 看不到该指针局部；`em_node_decl` 在快路径前补登记（只登记
  指针类型，不产生输出），`*p` 才能解析出 pointee 类型。

改动：`selfhost/ct-ast/semantics/OwnershipPlanner.h.ct`、
`selfhost/ct-ast/lir/LowerStmt.h.ct`、`selfhost/ct-ast/emit/EmitWriters.h.ct`、
`docs/language-spec.md`、`examples/40_str_ownership/str_ownership.ct`；
重生成 `bootstrap/ct-ast/{EmitWriters,LowerStmt,OwnershipPlanner}.c` 与
`bootstrap/MANIFEST.sha256`；`test/probes/p85_corpus_sha.tsv` 重钉
examples/40 的发射哈希。

绿证：

```console
$ sh test/ast/sh144_ptr_field_release.sh .temp/build/ct-ast-v141
ok   sh144: pointer target: holds the old value, writes, then releases
ok   sh144: arrow field target: holds the old value, writes, then releases
ok   sh144: String pointer target: holds the old value, writes, then releases
ok   sh144: self-assign (ct_self_assign): retains the right-hand side before releasing
ok   sh144: self-assign (ct_self_assign_field): retains the right-hand side before releasing
ok   sh144: regression: whole-value local rebind still uses _ct_sold (14 holds)
ok   sh144: behaviour: every overwrite frees the old owner (zero / self / nested)
ok   sh144: leak check: leaks --atExit reports 0 leaked bytes
rc=0
$ sh test/ast/p80_retain.sh .temp/build/ct-ast-v141
rc=0（含 field_ptr 新契约用例）
$ bash selfhost/check-goldens-ast.sh .temp/build/ct-ast-v141-wrap
check-goldens-ast: 33/33
$ bash test/ir/run.sh .temp/build/ct-ast-v141-wrap
ir: OK (95 corpus byte-identical, … selfhost=1, 17 checks)
$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

夹具冒烟：`test/ast/*/prog.ct` 单文件 322 个全部 emit/cc/运行/输出一致。
`check-ast.sh` 的 1859 项通过；剩余失败为 examples/40 的语料哈希（本提交
重钉）与 p88 metrics 行数（随源重钉，另提交）。
