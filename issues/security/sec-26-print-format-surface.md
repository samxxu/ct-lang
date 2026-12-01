# SEC-26 · `print` 格式串与公开 API 长度契约

| 项 | 值 |
| --- | --- |
| 模块 | security / lib/core（API 边界） |
| 定性 | 设计风险加固：文档化内存破坏面 |
| 严重度 | **Low（S3，设计风险）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Str.shim.h:135](../../lib/core/Str.shim.h#L135) |
| 任务卡 | [F20](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F20） |
| 报告项 | [§4](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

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

- 已实现（2026-12-01）：`Str`/`String` 新增数据出口 `write()`/`puts()`（不解析 `%n`、内嵌 NUL 不截断）；规范 §4.78 与 `lib/core/README` 明确 `print`/`println` 的 receiver 是格式串，不可信文本必须走数据出口。
- 测试：`test/ast/260_str_write`（`%`/`%n` 原样写出，`puts` 只多一个换行）。
- 残余：`ct_str_view`/`Vec::from` 仍公开，维持调用方长度契约，未改为 `unsafe`。
- 提交 `571f9da8`。

## 关联

- 任务卡 F20（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §4（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `test/ast/260_str_write` 编译运行与 `prog.expected.out` 逐字节一致；`write()`/`puts()` 不解析 `%n`；`ct_str_view`/`Vec::from` 残余已记录。

签收条件满足，状态置 `verified`。
