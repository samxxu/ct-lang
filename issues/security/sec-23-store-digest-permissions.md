# SEC-23 · store digest 与权限缺口

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（store） |
| 定性 | 完整性/权限加固 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Pkg.h.ct](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct) |
| 任务卡 | [F19b](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19b） |
| 报告项 | [§6.3](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

包 digest 不含权限位与空目录；store 目录 0755、文件 0644；`ct.lock` 写原始 URL。

## 证据

`chmod 755` 后 `ct build --locked` 仍通过；内容改则 `does not match`；`umask 077` 只作用于 git 子进程；lock 含原始 URL。

## 根因

`dir_digest` 只收常规文件内容；store 权限固定；lock 未脱敏。

## 修复建议

digest 纳入 mode 与空目录；store 0700/0600；lock 写脱敏 URL。

## 验收判据

`chmod` 后 digest 不等；store 0700/0600；lock 无 token。

## 处置

- 已实现（2026-12-01）：digest 纳入目录行（含空目录）与普通文件执行位；store 目录 0700、文件 0600 并保留执行位；`ct.lock` 的 URL 去掉凭据。
- 证据：`chmod 755` 后再次 `ct get` 报 `stored tree does not match the source digest`；store 实测 `drwx------` / `-rw-------`；`test/pkg/run.sh` 全绿。
- 提交 `6fb84aa6`（实现）+ `b21695e9`（夹具）。

## 关联

- 任务卡 F19b（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.3（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/pkg/run.sh` 165/0；store 目录 0700、文件 0600、执行位纳入 digest（静态核对 `Pkg.h.ct`）。

签收条件满足，状态置 `verified`。
