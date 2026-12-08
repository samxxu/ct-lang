---
id: SH-138
title: "Driver::load_builtin 错误返回漏 insrc"
status: verified
area: selfhost
severity: P1
opened: 2026-12-08
confirmed-by: REVIEW-bootstrap-c-2026-12-05
window: "v1.3.8 资源路径修复合集"
---

# SH-138 · Driver `load_builtin` 错误路径泄漏 `insrc`

## 来源

[2026-12-05 bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md)
P1-1；[2026-12-08 复核](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md)。

## 现状

`selfhost/ct-ast/cli/Driver.h.ct:215-444`：

- `insrc` 在文件读取时分配；
- 正常路径 `:444` 有 `if (insrc) free(insrc);`；
- `module_find_builtin` 返回 `-2` 时 `:260` 直接 `return -2`；
- `read_file` 失败 `:272`、shim 展开失败 `:371`、其他错误 `:427` 直接 `return -1`；
- 这些错误出口都没有释放 `insrc`。

## 影响

单次失败泄漏最多约 4 MiB 源缓冲；CLI 进程通常退出即回收，但同一进程重复
`load_builtin` 会累积。属于资源路径缺陷，不是语言语义问题。

## 修复要求

- 所有错误出口统一释放 `insrc`；
- 不改变正常路径行为；
- 不改 `bootstrap/**`，修 `.ct` 后按发布流程重生成 seed。

## 验收

- 静态检查/单测覆盖 `-2`、`read_file` 失败、shim 失败三个出口；
- 无新增 warning；
- 正常构建与既有 `check-ast` 回归绿；
- 不 bump 独立版本，随 `v1.3.8` 收口。

## 红证（DEV，2026-12-08）

`baseline: 673afbd58`（SH-139 修复后、SH-138 修复前）。

探针 `test/ast/sh138_insrc_error_leak.sh` 用 `CT_CORE_DIR` 指向缺失目录
触发 `module_find_builtin` 的 `-2` 出口，输入约 700 KiB 且含 `Vec`
（保证层查找被走到）。修前 `insrc` 随错误返回泄漏：

```console
$ sh test/ast/sh138_insrc_error_leak.sh .temp/build/ct-ast-sh139
FAIL sh138: insrc (the ~700 KiB input buffer) leaks on the -2 exit
STACK OF 1 INSTANCE OF 'ROOT LEAK: <malloc in ct_cli_Driver_cli_DriverOps_load_builtin>':
1   ct-ast ... ct_cli_Driver_cli_DriverOps_load_builtin + 224
    1 (688K) ROOT LEAK: <malloc in ... load_builtin ...> [704512]
rc=1
```

## 处置（DEV，2026-12-08）

`fixed` 主张：`load_builtin` 的四个错误出口都在返回前释放 `insrc`：
`module_find_builtin` 的 `-2`、`read_file` 失败、shim 展开 `exp` 分配
失败、层解析失败；正常出口原有的释放保持不变。正常路径行为（拼接顺序、
诊断文本、返回值）不变。

改动：`selfhost/ct-ast/cli/Driver.h.ct`；重生成
`bootstrap/ct-ast/Driver.c` 与 `bootstrap/MANIFEST.sha256`。

绿证：

```console
$ sh test/ast/sh138_insrc_error_leak.sh .temp/build/ct-ast-sh138
ok   sh138: no load_builtin allocation leaks on the -2 exit (leaks)
rc=0
$ bash selfhost/check-seed.sh
check-seed: OK (122 .c + 124 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

`read_file` / shim / parse 三个出口为同一模式（`if (insrc) free(insrc);`），
由源码逐出口核对；运行探针覆盖普通路径上最易触发的 `-2` 出口。
