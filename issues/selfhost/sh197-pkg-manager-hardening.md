# SH-197 · 包管理器加固四项（publisher 白名单 / 临时文件并发 / git 原子性 / TOCTOU）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/pkg/PkgMeta.h.ct`、`pkg/PkgInstall.h.ct`、`pkg/PkgGit.h.ct`、`source/Sh.h.ct` |
| 严重度 | **P2 → 子项 2 升 P1**（pass-3 并发实跑 rc=0 静默跨包 SHA 污染，[D-098](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-098.md)；窗口不变仍在快赢包） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 82d8feaa5（红证四子项负例）、d46f67b3c（修复四项加固；`test/security` 13 探针 PASS 由 SH-198 处置同期复核确认）；REV 复核窗签收挂账。
| 窗口 | **01-13～15**（审计快赢包扩容，pass-2 审计 2026-12-13 USER 批准） |
| 锚点 | `b44096aff`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | bootstrap 审计第二轮报告（外部，live-repro 属实） |

## 现象（四子项）

1. **publisher 无白名单**：`PkgMeta.c:1001` 只查空/`local`/含 `/`——`ct index verify` 对
   publisher=`..` 的行返回 `OK (1 rows), rc=0`（报告 live-repro）。应校验
   `[a-z0-9][a-z0-9-]*` 并拒绝 `.`/`..`；
2. **固定名临时文件并发互踩**（**pass-3 升级 P2 → P1**）：`$HOME/.cache/ct-pkg/` 下
   `.ct-pkg.out`/`.err`/`.tags` 无 PID/`O_EXCL`/`flock`（`PkgInstall.c:674/681`、
   `PkgGit.c:937`）。**pass-3 并发实跑（4 worker × 100 次）迭代 1 即复现**：2 次互踩 rc=1，
   **1 次 rc=0 静默把 pkgb 的 commit SHA 写进 pkga 的 ct.lock**——供应链完整性缺陷；
3. **git 原子性**：`git reset --hard` 返回码未查（reset 失败静默用旧文件，
   `PkgInstall.c:872`）；`git checkout` 缺 `--` 分隔（`:858`，对照 `clone --quiet --` :804）；
4. **`product_open` TOCTOU**：`Sh.c:792-798` `lstat` 后 `fopen`，应 `open(O_NOFOLLOW)` + `fdopen`。

（报告第五子项 `ferror` 已拆至 [SH-187](sh187-pkgstore-ferror.md)，不重复。）

## 修复方向

- `index_row_check` 加 publisher 白名单；临时文件改 `mkstemp`/`O_EXCL` 后缀；
- reset 返回码失败即中止；checkout 补 `--`；`O_NOFOLLOW` + `fdopen` 重写打开路径；
- 修复均落 `selfhost/`（bootstrap 冻结）。

## 验收

- 四子项各一负例：`..` publisher 被拒、并发双跑不互踩、reset 失败中止安装、
  symlink 场景被拒；
- `test/security` 13 探针全 PASS；独立 PATCH（1.7.13 起）。

## 处置（DEV，2026-12-20）

- publisher：`index_row_check` 与 `pkg_identity_msg` 使用 `IndexModelNs::index_name_ok` 校验 `[a-z0-9][a-z0-9-]*`，保留 local 的原有诊断。
- 临时文件：PkgInstall 的 `.ct-pkg.out`/`.ct-pkg.err` 与 PkgGit 的 `.ct-pkg.tags` 改为 `XXXXXX` 模板 + `mkstemp`，关闭 fd 后交 git 重定向；PkgInstall 的 out 临时文件在 cache 目录创建之后建立。
- git 原子性：checkout 命令在 ref 后补 `--`；reset 的 `pkgo_git_run` 返回码检查失败即报错中止。
- `product_open`：改为 `open(..., O_NOFOLLOW)` 后 `fdopen`，保留 `w/wb` 等模式并拒绝最终路径 symlink。
- 红证：`test/ast/sh197_pkg_hardening.sh`（`baseline: ebbeeef56`）。
- 绿灯：`test/pkg/run.sh` 通过；`check-seed` 两轮逐字节；p88 `emitted_after` 重 pin 为 193348；`check-all` 16 硬门禁通过。
