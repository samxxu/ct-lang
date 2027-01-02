# CRITICAL-FIX · P0/P1 修复排期（2026-12-11 修订）

> **2026-12-13**：本档为压缩排期前的旧档，SEC 日期与"后续"表已过时；现行权威排期与 DEV 派工见 [task-dispatch-2026-12-13](task-dispatch-2026-12-13.md) 与 [master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md)。B0/A0–B2/A2 的日历缺口已登记于 dispatch §4（REV 12-18～24 裁决）。

| 项 | 值 |
| --- | --- |
| 原则 | P0 立即插队；P1 按“内存破坏 → 边界/门禁 → 供应链 → DoS”排序 |
| 版本 | 每个 fix 一个 PATCH；不占 MINOR |
| 当前 | `v1.7.11`；SH-156、SH-153 已 verified；SH-168、SH-164、SH-157 待 REV 复核；SH-175 已交付待 REV；SH-158 已交付待 REV；SH-169 已交付待 REV；CI-20 已交付待 REV |
| 单写者 | 编译器/selfhost 任务串行；tools/CI 可与编译器并行，但不同文件 |

## W1 · P0（12-11～12-14）

| ID | Issue | 目标 | 日期 |
| --- | --- | --- | --- |
| SEC-1 | [SH-164](../../issues/selfhost/sh164-line-filename-injection.md) | `#line` 文件名注入 | 12-11～12 |
| SEC-2 | [SH-157](../../issues/selfhost/sh157-seed-symlink-backdoor.md) | seed symlink/glob | 12-12～13 |
| SEC-3 | [SH-175](../../issues/selfhost/sh175-tree-digest-framing.md) | 树摘要框架 | 12-13～14 |

> 2026-12-11 进展：F1 SH-156 → `v1.7.1`、F2 SH-153 → `v1.7.2` 已交付（红/绿、TSan、门禁证据见各 Issue 条目）；W2 SEC-4 SH-168 → `v1.7.3` 已交付（红/绿、ASan、seed/门禁证据见 Issue 条目）；TEST-35 原定 12-14 复现，已提前于 12-12 交付（见 2026-12-12 续三）。
> 2026-12-11 进展（续）：W1 SEC-1 SH-164 → `v1.7.4` 已交付（恶意文件名红证、C 字符串转义、seed/security/goldens 证据见 Issue 条目）。
> 2026-12-11 进展（续二）：W1 SEC-2 SH-157 → `v1.7.5` 已交付（symlink/FIFO/目录/隐藏/额外文件红证，`seed-files.sh` 统一三入口，显式 manifest 清单编译；证据见 Issue 条目）。
> 2026-12-11 进展（续三）：W1 SEC-3 SH-175 → `v1.7.6` 已交付（拆分树红证、`sha256v2:` 框架化、`ct migrate` 显式迁移、空/重复/超大记录负例；证据见 Issue 条目）。
> 2026-12-11 进展（续四）：W2 SEC-5 SH-158 → `v1.7.7` 已交付（`# include`/宏注入/裸原型/隐式调用 SEC-20 红证、指令规范化与 strict allow-list、seed/check-all 证据见 Issue 条目）。
> 2026-12-12 进展：W2 SEC-6 SH-169 → `v1.7.8` 已交付（超长基名 `compile_unit -1` 红证：compile 分支 SIGSEGV 139、`-o` 23→4096 并被截断；`ct check` 报 `cannot write '(null)'`；`rc < 0` 直接失败、诊断非空、不进入 emit 的绿证与 seed/check-all 证据见 Issue 条目）。
> 2026-12-12 进展（续三）：TEST-35 提前于 12-12 复现并交付 `v1.7.11`（标量复合实参不再误清 owning 局部 AutoDrop 行；红证 `1a1589f76`、实现 `9d9d7665c`；证据见 Issue 条目；`?` owning payload over-retain 另行立项）。
> 2026-12-12 进展（续二）：W2 SEC-8 SH-176 → `v1.7.10` 已交付（默认 build 校验 store/lock 摘要、`--locked` 校验实际 `dir` 树、活目录 `--allow-dev-override`、verify 跟随 build 的 `-I`；红/绿与 `check-all: OK (10 hard gates)` 证据见 Issue 条目）。
> 2026-12-12 进展（续）：W2 SEC-7 CI-20 → `v1.7.9` 已交付（两个主 job 显式跑七门并打印退出码、Python>=3.7/缺脚本不 skip、g7 seed 锁；红/绿与 `ci-gates: OK (7/7)` 证据见 Issue 条目）。

## W2 · P1 内存/边界（12-15～12-19）

## 2 每项验收

| ID | Issue | 目标 | 日期 |
| --- | --- | --- | --- |
| SEC-4 | [SH-168](../../issues/selfhost/sh168-parse-pat-arg-heap-oob.md) | parser 堆越界 | 12-15～16 |
| SEC-5 | [SH-158](../../issues/selfhost/sh158-c-boundary-whitespace-bypass.md) | strict C 边界绕过 | 12-16～17 |
| SEC-6 | [SH-169](../../issues/selfhost/sh169-driver-negative-rc.md) | Driver `-1` 进 emit | 12-17～18 |
| SEC-7 | [CI-20](../../issues/ci/ci-20-run-all-gates-in-ci.md) | CI 跑 g1/g2/g4/g5/g6/g7/g9 | 12-12 已交付 |
| SEC-8 | [SH-176](../../issues/selfhost/sh176-pkg-build-verify.md) | build/`dir` 校验 | 12-18～19 |

## W3 · P1 供应链/ABI（12-20～12-26）

| ID | Issue | 目标 | 日期 |
| --- | --- | --- | --- |
| SEC-9 | [CI-22](../../issues/ci/ci-22-release-pipeline.md) | release 流程 | 12-20～21 |
| SEC-10 | [CI-23](../../issues/ci/ci-23-installer-seed-manifest.md) | installer/seed manifest | 12-21～22 |
| SEC-11 | [SH-161](../../issues/selfhost/sh161-lib-abi-surface-leak.md) | `--lib` ABI 泄漏 | 12-22～23 |
| SEC-12 | [SH-167](../../issues/selfhost/sh167-mct-macro-abi-hash.md) | `.m.ct` 宏/ABI_HASH | 12-23～24 |
| SEC-13 | [SH-165](../../issues/selfhost/sh165-runtime-format-string.md) | 运行时格式串 | 12-24 |
| SEC-14 | [SH-166](../../issues/selfhost/sh166-charstr-capacity-oob.md) | CharStr 容量 | 12-24～25 |

## W4 · P1 并发/DoS/门禁（12-27～12-31）

| ID | Issue | 目标 | 日期 |
| --- | --- | --- | --- |
| SEC-15 | [SH-153](../../issues/selfhost/sh153-str-live-data-race.md) | `ct_str_live` race | 12-27 |
| SEC-16 | [SH-170](../../issues/selfhost/sh170-tir-recursion-depth.md) | TIR 递归栈 | 12-27～28 |
| SEC-17 | [SH-171](../../issues/selfhost/sh171-typeinfer-chain-dos.md) | TypeInfer DoS | 12-28～29 |
| SEC-18 | [SH-159](../../issues/selfhost/sh159-baseline-write-integrity.md) | baseline 写入 | 12-29～30 |
| SEC-19 | [SH-160](../../issues/selfhost/sh160-scanner-blind-spots.md) | scanner 盲区 | 12-30～31 |
| SEC-20 | [SH-162](../../issues/selfhost/sh162-gate-fail-open.md) | fail-open | 12-31 |
| SEC-21 | [TEST-35](../../issues/testing/test35-result-release-asymmetry.md) | Result release 复现 | ✅ 12-12 `v1.7.11` |

## 后续

| 项 | 日期 |
| --- | --- |
| B0/A0 基线 | **GATE-SEC 绿后**；暂定 2027-01-05～07 |
| B1/A1 | 2027-01-12～16（顺延） |
| B2/A2 | 01-19～23 |
| B3/A3 | 01-26～30 |
| MEM-OWN M0/M1 | 12-15～24（文档/小修可并行） |
| MEM-OWN M2–M6 | 见 [MEM-OWN](memory-model-roadmap.md)，暂不排死 |

## 规则

- P0 未修完，不冻结新 baseline；
- 不把多个 P1 合成一个 PATCH；
- 不手改 bootstrap；
- 不靠放宽门禁过关；
- 任何延期，后续整体顺延。
