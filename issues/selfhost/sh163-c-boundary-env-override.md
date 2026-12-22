# SH-163 · `CT_C_BOUNDARY` 覆盖显式 strict / 父 `ct.pkg` 继承

| 项 | 值 |
| --- | --- |
| 模块 | build / C boundary |
| 严重度 | **Medium** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 1b08677b6、df38e0c7f；REV 复核窗签收挂账。
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | GATE-SEC 01-17～21（2026-12-16 D-19/D-24 同步；起点微调待 REV 裁决 5，dispatch §2） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-10 |

## 现象

- `ct.pkg` 显式 `c-boundary = strict`，但 `CT_C_BOUNDARY=allow` 可覆盖；
- `parent/ct.pkg` 的 `allow` 可被 `parent/sub/child.ct` 继承。

## 修复

- 显式 manifest strict 优先于 env；
- 允许 override 时必须显式 CLI + 审计记录；
- `pkgroot_for()` 在项目/单元边界停止；
- 负例覆盖。

## 验收

- env 不能弱化显式 strict；
- 父包 allow 不影响子目录独立文件；
- 正常 `.m.ct`/package 不误伤。

## 补充（2026-12-11）

- `CT_CORE_DIR` 可替换 core shim 并注入 constructor；
- `test/c-boundary-wrap.sh` 可把单文件 allow 扩大为进程级。

## 处置（DEV，2026-12-21）

- 优先级改为「显式 `--c-boundary` → 包 manifest `c-boundary` 显式值 → `CT_C_BOUNDARY` → 默认 strict」：`Module::c_boundary_for` 先查 manifest，只有在包无显式键时才读环境变量。
- `pkgroot_for` 已按项目边界（`-I` 根 / core / cwd）停止，父包 `allow` 不会外溢到独立子目录（夹具覆盖）。
- 红证：`test/ast/sh163_c_boundary_env.sh`（`baseline: 6bbc55480`；首项 manifest strict 被 env 削弱为失败）。
- 绿灯：夹具 3/3；`check-seed` 两轮逐字节；`g1`、`p88`（`emitted_after` 重 pin 193355）、`check-all` 16 硬门禁通过。
