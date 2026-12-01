# SEC-24 · 安装器顺序/glob/超时与 CI 钉 SHA

| 项 | 值 |
| --- | --- |
| 模块 | security / install + CI |
| 定性 | 加固：校验顺序与工具默认值 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [install.sh:143](../../install.sh#L143)、[.github/workflows/](../../.github/workflows) |
| 任务卡 | [F19b](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19b） |
| 报告项 | [§6.4](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

`install.sh` 的输入校验发生在破坏性操作之后；glob 任取；wget 无超时；tar 无 `--no-same-owner`；workflow `uses` 未钉 SHA。

## 证据

单引号校验在 `rm -rf` 与写 payload 之后（143 vs 152）；`ls -d ... | head -1`；wget 无 timeout；tar 无 `--no-same-owner`；`uses: @v4`。

## 根因

脚本顺序与工具默认值；workflow 未钉 commit。

## 修复建议

破坏性操作前完成全部校验；要求唯一顶层目录；wget 加超时；`tar --no-same-owner`；actions 钉 SHA；所有 workflow 最小 `permissions`。

## 验收判据

非法输入在删除前失败；多顶层目录拒绝；超时生效；CI 权限审计通过。

## 处置

- 已实现（2026-12-01）：prefix 单引号校验前移到任何 `rm -rf` 之前；归档必须恰好一个顶层目录；`wget -T 300`；`tar --no-same-owner`；workflow `uses` 钉 commit SHA 并声明最小 `permissions`。
- 残余：归档内 `..`/绝对路径依赖 tar 自身的拒绝，未另写解包器。
- 提交 `48a5a2f7`（workflow）+ `b21695e9`（installer）；`check-install.sh` 绿。

## 关联

- 任务卡 F19b（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.4（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）

