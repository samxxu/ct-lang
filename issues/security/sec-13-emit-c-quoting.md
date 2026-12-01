# SEC-13 · `--emit-c` 打印命令未引用路径

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（CLI 输出） |
| 定性 | 命令注入：复制即执行 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Module.h.ct:4576](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4576) |
| 任务卡 | [F13](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F13） |
| 报告项 | [SEC-13](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`--emit-c` 打印的 `cc` 建议命令未引用路径，复制执行可注入参数/命令。

## 证据

输出 `cc … out/a b.c`（路径含空格即断参）。

## 根因

`Module.h.ct:4576-4623` 直接 printf 路径。

## 修复建议

所有路径/flag 走 `ct_text_quote`；一行一条命令。

## 验收判据

含空格/`;`/`$()` 的路径打印后可安全执行；正常输出不变。

## 处置

- 已实现（2026-12-01）：`--emit-c` / 编译打印行的路径按 token 单引号引用，空格与引号不再破坏命令结构。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-13` PASS。

## 关联

- 任务卡 F13（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-13（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-13`（生成 C 引号转义探针）。

签收条件满足，状态置 `verified`。
