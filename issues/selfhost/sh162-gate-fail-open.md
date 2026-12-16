# SH-162 · g0/g9/goldens fail-open

| 项 | 值 |
| --- | --- |
| 模块 | governance / docs / goldens |
| 严重度 | **Medium–High** |
| 状态 | **open** |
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
