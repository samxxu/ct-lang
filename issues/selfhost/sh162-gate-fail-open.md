# SH-162 · g0/g9/goldens fail-open

| 项 | 值 |
| --- | --- |
| 模块 | governance / docs / goldens |
| 严重度 | **Medium–High** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 268ce2016、6bbc55480；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | GATE-SEC 01-17～21（2026-12-16 D-19/D-24 同步；起点微调待 REV 裁决 5，dispatch §2） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-8 |

## 现象

- `g0` 找不到外部 `sync-agents.sh` 时 warn + `rc=0`；
- `g9` 删除 `docs/spec/ai-coding-workflow.md` 后 SKIP + `rc=0`；
- `version=9.9.9-FAKE` 仍 `g9: OK`；
- 删除 golden 子套件/覆盖 env 变量仍绿；
- 全局版本归一化吞掉 `v9.9.9`。

## 修复

- 用仓库内副本校验 spec block，不依赖 `$HOME`；
- 缺 spec 文件 → `rc=1`；
- 缺 golden 脚本 → `rc=1`；
- env 覆盖需显式 test flag；
- 版本归一化只作用于 banner 行。

## 验收

- 删 spec/改 block/删 golden/改版本负例全红；
- 正常 check-docs/goldens 绿；
- 不依赖宿主路径。

## 处置（DEV，2026-12-21）

- `tools/gates/spec_pin.py`：master spec 与 in-repo 副本都缺失时由 `SKIP + rc=0` 改为 `FAIL + rc=1`（校验无源即红）。
- `tools/check.sh g0`：`sync-agents.sh` 不可用时不再只 warn；要求 in-repo 副本存在且 spec block 体非空，否则失败；可用时仍走外部校验。
- 红证：`test/ast/sh162_gate_fail_open.sh`（`baseline: 10afef957`；缺副本与缺源两项 SKIP/警告 rc=0）。
- 绿灯：该夹具 5/5（缺 in-repo 副本红、篡改副本红、伪造版本红、无源红、in-repo 源绿）；`tools/check.sh g0/g9` 通过。
