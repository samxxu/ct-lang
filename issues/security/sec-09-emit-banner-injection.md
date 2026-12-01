# SEC-09 · 源路径注入生成 C 注释

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（代码生成） |
| 定性 | 产物注入：注释闭合 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P1** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [EmitShell.h.ct:1056](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct#L1056) |
| 任务卡 | [F05](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F05） |
| 报告项 | [SEC-09](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

源路径含 `*/` 会闭合生成 C 的首行注释，向产物注入任意函数。

## 证据

目录名 `d*/`；生成 C 首行注释被闭合；注入函数编译后运行输出 `7`。

## 根因

`EmitShell.h.ct:1056-1057` 把源路径直接写进 `/* ... */` 注释，未转义。

## 修复建议

注释中的 `*/` 替换为 `* /`，或只写 basename 并做字符白名单；排查其他注释落点。

## 验收判据

含 `*/` 的目录可编译且无注入函数；goldens 仅注释文本变化；`check-all` 绿。

## 处置

- 已实现（2026-12-01）：生成 C 注释中的源路径转义 `*/` 与换行，注释无法被闭合。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-09` PASS（目录名含 `*/` 时 banner 注释只闭合一次，注入函数不存在）。

## 关联

- 任务卡 F05（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-09（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B2（P1）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-09`（emit banner 注入探针）。

签收条件满足，状态置 `verified`。
