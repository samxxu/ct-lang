# SH-177 · `sha_collect` 排除 vendor/.ctcache 且跟随 symlink

| 项 | 值 |
| --- | --- |
| 模块 | pkg / store |
| 严重度 | **P2** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | **12-17～12-19（提前，USER 2026-12-16 批准；原 01-22～01-24 作废）**（tools 线，master-schedule §5.2） |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-3 |

## 现象

`sha_collect`：

- 任意深度跳过 `vendor`、`.ctcache`；
- 用 `stat()` 跟随 symlink；
- dangling symlink/FIFO 被忽略；
- 与 `pkgo_copy_tree` 的 `lstat` 不一致。

在 store 放 `vendor/injected.h.ct` 或 dangling link，`ct verify` 仍绿。

## 修复

- 用 `lstat`；
- store 中 symlink/非普通文件 → verify 红；
- 只允许排除顶层 `.git`；
- `vendor`/`.ctcache` 若确需排除，必须固定规则并文档化。

## 验收

- 注入 `vendor/`、`.ctcache/`、dangling link 负例红；
- 正常 store 绿；
- 空目录/权限保持不变。

## 处置（DEV，2026-12-16）—— battle `sh177-exclusion-ruling` 裁定后重做

**裁定**：(A) 拆分——**保留全部 lstat/symlink 硬化，回滚 name-skip 那半边**；不 bump
格式、不重生成 conformance 数据。理由：`ct-pkg-get-contract.md:41`（I6 invariant）与
`:90` 伪代码、`reference.sh:169`（`-type d -prune`）、`v2/digest/expect.tsv:2`
（`feb53f3f…`）三处一致地把「跳过 `.git`/`vendor`/`.ctcache`」写成**已发布契约**；
`vendor` 不在 `ns-root` 下、S5 明令禁止出现在包树里，所以「注入 vendor 仍绿」是
**契约的既定语义**而非漏洞（`ct verify` 的承诺是「store 与源/index 摘要一致」）。
去掉 `vendor` 属 `sha256v3` + I12 两端协同发布，不是 P2 热修。

**红证** `344b5e823`（baseline `1f0ac83e5`）：两条 FAIL——`stat()` 跟随链接、
按名跳过 `vendor`/`.ctcache`。

**修复（`PkgStore.h.ct` 的 `sha_collect_rec`）**：

| 项 | 处置 |
| --- | --- |
| `stat()` → **`lstat()`** | **保留**（真缺陷：跟随链接描述的树与实际摘要的树不同） |
| `lstat` 失败 → `rc = -1` | **保留**（旧代码静默 `continue`，悬挂链接从摘要里消失） |
| symlink / 特殊文件 → 硬错 | **保留**（`may not carry links or special files`） |
| 跳过 `.git`/`vendor`/`.ctcache` | **恢复**，且**移到 lstat 之后、以 `S_ISDIR` 为条件** |

最后一条的顺序是裁定的关键细节：旧代码「先按名 skip 后 stat」，`vendor/` 下的
link/FIFO 被静默跳过；若照字面恢复即可，会把**已发布 sha256v2 树**变成安装期硬错。

**夹具 `test/pkg/pkg31_sha_collect_store.sh` 重写（9 检）**：钉住 lstat、硬错、
三条排除仍在、排除以 `S_ISDIR` 为条件（同名普通文件照常哈希）、**排除在 lstat 之后**
（已发布摘要不变）、`lstat` 失败中止。原「must not special-case vendor」断言按裁定
删除——它钉的是错契约。

**绿证**：

```console
$ CT_AST=/tmp/ct-lb2 bash test/pkg/pkg31_sha_collect_store.sh; echo rc=$?
ok   sha_collect_rec uses lstat()
ok   an lstat failure is a hard error (not a silent continue)
ok   a symlink / special file in a store tree is a hard error
ok   the '.git' directory exclusion is present
ok   the 'vendor' directory exclusion is present
ok   the '.ctcache' directory exclusion is present
ok   the exclusion is gated on S_ISDIR (a same-named file is hashed)
ok   the exclusion is applied after the lstat (published digests stay valid)
ok   a failed lstat aborts the walk instead of skipping the entry
pkg31: OK
rc=0
$ CT_AST=/tmp/ct-lb2 bash test/pkg/run.sh            → 170 passed, 0 failed
$ CT_AST=/tmp/ct-lb2 bash test/package-conformance/pkg/run.sh → 19 passed, 0 failed
```

**撤回**：DEV 前稿中「`pkgo_copy_tree_rec` 不递归剪枝、需另立 issue」的说法**不成立**
——`PkgStore.h.ct:625-627` 在每个递归层次都应用同样的三条 name-skip，两个 walker
本已统一。

**未并入**：同一源连做两次 `ct get` 第二次报 `already exists with a different digest`
是 SEC-23（`issues/security/sec-23-store-digest-permissions.md`）的既定行为，不进本卡。
