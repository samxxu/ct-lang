# SEC-11 · 包 dep / 索引 git 参数注入（条件立案）

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（git URL） |
| 定性 | 条件性命令执行：git 选项注入 |
| 严重度 | **Low（S3，端到端未证明）** |
| 优先级 | **P1** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [PkgStore.h.ct:463](../../selfhost/ct-ast/tool/pkg/PkgStore.h.ct#L463)、[PkgInstall.h.ct:159](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L159) |
| 任务卡 | [F07](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F07） |
| 报告项 | [SEC-11](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

包 `dep` 或索引行可注入 git 选项，如 `--upload-pack`；CLI 拦前导 `-`，依赖/索引路径不拦。

## 证据

假 git 日志出现 `clone --quiet --upload-pack=sh -c touch% pwn://ignored`；未证明真实 git 执行。

## 根因

`Pkg.h.ct:1534-1551` 的 `git_url` 对含 `://` 的 spec 原样透传；`Pkg.h.ct:1978` 的 `git clone` 未加 `--`；`index_row_check` 不校验。

## 修复建议

`pkg_url_validate` scheme 白名单；拒绝前导 `-`、`ext::`、scp-like；git 子命令 URL 前加 `--`；索引复用校验器。

## 验收判据

恶意 dep/索引被拒；https/ssh/file/本地正常；真实 git 探针证明 argv 有 `--`；端到端 PoC 按评估结论 §7 出结论。

## 处置

- 已实现（2026-12-01，按加固关闭）：统一 `pkg_url_validate()`（允许 `https://`、`ssh://`、`file://` 与本地路径；拒绝 scp-like、前导 `-`、`ext::`、空串和控制字符；`http://`/`git://` 需 `CT_ALLOW_INSECURE_GIT=1`），所有 git 子命令在 URL 前加 `--`。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-11/SEC-12` PASS。端到端 PoC 未证明（`test/security/sec11-real-git.sh` 记录 `NOT PROVEN`），按评估结论 §7 降 S3、按加固关闭。

## 关联

- 任务卡 F07（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-11（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B2（P1）
- 条件立案：F07 owner 在合并前提交 `test/security/sec11-real-git.sh`；证明执行升 S2，超期未证降 S3 按加固关闭；修复不等待 PoC。


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-11/SEC-12`（fake git argv 注入与索引 URL 校验合并探针）。

签收条件满足，状态置 `verified`。
