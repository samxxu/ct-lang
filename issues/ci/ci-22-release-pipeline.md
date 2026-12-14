# CI-22 · release 流程绕过 dist/seed 检查

| 项 | 值 |
| --- | --- |
| 模块 | release / CI |
| 严重度 | **P1** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | 12-15～17（master-schedule §5.1） |
| 来源 | [供应链审计](../../docs/reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-4 |

## 现象

`release.yml` 直接：

```sh
tar -czf ct-linux-x64.tar.gz ct ctc
```

不调用：

- `selfhost/make-dist.sh`；
- `selfhost/check-dist-install.sh --require`；
- `selfhost/check-seed.sh`。

导致：

- 缺 `LICENSE`/`LICENSE.EXCEPTION`；
- 缺 `lib/core`；
- tarball 不可复现；
- 与 CI 测的 dist 不是同一产物；
- `PUBLISH_TAGS` 默认旧 tag。

## 修复

- release 复用 `make-dist.sh`；
- 跑 `check-dist-install --require` 与 `check-seed.sh`；
- `SOURCE_DATE_EPOCH`/`--mtime`/`--numeric-owner`/`gzip -n`；
- 校验 LICENSE/lib/core；
- 发布 tag 显式白名单；
- 加 provenance attestation。

## 验收

- release tarball 与 `make-dist` 字节一致；
- `check-dist-install` 绿；
- 两次构建可复现；
- `v1.7.0` tag 能实际发布。

## 处置追加（DEV，2026-12-15，首飞返工）

- 新流水线首飞（run 49413477355/49413485252）在 gate 13 变红：check-seed
  首次在 ubuntu GCC 上运行，`-Wformat-truncation` 对冻结层误报（AGENTS §6
  既定静音类，check-all 已带 wrapper，check-seed 缺）。
- 返工 `934f86e1d`：check-seed 套用与 check-all 同款 GCC 探测 wrapper；
  门禁脚本修不另计 fix（V-4），随 v1.7.15 重钉 tag 交付。
- 首飞红恰好证明新流水线不再「CI 所测 ≠ 所发」：旧流程从不跑 gate 13，
  该缺陷在 Linux 上存在至今未被发现。
