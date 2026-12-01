# SEC-21 · 词法/字面量 fail-open

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（lexer） |
| 定性 | 输入语义：静默截断/接受 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Lexer.h.ct:216](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L216)、[Lexer.h.ct:223](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L223) |
| 任务卡 | [F19a](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19a） |
| 报告项 | [§6.1](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

内嵌 NUL 后源码被静默丢弃、未闭合块注释到 EOF 被接受、超范围整型字面量饱和。

## 证据

`nul.ct` 编译成功且 `int x=1` 丢失；`unterm_comment.ct` `rc=0`；`out_long_num.c` 饱和为 `LONG_MAX`。

## 根因

`Lexer.h.ct:216` 扫描停在首个 NUL；`Lexer.h.ct:223-237` 未闭合注释当正常；字面量无溢出诊断。

## 修复建议

三类输入都报稳定诊断；诊断带位置。

## 验收判据

三个探针按预期失败；合法输入不变；`check-ast` 绿。

## 处置

- 已实现（2026-12-01）：`Module::read_file` 在词法前扫描原始字节；内嵌 NUL、未闭合块注释/字符串/字符、裸换行、trigraph 形态均 fail-closed；整型字面量溢出由 `tokovf` 显式诊断，不再饱和。
- 码：`E-PARSE-015/016/017/018/019/020`；`test/ast/p_sec19a.sh` 7 项（含 range 溢出回归）全绿。
- 提交 `6fb84aa6`。

## 关联

- 任务卡 F19a（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.1（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/ast/p_sec19a.sh <ct>` 8/0（内嵌 NUL、未闭合注释/字符串、裸换行、trigraph、整型溢出均 fail-closed）。

签收条件满足，状态置 `verified`。
