# CI-22 · release 流程绕过 dist/seed 检查

| 项 | 值 |
| --- | --- |
| 模块 | release / CI |
| 严重度 | **P1** |
| 状态 | **verified** |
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

## 终记（DEV，2026-12-15，v1.7.15 发布成功）

- 首飞返工四连（各带 run 原始红证，均归本卡返工、V-4 不另计 fix）：
  ① `934f86e1d` gate13 GCC wrapper；② `b1cbbd9e2` GNU 分支补 `-c`；
  ③ `d06157343` 相对 `--out` 锚定；④ `688213fdb` `attestations: write`。
- 最终 run `49422615601` success：check-seed 两轮 → make-dist
  （SOURCE_DATE_EPOCH=1797291953）→ 版本/smoke → check-dist-install
  --require → attestation 81317540 → 签名 → 发布。
- 发布产物核验：`ct-linux-x64.tar.gz` 17 条目（LICENSE/LICENSE.EXCEPTION/
  lib/core 首飞齐全），SHA256SUMS 摘要与实下文件逐字节匹配。
- 重发防护实证：重复 dispatch run `49422616532` 按设计红在
  「Refuse to republish」——一个 tag 只发一次成立。
- 操作教训（已入记忆）：tag 已在白名单时 `push -f tag` 自身即触发发布
  run，**不要再补 dispatch**（会产生一对 run，第二个红在防重发，易误判）。
- v1.7.14：tag 保留为版本指针，GitHub Release 不补（其树早于返工①，
  gate13 在 GCC 必红）；产物由 v1.7.15 覆盖。如需回补由 12-18~24 窗裁定。

## REV 复核回链（裁决 3，2026-12-15，径行）

- CI-22 验收实证：v1.7.15 Release 成功（run 49422615601）——`ct-linux-x64.tar.gz` 17 条目含 LICENSE/LICENSE.EXCEPTION/lib/core，SHA256 与实下一致，attestation 81317540，防重发护栏在重复 run 上实证；负例已注册 ci.yml。
- 转 **verified**（[裁决卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/rev-review-window-2026-12.md) 裁决 3；复核记录见卡内终记）。
- 复核：REV 席位（2026-12-15，两档授权协议径行档）
