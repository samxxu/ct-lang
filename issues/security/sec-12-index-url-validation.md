# SEC-12 · `ct index verify` 不校验 git URL

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（索引） |
| 定性 | 输入校验缺口：注入载荷过检 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P1** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [PkgMeta.h.ct:369](../../selfhost/ct-ast/tool/pkg/PkgMeta.h.ct#L369) |
| 任务卡 | [F07](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F07） |
| 报告项 | [SEC-12](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`ct index verify` 不校验 git-url，含 `--upload-pack` 的索引行被判 OK。

## 证据

`badidx.txt` 含 `--upload-pack`；`ct index verify` 返回 `OK (1 rows)`。

## 根因

`Pkg.h.ct:3624-3665` 的 `index_row_check` 只校验字段数/名称，不校验 URL。

## 修复建议

`index_row_check` 调用 `pkg_url_validate`；拒绝前导 `-`/`ext::`/scp-like。

## 验收判据

恶意索引被拒并给诊断；合法索引仍 OK；`test/pkg/run.sh` 绿。

## 处置

- 已实现（2026-12-01）：索引行 `index_row_check` 调用与依赖相同的 `pkg_url_validate()`，选项型 URL 被拒并给迁移提示。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-11/SEC-12` PASS，`bash test/pkg/run.sh` 绿。

## 关联

- 任务卡 F07（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-12（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B2（P1）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-11/SEC-12`（fake git argv 注入与索引 URL 校验合并探针）。

签收条件满足，状态置 `verified`。
