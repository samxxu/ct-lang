# SEC-10 · 包树符号链接把包外文件复制进 store

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（`copy_tree`） |
| 定性 | 信息泄露：链接跟随 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [PkgMeta.h.ct:773](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L773) |
| 任务卡 | [F12](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F12） |
| 报告项 | [SEC-10](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

包内符号链接被 `copy_tree` 跟随，包外任意可读文件被复制进 store。

## 证据

`leak -> ~/.ssh/id_rsa`；安装后 store 内 `leak` 内容为私钥，权限 0644。

## 根因

`Pkg.h.ct:1395-1446` 的 `copy_tree` 用 `stat` 跟随链接。

## 修复建议

改 `lstat`；拒绝符号链接，或只复制链接本身并限制目标在包根内；拒绝绝对/`..` 目标。

## 验收判据

链接包被拒或链接不跟随；store 无 secret；正常包安装不变。

## 处置

- 已实现（2026-12-01）：包树复制拒绝符号链接，链接目标不再被带进共享 store。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-10` PASS（包内指向外部 secret 的链接被拒）。

## 关联

- 任务卡 F12（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-10（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-10`（包拷贝符号链接外泄探针）。

签收条件满足，状态置 `verified`。
