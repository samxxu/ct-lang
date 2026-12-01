# SEC-20 · UAR 语料级未编译插桩

| 项 | 值 |
| --- | --- |
| 模块 | security / 安全门禁 |
| 定性 | 门禁覆盖缺口：名义覆盖 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [nightly.yml:71](../../.github/workflows/nightly.yml#L71)、[check-sanitizers.sh:170](../../selfhost/check-sanitizers.sh#L170) |
| 任务卡 | [F18](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F18） |
| 报告项 | [SEC-S5](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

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

- 已实现（2026-12-01）：fuzz 语料用 ASan+UBSan 编译；TSan 不可用不再 `exit 0`；nightly 增加 `detect_leaks=1` 的 parse/init/release 三个样例。
- 限制（记录在案）：UAR 仍是**单夹具**（`check-sanitizers.sh` 的 leak 用例），未做全语料插桩；该段注释已明确写出，避免“名义覆盖”。
- 提交 `d9194b72`；`check-sanitizers` 709 checks OK、`check-tsan` 2 passed。

## 关联

- 任务卡 F18（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-S5（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash selfhost/check-tsan.sh` 2/0；TSan 不可用仅 `--allow-skip` 放行；fuzz 编译带 ASan+UBSan；UAR 单夹具限制已记录在案。

签收条件满足，状态置 `verified`。
