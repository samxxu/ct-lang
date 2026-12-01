# PKG-17 · 全项目评审：发布链最后一公里（默认 ref、workflow、dist 清单）

| 项 | 值 |
| --- | --- |
| 模块 | packages / 发布工程（安装器、CI、dist） |
| 定性 | 发布流程缺口；不改变包格式 |
| 严重度 | Medium（P2） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-04/05/22；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.3**（质量门禁与文档批；FR-22 dist 清单；tag / 默认 ref / 超时已完成） |
| 负责人 | DEV（安装器/CI）；REQ（版本决策）；REV（发布链复核） |
| 依据 | `install.sh:27` 默认 `v1.1.0`；`packages.yml` 两个 `if: false`；workflow 无 `timeout-minutes`；dist 无 `LICENSE`，`docs/dist.md` 11 项 vs 测试 13 项 |
| 关联 | [SEC-06](../security/sec-06-installer-integrity.md)、[F15](../security/sec-15-ci-download-checksum.md)、[F16](../security/sec-16-release-permissions.md) |

## 1 范围

1. **FR-04 默认 ref**：把 `install.sh` 默认从 `v1.1.0` 改为 `v1.2.0`，**前置是 `v1.2.0` tag 已创建并推送**；同时增加“源码/README/dist/默认 ref”版本一致性门禁，防止再次漂移。
2. **FR-05 workflow**：所有 job 设 `timeout-minutes`；`packages.yml` 两个 `if: false` 的 job 二选一——恢复（先重新打 tag）或删除并订正注释。
3. **FR-22 dist**：tarball 加入 `LICENSE` 与 `LICENSE.EXCEPTION`；`docs/dist.md` 的条目数与 `check-dist-install.sh` 实际断言统一（当前 11 vs 13）。

## 2 处置

- FR-04 在 tag 未就绪前只加门禁，不改默认值；否则安装器会下载 404。
- FR-05 超时可独立提交；空转 job 的恢复/删除需要所有者拍板，见评估 §5。
- FR-22 与 dist 构建脚本同批改，改完重出一次 dist 并跑 `check-dist-install.sh`（macOS 允许 skip）。

## 3 验收

- `git tag --list v1.2.0` 非空；`install.sh` 默认 ref 与源码 `VERSION`、README、dist 名一致；一致性门禁能对故意改错的版本报错。
- 每个 workflow job 都有 `timeout-minutes`；没有无解释的 `if: false`。
- 解包 dist 可见两个 LICENSE 文件；`docs/dist.md` 与实际文件数一致；`check-dist-install.sh` 绿或明确 skip。

## 4 依赖与风险

- FR-04 依赖 v1.2.0 tag；当前 `git tag --list v1.2.0` 为空，不能假装 tag 已存在。v1.2 的安全/语言卡已不在 open 列表，但 tag 仍需发布动作。
- 超时值需兼容安全套件/seed 自举耗时，不能设得过低。

## 5 执行记录

- **FR-04（完成）**：`v1.2.0` 已打并推送（annotated，指向 `18a5e3cb`）。`install.sh` 默认 `ref` 升到 `v1.2.0`；`test/docs/check-docs.py` 的版本断言新增 install.sh 默认 ref 比对，改错即 `FAIL: install.sh: default ref v1.1.0 != current v1.2.0`（已实测反例）。
- **FR-05（完成，首跑待观察）**：`packages.yml` 的 `host` / `target-aarch64` 去掉 `if: false`；四个 workflow 共 13 个 job 全部有 `timeout-minutes`（ci 90/90/45，nightly 60/60/30/60/60/60，packages 45/45，release 30/30）。恢复的 job 仍依赖 `ct-pkg/index` 里 `std` / `hal-posix` 的 0.1.0 行；若首跑红，按失败原样记录，不绕过。
- **FR-22（未做）**：dist LICENSE 与条目数统一随 **v1.2.3** 收口；tag 与 release 分离策略见 roadmap。
- **发布构建可移植性（完成）**：`v1.2.0` 的 release run `46737934080` 在 `Build static ct from the frozen seed` 失败——`cc -std=c99` 下 glibc 隐藏 POSIX `lstat`，`Pkg.c` / `Sh.c` 报 implicit declaration，publish job 因而跳过，GitHub 上没有 v1.2.0 Release。根因不是 tag 或 workflow 触发（`push` tag 已触发），而是 seed 构建缺少 POSIX 声明。修复：所有 seed 构建点加 `-D_DEFAULT_SOURCE`（`test/run.sh`、`seed-ct.sh`、`check-seed.sh`、`check-warnings.sh`、`check-ast.sh`、`install.sh`、`make-dist.sh`、`packages.yml`、`release.yml`、`security/run.sh`、`examples/c-superset`）；已验证 `-std=c99` 下"无宏报错 / 有宏通过"。CI 与后续 release 复用同一修复。
