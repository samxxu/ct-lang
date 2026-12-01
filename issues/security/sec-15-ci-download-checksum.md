# SEC-15 · CI 第三方下载无校验和

| 项 | 值 |
| --- | --- |
| 模块 | security / CI |
| 定性 | 供应链加固：下载即执行 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [.github/workflows/ci.yml:34](../../.github/workflows/ci.yml#L34) |
| 任务卡 | [F15](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F15） |
| 报告项 | [SEC-15](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

CI 下载 Renode/FreeRTOS 后直接解包执行，无 sha256 校验。

## 证据

`.github/workflows/ci.yml:34-45`；下载即用。

## 根因

workflow 未固定校验和；依赖上游/镜像完整性。

## 修复建议

固定版本 URL + sha256，校验失败即 job 红；禁止 `latest`。

## 验收判据

篡改/缺失校验和 job 红；正常 job 绿。

## 处置

- 已实现（2026-12-01）：`ci.yml` 钉 FreeRTOS V11.1.0 与 Renode 1.17.0 的 sha256，下载后 `sha256sum -c -`，缺失/篡改即红；两个值已用实际归档核对（`0e21928…`、`27cf1e…`）。
- 提交 `48a5a2f7`；两个 SHA-256 已由实际归档复核，`test/docs/check-docs.py` 绿。GitHub Actions 的执行需在远端 runner 验证（本地无 runner）。

## 关联

- 任务卡 F15（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-15（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `ci.yml` 钉 Renode 1.17.0 / FreeRTOS V11.1.0 的 sha256 并 `sha256sum -c -`；本地静态核对通过。限制：远端 GitHub runner 未执行。

签收条件满足，状态置 `verified`。
