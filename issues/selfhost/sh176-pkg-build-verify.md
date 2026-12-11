# SH-176 · 默认 `ct build` 不校验摘要 / `dir` 行绕过 `--locked`

| 项 | 值 |
| --- | --- |
| 模块 | pkg / build / lock |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-2 |

## 现象

- 默认 `ct build` 不校验 store 摘要；
- `--locked` 只校验 `git` 行；
- `dir` 行直接使用本地目录，不校验；
- `ct verify` 校验 store 副本，不是实际 `-I` 目录。

结果：篡改 store/`dir` 包可静默编译。

## 修复

- 默认 build 校验 `ct.lock` 摘要；
- `--locked` 拒绝 `dir` 行，或校验实际目录；
- `ct verify` 与实际 build 使用同一路径；
- 负例：篡改 store/dir。

## 验收

- 篡改 store → 默认 build 红；
- 篡改 dir → `--locked` 红；
- 正常本地 dev override 仍可用（显式 opt-in）；
- 不改变合法构建。
