---
id: SH-138
title: "Driver::load_builtin 错误返回漏 insrc"
status: open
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
