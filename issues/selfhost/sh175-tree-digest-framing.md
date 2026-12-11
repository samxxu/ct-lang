# SH-175 · 树摘要无框架导致拆分文件绕过

| 项 | 值 |
| --- | --- |
| 模块 | pkg / store / lock |
| 严重度 | **P0** |
| 状态 | **verified** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-1 |

## 现象

`sha256_file` 流式输入：

```text
<rel>\n<mode>f<raw bytes>
```

无长度、无结束分隔。  
把相邻文件拆分/合并可保持同一 SHA-256：

- 原文件 `a.txt` 内含 `b.h.ct` 的文本；
- 拆分后 `a.txt` + 新 `b.h.ct`；
- `ct verify`/`ct get --index`/`ct build --locked` 均可通过。

## 修复

- 每条记录加长度前缀或 NUL 分隔；
- 版本化 `sha256v2:`；
- 更新 lock/index/store 迁移；
- 重复路径/空路径/超大记录负例。

## 验收

- 拆分/合并文件 → 摘要不同；
- 正常包摘要稳定；
- 旧 `sha256:` 迁移策略明确；
- `ct verify`/`--locked` 负例红。

## 处置（DEV，2026-12-11）

`fixed` 主张，红提交 `0ff3a0663`（baseline `3c2541571`），实现
`d3484ece8` + `dd90e91a8`；seed 重钉与版本 `v1.7.6` 在 release 提交。状态字段留给 REV。

- 根因：`sha256_file` 的流是 `<rel>\n<mode>f<bytes>`，记录之间没有长度或
  结束分隔。原树 `a.txt = "hello\nb.txt\n0fBBBB"` 与拆分树
  `a.txt = "hello\n"` + `b.txt = "BBBB"` 产生完全相同的
  `a.txt\n0fhello\nb.txt\n0fBBBB`，所以 `ct get --index`、`ct verify`、
  `ct build --locked` 都接受拆分树（红证：两树同为
  `sha256:ccee9e7b9d53b76cdbd8c5c3de2db87e4915c1b375f8e358f2320e6d5fcbbc12`，
  `sh175: 1 passed, 10 failed`）。
- 修复：v2 记录为 `<path-len>:<path>` + 目录 `d` 或文件
  `<mode-len>:<mode>f<bytes-len>:<bytes>`，树头写一次 `ct-tree-v2\n`；输出
  `sha256v2:<64 hex>`。路径/模式/内容全部由长度定界，文件内容不能拼出相邻
  记录头，拆分/合并必改变摘要。
- 负例：`sha_paths_check` 拒绝空路径、绝对路径、`.`/`..` 分量、重复路径、
  ≥`TEXT_LIMIT` 的超大记录；文件按 stat 长度精确读取，hashing 期间长度
  变化即失败。`test/pkg/sh175_paths.ct` 用合成列表覆盖空/重复/超大。
- 迁移：`sha256:` 仍可解析但不再与 v2 比较。lock/verify/`--locked` 报
  legacy 并指向 `ct migrate`；索引行报 legacy 并要求重新生成；store 写入与
  “同版本同字节”去重拒绝旧摘要。`ct migrate` 对 v1 lock 先用旧 v1 流校验
  一次再重钉 v2；对已是 v2 但仍带 `sha256:` 的行从 store 重算并重写。store
  不持久化摘要，迁移后按 v2 重算。
- 边界：正常包摘要稳定（源树与 store 复制一致）；用户语法、C ABI、
  `ABI_VERSION`、诊断码与生成物结构不变。

绿证：

```console
$ CT_AST=<ct> sh test/pkg/sh175_framing.sh
  ok    the tree digest is versioned (sha256v2:)
  ok    splitting one crafted file changes the tree digest
  ok    ct get --index rejects the split tree
  ok    ct verify rejects the split store
  ok    ct build --locked rejects the split store
  ok    ct migrate re-pins a legacy v2 lock as sha256v2:
  ok    record-shape negatives (empty/duplicate/oversized) are rejected
sh175: 12 passed, 0 failed

$ bash test/pkg/run.sh
== summary: 169 passed, 0 failed ==

$ bash selfhost/check-seed.sh
check-seed: OK (123 .c + 125 .h, two rebuild rounds byte-identical, hand-edit negative red)

$ bash test/package-conformance/pkg/run.sh --ct <ct>
conformance: 19 passed, 0 failed (data: v2)
```

版本 `CTC_VERSION 1.7.6`，seed 重钉；`check-all` 10 门禁、goldens、pkg、
security、sanitizer 见交付报告。按派工指令未 push、未打 tag。
