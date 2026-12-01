# SEC-20 · UAR 语料级未编译插桩

| 项 | 值 |
| --- | --- |
| 模块 | security / 安全门禁 |
| 定性 | 门禁覆盖缺口：名义覆盖 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [nightly.yml:71](../../.github/workflows/nightly.yml#L71)、[check-sanitizers.sh:170](../../selfhost/check-sanitizers.sh#L170) |
| 任务卡 | [F18](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F18） |
| 报告项 | [SEC-S5](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

nightly 只设 `ASAN_OPTIONS` 运行时选项，UAR 语料级未编译插桩，名义覆盖。

## 证据

`nightly.yml:71-79`；`check-sanitizers.sh:170` 仅单夹具且仅 clang 插桩；GCC 下空转。

## 根因

运行时选项不能替代编译侧 `-fsanitize-address-use-after-return`。

## 修复建议

至少一个 job 对全语料加编译侧插桩；否则显式记录仅单夹具的限制。

## 验收判据

全语料 UAR 插桩或文档记录限制；已知 UAR 夹具能被门禁捕获。

## 处置

- 待修复（open）。

## 关联

- 任务卡 F18（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-S5（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）

