# CI-20 · CI 未运行 g1/g2/g4/g5/g6/g7/g9

| 项 | 值 |
| --- | --- |
| 模块 | CI / governance |
| 严重度 | **High** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-3 |

## 现象

- `selfhost/check-all.sh` 只跑 `g0`/`g8` 治理检查；
- `.github/workflows/ci.yml` 只跑 `g0`/`g8` 和部分 selftest；
- `g1`（`free_fn_check`/`type_level_check`）、`g2`、`g4`、`g5`、`g6`、`g7`、`g9` 不在主 CI；
- PR 可新增无限未标自由函数/自由实例/secret 仍绿。

## 修复

- 在 CI 中显式运行 `tools/check.sh g1`、`g7`；
- 评估 `g2`/`g4`/`g5`/`g6`/`g9` 的 CI 接入；
- 加前置检查 Python >= 3.7；
- 不允许缺脚本时 skip。

## 验收

- CI 日志显示每个 gate 的退出码；
- 注入一个未标自由函数/secret，CI 红；
- 正常提交全绿；
- 文档更新 gate 列表。
