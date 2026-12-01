# SEC-25 · 安全门禁覆盖窄

| 项 | 值 |
| --- | --- |
| 模块 | security / 安全门禁 |
| 定性 | 门禁加固：插桩与断言强度 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [test/fuzz/run.sh:62](../../test/fuzz/run.sh#L62)、[check-tsan.sh:17](../../selfhost/check-tsan.sh#L17)、[check-sanitizers.sh:107](../../selfhost/check-sanitizers.sh#L107) |
| 任务卡 | [F18](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F18） |
| 报告项 | [§6.5](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

安全门禁覆盖窄：fuzz 无 sanitizer、TSan 不可用 `exit 0`、负向只断言非 0、leak 全局关闭。

## 证据

`test/fuzz/run.sh:62` 无 `-fsanitize`；`check-tsan.sh:17-21` 不可用 `exit 0`；`check-sanitizers.sh:107` 跳过 219；`detect_leaks=0`。

## 根因

门禁把“工具不可用”当成功；断言只看退出码。

## 修复建议

fuzz 加 ASAN/UBSAN；TSan 不可用改非 0；负向校验诊断码；至少一 job 开 leak。

## 验收判据

注入已知缺陷门禁红；正常运行 ≤15min。

## 处置

- 已实现（2026-12-01）：fuzz 编译带 ASan+UBSan；TSan 构建/运行失败即非 0（不再静默 `exit 0`）；负向夹具统一要求 `--diag-codes` 稳定码（未具名走 `E-PARSE-999` 兜底）；nightly 增加 leak job。
- 证据：`check-sanitizers.sh` 709 checks OK、`check-tsan.sh` 2 passed、`test/fuzz/run.sh` 绿。
- 提交 `d9194b72`。

## 关联

- 任务卡 F18（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.5（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash selfhost/check-tsan.sh` 2/0、`bash selfhost/check-sanitizers.sh` 709/0；fuzz 带 ASan+UBSan，TSan 构建/运行失败非 0（静态核对）。

签收条件满足，状态置 `verified`。
