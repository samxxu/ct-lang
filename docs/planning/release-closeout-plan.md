# 发布链收口计划（CI-22 / CI-23，GLM 2026-12-12）

| 项 | 值 |
| --- | --- |
| 性质 | 计划/验收口径文档；**代码归 DEV `dev-v136`**，本文不写实现 |
| 作者 | GLM（[handoff](glm-handoff.md) H-12） |
| 议题 | [CI-22](../../issues/ci/ci-22-release-pipeline.md)（P1，open）· [CI-23](../../issues/ci/ci-23-installer-seed-manifest.md)（P1，open） |
| 依据 | [blocker-resolution-plan.md](blocker-resolution-plan.md) §2 · [供应链审计](../reviews/2026-12-11-antigravity-supply-chain-audit-evaluation.md) P-4/P-5 |
| 窗口 | DEV 修复 12-15～12-17；REV 复核 12-18～12-19；最终 publish 门 01-12 |
| 签收 | CI 关闭归 REV `review-p42` 复核 + EDITOR 复签；publish 决定归 USER |

## 1 CI-22 · release 复用 dist/seed 链

**DEV 工作面**（[CI-22](../../issues/ci/ci-22-release-pipeline.md) 修复节为准）：

1. `release.yml` 删除手写 `tar -czf`，改调 `selfhost/make-dist.sh`；
2. release 内跑 `selfhost/check-dist-install.sh --require` 与 `selfhost/check-seed.sh`；
3. 固定 `PUBLISH_TAGS` 为本次 tag（禁止默认旧 tag 白名单放行）；
4. 产物必须含 `LICENSE`、`LICENSE.EXCEPTION`、`lib/core`；可复现参数（`SOURCE_DATE_EPOCH`/`--mtime`/`--numeric-owner`/`gzip -n`）按 issue 修复节执行；
5. provenance attestation 按 issue 修复节执行。

**验收（REV 复核命令）**：

- release tarball 与本地 `make-dist.sh` 产物**字节一致**（sha256 对照）；
- `check-dist-install --require` 绿；`check-seed.sh` 绿；
- 同一 tag 两次构建 sha256 相同（可复现）；
- `v1.7.0` 之后首个 tag 走新链实际发布一次。

**负例 3 条（每条必须变红）**：

| # | 操作 | 预期 |
| --- | --- | --- |
| N1 | 产物目录删 `LICENSE` | release 红（manifest/校验不过） |
| N2 | 改 seed 源一字节后触发 release | `check-seed.sh` 红，release 中止 |
| N3 | 触发 release 的 tag 不在 `PUBLISH_TAGS` 白名单 | release 红，不产 tarball |

## 2 CI-23 · installer/seed 校验 manifest

**DEV 工作面**（[CI-23](../../issues/ci/ci-23-installer-seed-manifest.md) 修复节为准）：

1. `seed-ct.sh` 编译前校验 `bootstrap/MANIFEST.sha256`；
2. `install.sh` 校验下载包 manifest + release 签名（既有 SHA256SUMS 签名校验保留）；
3. 文档改 tag-pinned 安装指引，删除/替换 `curl .../main/install.sh` 浮动引用；
4. 校验失败闭锁（exit 非 0），无跳过开关。

**验收（REV 复核命令）**：

- 正常 seed/install 全绿；
- manifest 校验先于任何编译/下载执行（脚本审计）；
- 文档门禁：仓内 README/install 文档 `grep 'curl .*main'` 0 命中（新增检查入 check-docs 或 CI，接 CI 由 DEV 定实现位置）。

**负例 3 条（每条必须变红）**：

| # | 操作 | 预期 |
| --- | --- | --- |
| N1 | 改 `bootstrap/` 下 seed 文件一字节 | `seed-ct.sh` 红，不编译 |
| N2 | 删 `bootstrap/MANIFEST.sha256` | `seed-ct.sh`/`install.sh` 红（缺 manifest 闭锁） |
| N3 | 下载/安装的 tag 与 release 不匹配（或脚本来自浮动 main） | `install.sh` 红 |

## 3 派工

| 任务 | Owner | 窗口 | 交付 |
| --- | --- | --- | --- |
| CI-22 修复 + N1–N3 | DEV `dev-v136` | 12-15～12-17 | workflow 改动 + 负例夹具 + 运行记录 |
| CI-23 修复 + N1–N3 | DEV `dev-v136` | 12-15～12-17（可与 CI-22 并行，不同文件集） | 脚本/文档改动 + 负例夹具 + 运行记录 |
| CI-22/23 复核 | REV `review-p42` | 12-18～12-19 | 复核报告：正例绿 + 负例红逐条贴输出；回链两 issue |
| EDITOR 复签 | EDITOR `judge-p39-2` | REV 后 | 两 issue 转 `verified`/关闭（EDITOR 签，非本文代签） |

## 4 最终 publish 门（发布前逐项勾）

只有同时满足才允许发布：

- [ ] CI-22 closed（REV 复核 + EDITOR 复签）；
- [ ] CI-23 closed（REV 复核 + EDITOR 复签）；
- [ ] release environment/signing 实测通过（一次真实 tag 发布演练）；
- [ ] `make-dist.sh` / `check-dist-install.sh --require` / `check-seed.sh` 全绿；
- [ ] 产物 manifest 与发布 tag 一致（sha256 对照记录入 release 报告）；
- [ ] 文档无 `curl main` 浮动安装引用；
- [ ] publish 决定由 USER 执行（tag 属所有者动作，本程序不代打）；
- [ ] tag 节奏按 [tag 候选清单](tag-candidates-2027-01.md) §四拍板（甲/乙/丙 + tools 豁免 + CI-21 是否打）。

任何一项不满足：不发版；修复后重走本清单。
