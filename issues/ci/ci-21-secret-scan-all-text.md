# CI-21 · secret_scan 只扫固定扩展

| 项 | 值 |
| --- | --- |
| 模块 | CI / security |
| 严重度 | **Medium** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 ee4638aab（红证 6 项）、fdc5a31ea（修复全文本覆盖 + 二进制跳过日志）；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | **GATE-SEC 01-17～21**（[master-schedule](../../docs/planning/master-schedule.md) §5.2 2026-12-16 D-19 撞车修正；原卡片「12-15～17（§5.1）」已过时——§5.1 是 D-19 之前的快照，12-15～17 那一行实际归 CI-22/23，见 `de60e32cf` 已交付；2026-12-16 battle `slot-pick-20261216` 裁定 A） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-9 |

## 现象

`secret_scan.py` 只扫 14 种扩展；`.env`、`.pem`、`.key`、`ct.pkg` 等被跳过。  
`ghp_*` token、RSA key、AKIA key 放这些文件，`g7` 仍 0 hits。

## 修复

- 扫所有 tracked 非二进制文件（前 8 KiB NUL sniff）；
- >2 MiB 文本文件警告/失败，不静默跳过；
- 增加负例扩展。

## 验收

- `.env`/`.pem`/`.key`/`ct.pkg` 中的假密钥被检出；
- 正常文本不误报；
- 二进制跳过有明确日志。

## 处置（DEV，2026-12-21）

- `tools/gates/secret_scan.py` 取消 14 种扩展白名单：所有 tracked 文件都是候选，仅按扩展名单（图片/归档/对象文件）或前 8 KiB NUL 嗅探判二进制并打日志跳过。
- 超过 2 MiB 的文本不再静默跳过：扫描前 2 MiB 并在 stderr 警示（计入 oversized）。
- 红证：`test/ast/ci21_secret_scan_all_text.sh`（`baseline: df38e0c7f`；`.env`/`.pem`/`.key`/`ct.pkg`/无扩展名/大文件 6 项未检出）。
- 绿灯：夹具 7/7；`tools/check.sh g7` 通过（6407 文件 0 hits，二进制跳过有日志）。
