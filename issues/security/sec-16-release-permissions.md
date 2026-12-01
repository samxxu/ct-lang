# SEC-16 · Release workflow 权限过大且可覆盖历史资产

| 项 | 值 |
| --- | --- |
| 模块 | security / CI |
| 定性 | 供应链加固：发布权限模型 |
| 严重度 | **Low（S3）** |
| 优先级 | **P0（F02b 前置）** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [.github/workflows/release.yml:16](../../.github/workflows/release.yml#L16) |
| 任务卡 | [F16](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F16） |
| 报告项 | [SEC-16](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

release workflow 有 `contents: write`，任意 tag 可发布，`--clobber` 可覆盖历史资产，无 environment 审批。

## 证据

`.github/workflows/release.yml:16-102`；仅 release.yml 声明 `permissions`。

## 根因

权限过大 + 无环境保护 + 可覆盖。

## 修复建议

`environment: release`（required reviewers）、最小 `permissions`、禁止 `--clobber`、已存在 release 拒绝、OpenSSH `ssh-keygen -Y` 签名（`ct-release` namespace，与 F02b 同钥）、tag 必须在受保护 ref。

## 验收判据

同 tag 二次发布失败；未审批无法发布；测试密钥签名可验。

## 处置

- 已实现（2026-12-01）：`.github/workflows/release.yml` 工作流级 `contents: read`，仅 publish job 在 `environment: release` 审批后提权 `contents: write`；`gh release view` 拒绝重复发布，上传不再使用 `--clobber`；发布源码包 + `SHA256SUMS`，并用 OpenSSH `ssh-keygen -Y`（namespace `ct-release`）对 `SHA256SUMS` 签名。
- 提交 `81c88b5b`；workflow 结构已在本地核对。GitHub Actions 的执行（审批门禁、同 tag 二次发布失败）需远端 release environment 验证。

## 关联

- 任务卡 F16（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-16（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B1（P0）

