# SEC-26 · `print` 格式串与公开 API 长度契约

| 项 | 值 |
| --- | --- |
| 模块 | security / lib/core（API 边界） |
| 定性 | 设计风险加固：文档化内存破坏面 |
| 严重度 | **Low（S3，设计风险）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Str.shim.h:135](../../lib/core/Str.shim.h#L135) |
| 任务卡 | [F20](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F20） |
| 报告项 | [§4](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

`print` 把接收者当 C 格式串，`%n` 可写内存；`ct_str_view`/`Vec::from` 信任调用者长度。

## 证据

`Str.shim.h:135-155`：`<32768` 走 `vfprintf(stdout, view, ap)`，`>=32768` 走 `fwrite`；零实参下 `%n` 构成写原语。

## 根因

spec §4.78 明确 receiver 即格式串；公开 API 无长度校验。

## 修复建议

O5：本迭代不破坏性拆分；新增数据-only `write`/`puts` + 文档警示；`ct_str_view`/`Vec::from` 文档标注按契约调用。

## 验收判据

文档含 `%n` 警示；新 API 有测试；`print` 行为不变。

## 处置

- 待修复（open）。

## 关联

- 任务卡 F20（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §4（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）

