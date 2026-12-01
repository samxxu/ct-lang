# SEC-06 · 安装链与种子无可信完整性

| 项 | 值 |
| --- | --- |
| 模块 | security / install + dist + CI |
| 定性 | 供应链：下载即编译、默认漂移 |
| 严重度 | **High（S1）** |
| 优先级 | **P0** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [install.sh:83](../../install.sh#L83)、[bootstrap/MANIFEST.sha256](../../bootstrap/MANIFEST.sha256) |
| 任务卡 | [F02a / F02b](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F02a / F02b） |
| 报告项 | [SEC-06](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`install.sh` 对下载源码包无 sha256/签名校验，默认 `ref=main`；`MANIFEST` 未签名且安装器不读 `dist/*.sha256`。

## 证据

`grep MANIFEST|sha256 install.sh` 无匹配；manifest 148 行仅仓库内自指校验；默认 `ref=main`。

## 根因

`install.sh:83-120` 下载后直接解包编译；release 产物摘要不参与安装。

## 修复建议

F02a：默认 `CT_DEFAULT_REF=v1.1.0`，固定 tag/commit + 归档 sha256，失败 fail-closed；F02b：OpenSSH `ssh-keygen -Y`（Ed25519，namespace `ct-release`）签 `SHA256SUMS`，不引入 minisign/cosign；默认拒绝分支名（O2）。

## 验收判据

篡改归档即拒绝且不写 prefix；`-V main`/`--ref main` 被拒；默认落在 `v1.1.0`；测试密钥 `ssh-keygen -Y verify` 通过；`check-install` 与 `check-dist-install` 绿。

## 处置

- 已实现（2026-12-01，F02a/F02b）：默认 `CT_DEFAULT_REF=v1.1.0`；`-V/--version/--ref` 只接受 `vX.Y.Z` tag 或 40 位 commit SHA，分支名一律拒绝；下载后先校验归档 sha256，再验 `SHA256SUMS` 的 OpenSSH Ed25519 签名（namespace `ct-release`），缺 `ssh-keygen` 即 fail-closed；`keys/release.pub` 与 `install.sh` 内置公钥逐字节一致。
- 提交 `81c88b5b`（本次补齐 `--ref` 同义别名）；`bash selfhost/check-install.sh` 绿；`sh install.sh --ref main` 退出 1 并提示拒绝分支。

## 关联

- 任务卡 F02a / F02b（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-06（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B1（P0）；F02a 先落，F02b 依赖 F16


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `sh install.sh --ref main` 退出非 0 并拒绝分支；`install.sh` 含 `SHA256SUMS` + `ssh-keygen -Y` 校验与 `CT_DEFAULT_REF=v1.1.0`；`bash selfhost/check-install.sh` OK。

签收条件满足，状态置 `verified`。
