# SEC-05 · 包 `version` 路径穿越

| 项 | 值 |
| --- | --- |
| 模块 | security / packages（manifest 与 store） |
| 定性 | 路径穿越：store 外新建目录/文件 |
| 严重度 | **High（S1）** |
| 优先级 | **P1** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Pkg.h.ct:3364](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct#L3364) |
| 任务卡 | [F04](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F04） |
| 报告项 | [SEC-05](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

包 manifest 的 `version` 未校验，可把包树写到 `$CT_HOME` 之外。

## 证据

`version = ../../../../../escaped`；`ct get` 后 `escaped/` 出现在 store 外；已存在目录因 digest 不等被拒。

## 根因

`Pkg.h.ct:3364-3371` 的 `pkg_store_dir` 用 `%s/pkg/%s/%s/%s` 直接拼；name/publisher 有校验，`version` 无。

## 修复建议

`version` 只允许 `[0-9A-Za-z._+-]`，拒绝空、`..`、`/`、`\`；目标路径 `realpath` 前缀校验；`ct.lock` 同样校验。

## 验收判据

穿越 version 在 mkdir 前报错，store 外无新增；合法 semver 正常；篡改 lock 被 `--locked` 拒绝。

## 处置

- 已实现（2026-12-01）：`version` 仅允许 `[0-9A-Za-z._+-]`，拒绝空、`..`、`/`、`\`；落盘前做 realpath 前缀校验，`ct.lock` 行走同一校验。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-05` PASS（穿越 version 在 mkdir 前被拒，`$CT_HOME` 外无新增）。

## 关联

- 任务卡 F04（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-05（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B2（P1）

