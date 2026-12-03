# PKG-17 · 全项目评审：发布链最后一公里（默认 ref、workflow、dist 清单）

| 项 | 值 |
| --- | --- |
| 模块 | packages / 发布工程（安装器、CI、dist） |
| 定性 | 发布流程缺口；不改变包格式 |
| 严重度 | Medium（P2） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-04/05/22；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.4**（质量门禁与文档批；只剩 FR-22 dist 清单） |
| 负责人 | DEV（安装器/CI）；REQ（版本决策）；REV（发布链复核） |
| 依据 | FR-04/05 已关闭（默认 ref 升到 `v1.2.2`、workflow 超时已设、packages 门禁已改离线）；剩 dist 无 `LICENSE`，`docs/dist.md` 11 项 vs 测试 13 项；**不再依赖 `ct-pkg/index` / `ct get` / `hal-posix`** |
| 处置证据 | **verified**（2026-12-04，REV，基线 `d4e7b5990` / v1.2.6）：`make-dist.sh --cross zig` 出 `ct-linux-x64.tar.gz`（sha256 `5e72182b…f1632b`），`p83_dist.sh` 断言 2 个许可 + 13 个 `lib/core` 文件；`docs/dist.md` 同记 13；`install.sh` 默认 ref `v1.2.6` = `CTC_VERSION` 且 `check-docs` 校验；packages.yml 仅离线 job。见 [收口审计](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §8 |
| 关联 | [SEC-06](../security/sec-06-installer-integrity.md)、[F15](../security/sec-15-ci-download-checksum.md)、[F16](../security/sec-16-release-permissions.md) |

## 1 范围

1. **FR-04 默认 ref**（已完成）：`install.sh` 默认 ref 随发布升到 `v1.2.2`；版本一致性门禁已能对故意改错的默认 ref 报错。
2. **FR-05 workflow**（已按离线重定性）：所有 job 已设 `timeout-minutes`；`packages.yml` 不再恢复 `ct-pkg/index` / `hal-posix` / `ct get` 外部 leg，改为只跑 `test/pkg/run.sh` 的仓内夹具。外部包不再是硬前置。
3. **FR-22 dist**：tarball 加入 `LICENSE` 与 `LICENSE.EXCEPTION`；`docs/dist.md` 的条目数与 `check-dist-install.sh` 实际断言统一（当前 11 vs 13）。

## 2 处置

- FR-04 已随 `v1.2.1` / `v1.2.2` 发布完成，不再改默认 ref。
- FR-05 已按“外部包摘除”落地：`packages` 门禁离线化（`4b1dac17`），不依赖外部索引；本卡不再要求恢复外部 job。
- FR-22 与 dist 构建脚本同批改，改完重出一次 dist 并跑 `check-dist-install.sh`（macOS 允许 skip）。

## 3 验收

- `install.sh` 默认 ref 与源码 `VERSION`、README、dist 名一致；一致性门禁能对故意改错的版本报错。
- 每个 workflow job 都有 `timeout-minutes`；`packages` 门禁只跑 `test/pkg/run.sh`，不出现 `ct-pkg/index` / `hal-posix` / `ct get` 外部 leg。
- 解包 dist 可见两个 LICENSE 文件；`docs/dist.md` 与实际文件数一致；`check-dist-install.sh` 绿或明确 skip。

## 4 依赖与风险

- FR-04 已随 `v1.2.1` / `v1.2.2` 发布完成，无 tag 前置。
- 超时值需兼容安全套件/seed 自举耗时，不能设得过低。
- 外部包已摘除：不得把 `ct-pkg/index` / `hal-posix` 重新写成 FR-22 的前置；离线夹具失败就按失败记录。

## 5 执行记录（2026-12-02，v1.2.4）

- **FR-22 完成**：`selfhost/make-dist.sh` 把 `LICENSE` 与 `LICENSE.EXCEPTION` 复制到
  tarball 根目录并写入显式文件清单（缺任一文件直接失败）；`test/ast/p83_dist.sh` 与
  `selfhost/check-dist-install.sh` 都断言两个许可文件存在且非空，并把“只允许 ct/ctc/许可/
  lib/core”的白名单同步。`docs/dist.md` / `docs/dist.en.md` 的 `tar -tzf` 清单补上两个
  许可文件，内置层计数由 11 订正为实际 `find lib/core -type f | wc -l` = **13**。
- `lib/core` 新增的 `CharStr.m.ct` 与 `Str.shim.h` 也进入文档清单，条目数与仓库一致。
- 验证入口：`sh test/ast/p83_dist.sh --require`（需先出 dist）与
  `sh selfhost/check-dist-install.sh --require`（Linux host）；macOS 按设计 skip 77，
  不伪装通过。
- FR-04/FR-05 在更早批次已完成，本批只做 FR-22。

- **FR-04（完成）**：`install.sh` 默认 ref 随发布升到 `v1.2.2`；`test/docs/check-docs.py` 的版本断言校验默认 ref，改错即失败。
- **FR-05（完成，已按离线重定性）**：`packages.yml` 删除 `ct-pkg/index` → `hal-posix` + `std` 的发布包 leg，改为只跑 `test/pkg/run.sh` 的仓内离线夹具（`4b1dac17`）；四个 workflow 的 job 均有 `timeout-minutes`。外部包不再是硬前置。
- **FR-22（未做）**：dist LICENSE 与条目数统一随 **v1.2.4** 收口；tag 与 release 分离策略见 roadmap。
- **发布构建可移植性（完成）**：`v1.2.0` 的 release run `46737934080` 在 `Build static ct from the frozen seed` 失败——`cc -std=c99` 下 glibc 隐藏 POSIX `lstat`，`Pkg.c` / `Sh.c` 报 implicit declaration，publish job 因而跳过，GitHub 上没有 v1.2.0 Release。根因不是 tag 或 workflow 触发（`push` tag 已触发），而是 seed 构建缺少 POSIX 声明。修复：所有 seed 构建点加 `-D_DEFAULT_SOURCE`（`test/run.sh`、`seed-ct.sh`、`check-seed.sh`、`check-warnings.sh`、`check-ast.sh`、`install.sh`、`make-dist.sh`、`packages.yml`、`release.yml`、`security/run.sh`、`examples/c-superset`）；已验证 `-std=c99` 下"无宏报错 / 有宏通过"。CI 与后续 release 复用同一修复。

## 6 收口复核（REV，2026-12-04，基线 `d4e7b5990` / v1.2.6）

> 结论：**verified**。§5 末尾那条「FR-22（未做）」是 v1.2.4 发布前的旧记录，与同节前面的
> 「FR-22 完成」及本次实测矛盾；本段不改写历史行，以实测为准。完整报告见
> [2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §8。

### 6.1 FR-22 dist LICENSE 与条目数

```console
$ bash selfhost/make-dist.sh --cross /opt/homebrew/bin/zig --no-smoke
file: ELF 64-bit LSB executable, x86-64, version 1 (SYSV), statically linked, with debug_info, not stripped
artefact: .../dist/ct-linux-x64.tar.gz
sha256:   5e72182b9dade97a7489b5f8181c3e5302669b11db52ed0b2ad1de19b3f1632b

$ sh test/ast/p83_dist.sh .temp/audit/ct-ast
ok   sha256sum -c accepts the artefact
ok   sha256 matches 5e72182b9dade97a7489b5f8181c3e5302669b11db52ed0b2ad1de19b3f1632b
ok   the tarball contains ct, ctc, 2 licences and 13 lib/core files
ok   unpacked ct is executable
ok   unpacked ctc is the ct symlink
ok   ELF 64-bit x86-64 (ELF 64-bit LSB executable, x86-64, version 1 (SYSV), statically linked, with debug_info, not stripped)
skip p83/dist: artefact exists but cannot run a Linux x86-64 binary here (see docs/dist.md for the two curl commands (or run on Linux))   # exit 77
```

- tarball 实列：`ct`、`ctc`、`LICENSE`、`LICENSE.EXCEPTION`、`lib/core/**`；
  `LICENSE` 35149 B、`LICENSE.EXCEPTION` 3375 B、`find lib/core -type f | wc -l` = **13**；
- `docs/dist.md:19-45` 的 `tar -tzf` 清单同样列两许可与 13 个内置层文件，条目数一致；
- `selfhost/make-dist.sh:153-160` 在缺任一许可时直接失败；
- `selfhost/check-dist-install.sh` 在 Darwin 上按设计 `skip`（77）：
  `skip check-dist-install: needs a Linux x86-64 host ...`，符合本卡「绿或明确 skip」；
- 运行段（`ct -v` / 编译）未在本机验证，属宿主限制，**不把 skip 当通过**。

### 6.2 FR-04 默认 ref 与 FR-05 workflow

```console
$ grep -n 'ref=${CT_REF' install.sh
27:ref=${CT_REF:-v1.2.6}
$ grep -n 'CTC_VERSION' selfhost/ct-ast/main.ct | head -1
57:#define CTC_VERSION "1.2.6"
$ grep -n 'default_ref' test/docs/check-docs.py
861:    # FR-04/PKG-17: the installer's default ref must follow CTC_VERSION.
```

`python3 test/docs/check-docs.py` 实跑 OK（含默认 ref 断言）。workflow：`packages.yml` 只有一个
`offline` job（`timeout-minutes: 45`），只跑 `bash test/pkg/run.sh`，无 `ct-pkg/index` /
`hal-posix` / `ct get` 外部 leg；ci / nightly / release / release-preflight 的每个 job 均有
`timeout-minutes`（分别 3/7/2/1 个 job 全部覆盖）。

### 6.3 验收对照

| 验收项 | 结果 |
| --- | --- |
| 默认 ref 与 `CTC_VERSION` 一致、门禁可报错 | 通过（`v1.2.6` = `v1.2.6`） |
| 每个 workflow job 有超时、packages 只跑离线夹具 | 通过 |
| 解包可见两个 LICENSE、条目数与 `docs/dist.md` 一致 | 通过（13） |
| `check-dist-install.sh` 绿或明确 skip | 明确 skip 77（Linux host 段） |
