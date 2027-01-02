# REF-3 · OO 单元化维护工作流

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3`（无 phase 号、不占 MINOR、不 bump） |
| 状态 | **O0–O6 已交付；O5b / O6 S3 / SH-137 收口完成（2026-12-09）**（[O2 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o2-report.md) · [O3 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o3-report.md) · [O4 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o4-report.md) · [O5 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5-report.md) · [O6 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o6-report.md) · [O5b/S3 收口报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5b-o6s3-report.md)） |
| 性质 | selfhost 结构重构；不新增语言特性、不改 C ABI/诊断/用户可见行为 |
| 类型级后续 | **REF-3b**：[类型级 OO 契约与门禁](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3b-type-level-oo.md)（2026-12-09）。O0–O6 只证明 unit 级；类型级仍见 [2026-12-09 审计](../reviews/2026-12-09-selfhost-type-oo-audit.md) 的 22 个行为类型/406 自由实例/14 工厂。SH-137 的 verified 不再代表类型级完成。 |
| unit 级后续（O7） | **REF-3c**：[unit 级自由函数收口](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md)。REF-3 到 O6 为止，剩余 95 个基线单元 / 1,425 条未标自由函数由 REF-3c 的 O7.0–O7.11 承接；2026-12-10 审计判定不可直接开工（[阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md)）。 |
| 依据 | [OO 单元评审 2026-12-07](../reviews/2026-12-07-oo-unit-decomposition-review.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) · [O0-a 审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) · [O0-b 设计](ref3-o0-b-pkginstall-design.md) |
| 前置 | REF-2 已完成（v1.3.4）；当前版本 1.3.7；O1 需 O0 签字 |
| 完成判据 | 样板对象化 + 600 行 trait 复核 + 自由函数门槛 + 全量 DoD |

## 1 范围

把“文件级拆分”推进到对象化：

- 空壳 `int unused` → 有状态对象，或显式 static-only 命名空间；
- 自由函数宿主 → 对象方法 / 窄 trait / 显式协作者；
- 过宽 trait/宿主 → 子对象；
- 全局 `g_*` → 对象字段/注入；
- 先低风险样板，后核心高耦合。

> 源码队列见 [selfhost 单写者队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md)。

## 2 排期（2026-12-08 起）

| 阶段 | 日期 | 交付 | 负责 | 验收 |
| --- | --- | --- | --- | --- |
| O0-a | 2026-12-08 | 重扫基线：>1000 / >2000 文件、>600 行 trait、自由函数家族、`g_*`、import cycle；输出 [审计](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) | ARCH/REQ | **已交付**：每项有命令/计数/`file:line`；未改代码 |
| O0-b | 2026-12-08 | `PkgInstall` 对象边界设计：[设计](ref3-o0-b-pkginstall-design.md)；含 `free_fn_check` 规格 | ARCH | **已交付，待 O0-c 签收**；已回答“为什么不是文件切分” |
| O0-c | 2026-12-08 | O0 评审与签字：确认 O1 范围（Q1–Q5）、回退边界、验收；确认 600 行 trait 与自由函数例外表 | REV/EDITOR | **已签**（O1 基线 `7a65e7797`） |
| O1 | O0-c 后 | `PkgInstall` 对象化样板（M0–M5，见设计 §5） | DEV | **已交付**：[O1 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o1-report.md) |
| O2 | 2026-12-08 | `RuntimeAmalgam` → `AmalgamWriter`；裁剪侧 `ct_AmalgamTrim`；逐字节 | DEV | **已交付**：[O2 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o2-report.md) |

**O0 不改代码、不 bump、不打 tag。** O1 的开工条件是 O0-c 签字，不是日期自动到期；O0-a/O0-b 的交付不等于 O0 签字。

### 2.1 O1–O6 条件排期（provisional）

> **性质：条件排期，不是冻结承诺。** O0-c 签字后 48 小时内复核一次；
> 若 O0 暴露出新的对象边界/环，日期顺延，不以日期倒逼设计。

| 阶段 | 目标窗口 | 工作日 | 交付/闸门 |
| --- | --- | --- | --- |
| O1 | 2026-12-22 ～ 12-29 | 5 | `PkgInstall` → `Installer`/`GitFetcher`/`InstallPlanner`；C ABI 薄壳不变；**让路 v1.4.0** |
| O2 | 2026-12-08 | 3 | `RuntimeAmalgam` → `AmalgamWriter`；逐字节；**已交付**：[O2 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o2-report.md) |
| O3 | 2026-12-23 ～ 12-31 | 7 | `EmitEntry`/`EmitDecl`/`EmitShell` → writer 对象；清 `g_plan`。**M0–M4 已交付**（`g_plan` 0、`ShellWriter`/`DeclWriter`/`EntryWriter`；自由函数 46→0、57 处 `Emitter *` 入口对象化）：[报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o3-report.md) |
| O4 | 2027-01-04 ～ 01-08 | 5 | `TBuilder` → 对象方法 + 子 builder；`tb_*` 清零/薄适配。**已交付**（`ct_TbState` + 4 个子 builder；`tb_*` 58→0、自由函数只剩 5 个 `ct_tir_*` ABI 入口）：[报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o4-report.md) |
| O5 | 2027-01-11 ～ 01-22 | 10 | `Expr`/`Parser`/`Stmt` 子对象；O5 内再拆 3 片。**已交付**（16 个子对象、29 个窄 trait；自由函数 226→52）：[报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5-report.md)；O5b 已收口（4 个 facade → 17 个窄 trait、15 个空壳对象化）：[收口报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5b-o6s3-report.md) |
| O6 | 2027-01-25 ～ 02-05 | 10 | `EmitWriters`/`Module`；O6 内再拆 2 片。**S1/S2/S3 已交付**（19 个 `ct_Emit*` + `EmitBuf`；9 个 `ct_Module*`、6 个 `g_*` 清除；自由函数 180→36 / 74→17；S3：`LModulePlanOps` 21 方法 + 262 调用点注入）：[报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o6-report.md) · [S3 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5b-o6s3-report.md) |

**顺序约束：**

- O1 只等 O0-c，不等其他阶段；
- O2 在 O1 收口后开始；
- O3 在 O2 后；
- O4 在 O3 后；
- O5、O6 各再拆片，片间可独立回退，但同一文件仍单写者；
- 任何阶段不得以“日期到了”作为开工依据，必须有上一阶段收口证据。

**不并行 code 的理由：** O1–O6 都改 `selfhost/ct-ast`，并行会撞同一批单元/夹具；
O0 设计可与 O1 准备并行，但 O1 之后按阶段串行。


## 3 障碍

| # | 障碍 | 处理 |
| --- | --- | --- |
| B1 | 具体对象设计未定 | O0-b 先出 `PkgInstall` 边界，O0-c 签字后才开 O1 |
| B2 | 600 行 trait 只有规则、无检查 | O0-a 先扫描/审计，O0-c 决定是否入门禁 |
| B3 | 自由函数判定会误伤纯函数/C ABI | 例外表 + `ct-free: pure/factory/ffi/entry/test` 标记 |
| B4 | 递归簇会形成 import cycle | 先画协作者图；`WriterContext`/`ParseEnv` 收敛 |
| B5 | `g_plan` 仍可能复发 | 对象字段/注入；禁止新增文件级全局 |
| B6 | static-only `Comparison<T> {}` 与空壳的边界 | 只在无状态静态命名空间允许，写 `no-state` 理由 |
| B7 | 改动范围大、golden/seed 漂移 | 一样板一提交；逐字节/seed 两轮 |

## 4 不做什么

- 不在 REF-3 中做新语言特性；`min(a,b,c)` 属于 [REQ-VARARG-SLICE-1](requirements-pool.md)；
- 不按 600/1000 行直接切文件；
- 不改用户语法、ABI、诊断；
- 不 bump 版本、不打 tag。

## 5 O0 交付证据（2026-12-08）

| 项 | 证据 | 关键计数 |
| --- | --- | --- |
| O0-a | [ref3-o0-audit.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o0-audit.md) + [g_* 全表](ref3-o0-audit-globals.tsv) | `>1000` 31、`>2000` 15、`>600` impl 8、自由函数 2,530 / 方法 365、`g_*` 112 处（109 名）、cycle 0、空壳 75 |
| O0-b | [ref3-o0-b-pkginstall-design.md](ref3-o0-b-pkginstall-design.md) | `Installer`/`GitFetcher`/`InstallPlanner` 的状态、不变量、协作者、接口；M0–M5；`free_fn_check` 五类例外表 |
| O2 | [ref3-o2-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o2-report.md) + [设计](ref3-o2-amalgam-design.md) | `AmalgamWriter`/`ct_AmalgamTrim` 对象；自由函数 73→29；12 产物 sha256、33 goldens、seed 两轮 |
| O3 | [ref3-o3-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o3-report.md) + [设计](ref3-o3-emit-design.md) | `g_plan` 2→0；`ShellWriter`/`DeclWriter`/`EntryWriter` + `WriterContext`；shell/decl 自由函数 46→0、entry 规划函数 69 方法化；12 产物 sha256、诊断逐字 |
| O4 | [ref3-o4-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o4-report.md) | `ct_TbState` 持状态 + 4 个子 builder；`tb_*` 58→0，自由函数只剩 5 个 `ct_tir_*`；10 个窄 trait，impl ≤600 行；12 产物 sha256、诊断逐字、import 0 环 |
| O5 | [ref3-o5-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5-report.md) | Expr 6 / Parser 5 / Stmt 5 个子对象，29 个窄 trait；自由函数 226→52（定义口径 226→43）；新增 `ct_*Slices`；12 产物 sha256、诊断逐字、seed 两轮、import 0 环 |
| O6 S1/S2 | [ref3-o6-report.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o6-report.md) | S1：19 个 `ct_Emit*` writer 子对象 + `EmitBuf`，自由函数 180→36，`g_oc_bypass_node` 归对象；S2：9 个 `ct_Module*` 子对象、自由函数 74→17、6 个 `g_*` 清除（`g_module_legacy_*`/`g_pkgroot_*`/`g_units`）；12 产物 sha256、诊断逐字、seed 两轮、import 0 环 |
| SH-137 | [O0-a 重扫证据](../../issues/selfhost/sh137-oo-unitization.md) | 32/16 旧计数已更正为 31/15；`g_plan` 双位置；**2026-12-09 收口**：600 行表 0、`free_fn_check` 落库、cycle 0：[收口报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3-o5b-o6s3-report.md) |

**O0-a 的结论**：文件级计数与 2026-12-07 评审持平（31/15），600 行 `impl` 8 条全在 `grammar`；结构债的主体是自由函数（87.4%）、`g_*` 112 处与空壳 75 个，行数规则抓不到。

**O0-b 的结论**：`PkgInstall` 应按状态所有权拆成 3 个对象，而不是按 1,620 行切文件；文件切分已被 `SH-126 B1` 证伪（7 个单元后仍有 10 个自由函数与 396 行单函数）。

## 6 O1 开工前提（未签不启）

- O0-c 对设计 §7 的 Q1–Q5 给出签字；
- Q1 决定 O1 是 M0–M4 一次收口，还是先 M0–M2；
- M0 的红证必须在实现前提交（T-7），O1 的验收命令见设计 §5；
- 600 行 trait 的例外表与 `free_fn_check` 的类别判定由 O0-c 定，不由 ARCH 代签。

## 7 O7 承接（REF-3c，2026-12-10）

REF-3 的阶段表到 O6 结束，**O6 之后没有 O7**——这是 [REF-3c](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref3c-free-function-closeout.md) 存在的原因，不是 REF-3 的遗漏。

- 承接范围：`tools/gates/ct-free-baseline.tsv` 的 95 个基线单元、1,425 条未标自由函数 → `0 legacy`；另有 33 条 `pure` 中的 23 条（位于 `AmalgamWriter`/`Module`/`EmitWriters` 三个 tagged-only 单元）由 O7.11 收口，共同构成 `pure=0`；
- 承接方式：O7.0（前置）→ O7.1–O7.10（按 subsystem 串行）→ O7.11（`AmalgamWriter`/`Module`/`EmitWriters` 的 `pure`）；
- 开工判定：2026-12-10 审计判定不可直接开工，O7.1/O7.4/O7.5/O7.6/O7.7 需先裁定（[阻塞审计](../reviews/2026-12-10-ref3c-blocker-audit.md) §0/§8/§9）；
- 边界：REF-3 的 O0–O6 证据不回改、不并表；REF-3c 不 bump、不打 tag、不改 C ABI。

