---
id: SH-142
title: "Pkg index_refresh 的 tmpname 在错误/成功路径泄漏"
status: open
area: selfhost
severity: P2
opened: 2026-12-08
confirmed-by: REVIEW-bootstrap-c-2026-12-05
window: "v1.3.8 资源路径修复合集"
---

# SH-142 · `pkg_index_refresh` 泄漏 `tmpname`

## 来源

[2026-12-05 bootstrap C 质量评审](../../docs/reviews/2026-12-05-bootstrap-c-quality-review.md)
P1-5；[2026-12-08 复核](../../docs/reviews/2026-12-08-bootstrap-c-quality-disposition.md)。

## 现状

`selfhost/ct-ast/pkg/Pkg.h.ct:860-900`：

- `tmpname = pkg_pathf(...)` 分配；
- `fopen` 失败、`fwrite` 失败、`fflush/fclose` 失败、`rename` 失败与成功
  路径都没有 `free(tmpname)`；
- 只 `remove(tmpname)`，没有释放路径字符串。

## 影响

每次 `ct index refresh` 泄漏一个短路径；频率低，按 P2 处理，但仍是真实泄漏。

## 修复要求

- 所有出口在 `remove`/`rename` 后释放 `tmpname`；
- 成功路径也要释放；
- 不改变索引文件内容/错误文本。

## 验收

- 成功、`fopen` 失败、写失败、`rename` 失败路径均无泄漏；
- 既有 pkg 索引/`ct index refresh` 回归绿；
- 不直接改 `bootstrap/**`。
