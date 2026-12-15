---
id: SH-213
title: "第二个 impl 块的方法不可用于自举：方法调用在体内解析失败（cecde107e 起）"
status: open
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
