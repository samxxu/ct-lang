---
id: SH-213
title: "第二个 impl 块的方法不可用于自举：方法调用在体内解析失败（cecde107e 起）"
status: verified
area: selfhost
severity: P1（自举源码无法用种子编译：check-seed / check-ast / gen-seed 全红）
opened: 2026-12-15
confirmed-by: DEV（本会话）
---

# SH-213 · 同一类型的第二个 `impl` 块的方法不登记

## 现象

从仓库归档（`v1.7.16` tag、HEAD `78142bfbe`）用种子编译器自举，编译失败：

```console
$ git archive v1.7.16 | tar -x -C /tmp/v716 && cd /tmp/v716
$ CT_CORE_DIR=<repo>/lib/core TMPDIR=<out> /tmp/ct-seed-s202 \
      build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o <out>
selfhost/ct-ast/grammar/ExprTypes.h.ct:348:1: error:
  no method 'ck_type_text' for type 'struct grammar_ExprTypesHost'
rc=1
```

`HEAD` 与 `v1.7.15`/`v1.7.16` 同样复现；`cecde107e~1` 的同一文件可正常自举（rc=0）。

## 根因

`grammar/ExprTypes.h.ct` 有两个 `impl ExprTypesHost {` 块：

- 第一个块（约 280 行）只含 `pub static struct ExprTypesHost *get()`；
- 第二个块（约 300 行）含 `ck_type_text_impl`（`cecde107e` 方法化的那个）及其后全部方法。

自举编译器在 `self->ck_type_text_impl(...)`（第二个块的方法读第一个块… 实为同块内的递归调用点，位于约 341 行）上报 `no method`，说明**第二个 impl 块的方法没有进入该类型的方法表**（或至少递归内联判定拿不到它）。

旁证：`cecde107e~1` 里 `ck_type_text_impl` 是**文件级 static 函数**（不在任何 impl 块中），自举正常；把它搬进 impl 块就成了唯一差异。

## 影响

- `selfhost/gen-seed.sh`、`selfhost/check-seed.sh`、`selfhost/check-ast.sh` 全部无法通过；
- S7-02 任何拆分批次都无法验证（需先修本缺陷）；
- 已发布 `v1.7.15` / `v1.7.16` 的源码均不可自举（发布产物本身可用）。

## 处置方向（DEV 提案，待 REV/ARCH 复核）

1. **源码侧止血**：把两个 `impl ExprTypesHost` 块合并为一个（`get()` 与 `ck_type_text_impl` 同块），并删除 `get()` 里重复的 `return &g_expr_types;`；
2. **编译器侧**：确认同一类型的多个 `impl` 块是否应当合并登记（若这是设计缺陷，另立条目）；
3. 修好后按 §6.7 V-3 `PATCH +1` → `v1.7.17`，`gen-seed` + `check-seed` 两轮逐字节 + 全量 `check-ast` 重跑。

## 复现命令（最小）

```console
$ git archive v1.7.16 | tar -x -C /tmp/v716 && cd /tmp/v716
$ CT_CORE_DIR=<repo>/lib/core TMPDIR=/tmp/o /tmp/ct-seed-s202 \
      build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/o
```

## 处置（DEV，2026-12-15，v1.7.17）

**根因更正**：立案时的「两个 impl 块」只是表象。逐项排除：

| 试验 | 结果 |
| --- | --- |
| 只合并两个 impl 块 | 仍红 |
| 合并 + 删重复 `return` | 仍红 |
| 把 `ck_type_text` 改回文件级 static（递归体） | **rc=0** |

真正根因：`cecde107e` 把 `ck_type_text_impl` 从文件级 static 改成 instance
方法，主体内用 `self->` 递归调用；**自举编译器无法解析实例方法对自身的
`self->` 调用**，即使该方法独处一个 impl 块。

**修复**：`ck_type_text` 回到文件级 static core（`ct-free: callback` 标签），
`impl ExprTypesHost` 里的同名方法委托给它；同时合并 impl 块并删掉重复
`return &g_expr_types;`。

**证据**：

```console
$ bash test/gates/sh213_bootstrap.sh; echo rc=$?
ok   one impl ExprTypesHost block
ok   get() returns once
rc=0

$ TMPDIR=<out> /tmp/ct-seed-s202 build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct -o <out>
rc=0

$ bash selfhost/gen-seed.sh            # seed 123/125 -> 125/127（此前已不同步）
$ bash selfhost/check-seed.sh
check-seed: OK (125 .c + 127 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash selfhost/check-ast.sh
== summary: 1898 passed, 0 failed, 6 skipped ==   rc=0
```

**版本**：v1.7.16 → **v1.7.17**（PATCH，§6.7 V-3 一次缺陷一次 fix）。

**未覆盖声明**：编译器侧的「实例方法 `self->` 自递归不登记」仍存在（SH-182
的 P1 只覆盖了 N_METHOD 前登记与 static-call 接收者）；本条只做源码侧止血，
编译器侧另立跟进项。

**遗留待办**：`v1.7.15` / `v1.7.16` 的发布源码仍不可自举；如需修复历史 tag，
需由 USER 裁定是否回填（tag 不可回改，只能注释说明）。

## REV 复核（2026-12-16）

```console
$ bash test/gates/sh213_bootstrap.sh
ok   one impl ExprTypesHost block
ok   get() returns once
rc=0
$ mkdir -p /tmp/rev-o2 && TMPDIR=/tmp/rev-o2 /tmp/ct-seed-s202 build --emit-c \
      -I selfhost/ct-ast selfhost/ct-ast/main.ct -o /tmp/rev-o2
rc=0
```

源码侧实测：`ExprTypes.h.ct` 只剩一个 `impl ExprTypesHost`（:280）；`ck_type_text`
递归体回到文件级 static（:1027），host 方法委托（:298-300）；重复
`return &g_expr_types;` 已删。`git merge-base --is-ancestor 090ae0663 cd1791753` → 真。

判定：`verified`。**登记缺口**：实现提交 `cd1791753` 是 327 文件的 release 提交
（版本重钉 + seed 重签 + 源码修复同提交），源码修复在列但形式上一提交多事，见
[REV 记录](../../docs/reviews/2026-12-16-rev-issue-queue.md) §4.4。
