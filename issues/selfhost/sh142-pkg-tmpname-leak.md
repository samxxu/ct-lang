---
id: SH-142
title: "Pkg index_refresh 的 tmpname 在错误/成功路径泄漏"
status: rejected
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

## 复核（DEV，2026-12-08）：不成立，建议 `rejected`

**结论：`tmpname` 不是泄漏。** 该条按“没有显式 `free(tmpname)`”判定，但
`pkg_pathf` 自 REF-3 之前的文本池改造起就不返回裸 `malloc`：

- `selfhost/ct-ast/pkg/PkgText.h.ct:176`：`pkg_pathf` 用
  `pkgo_owned_alloc(self, n + 1)` 分配，块登记在 `g_pkg.owned`；
- `selfhost/ct-ast/pkg/Pkg.h.ct:1291-1298`：`ct_index_refresh` 在
  `pkg_index_refresh` 返回后无条件 `pkgo_owned_free(&g_pkg)`，成功、
  `fopen` 失败、写失败、`fflush/fclose` 失败与 `rename` 失败都经同一出口；
- `v1.3.7` tag 的同一两处已是该形状（`git show v1.3.7:...` 可复核），
  不是本次分支新引入。

运行证据（`test/pkg/sh142_tmpname_owned.sh`，最小包树 + `index refresh`）：

```console
$ sh test/pkg/sh142_tmpname_owned.sh .temp/build/ct-ast-sh141
ok   sh142: tmpname is freed through the command-scope owned pool (success + fopen failure, leaks)
rc=0
```

`leaks --atExit` 在成功路径与 `fopen` 失败路径均为
`0 leaks for 0 total leaked bytes`，无 `pkg_pathf` / `pir_write_index` 帧。

**因此本次不改代码**：给 owned 块单独 `free` 会与
`pkgo_owned_free` 形成双重释放；可行的替代只有把 `tmpname` 改成栈上
`char[]`，但路径长度上限是 `TEXT_LIMIT`（65536），放入栈上不合适。

建议 REQ 将本条置 `rejected`（理由：判据不成立；owned pool 已覆盖所有
出口），或按“已被 REF-3 O1 的 `Pkg` 文本池取代”置 `superseded`。DEV 按
5.4 不改 `status` 字段。

范围外观察（另案处理）：`pir_write_index` 的
`if (fflush(f) != 0 || fclose(f) != 0)` 在 `fflush` 失败时短路掉
`fclose`，会泄漏 `FILE`/fd；这与 `tmpname` 无关，本次不改。
