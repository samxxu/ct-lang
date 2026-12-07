# REF-3 · OO 单元化维护工作流

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3`（无 phase 号、不占 MINOR、不 bump） |
| 状态 | **O0 已排期（2026-12-08～2026-12-10）**；O0 签字后才开 O1；O1 在 O0 后 |
| 性质 | selfhost 结构重构；不新增语言特性、不改 C ABI/诊断/用户可见行为 |
| 依据 | [OO 单元评审 2026-12-07](../reviews/2026-12-07-oo-unit-decomposition-review.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) |
| 前置 | REF-2 已完成（v1.3.4）；当前版本 1.3.7；O1 需 O0 签字 |
| 完成判据 | 样板对象化 + 600 行 trait 复核 + 自由函数门槛 + 全量 DoD |

## 1 范围

把“文件级拆分”推进到对象化：

- 空壳 `int unused` → 有状态对象，或显式 static-only 命名空间；
- 自由函数宿主 → 对象方法 / 窄 trait / 显式协作者；
- 过宽 trait/宿主 → 子对象；
- 全局 `g_*` → 对象字段/注入；
- 先低风险样板，后核心高耦合。

## 2 排期（2026-12-08 起）

| 阶段 | 日期 | 交付 | 负责 | 验收 |
| --- | --- | --- | --- | --- |
| O0-a | 2026-12-08 | 重扫基线：>1000 / >2000 文件、>600 行 trait、自由函数家族、`g_*`、import cycle；输出 `ref3-o0-audit.md` | ARCH/REQ | 每项有 `file:line`/计数/命令；不改代码 |
| O0-b | 2026-12-09 | `PkgInstall` 对象边界设计：`Installer` / `GitFetcher` / `InstallPlanner` 的状态、不变量、协作者、接口；`free_fn_check` 规格 | ARCH | 设计签收；能回答“为什么不是文件切分” |
| O0-c | 2026-12-10 | O0 评审与签字：确认 O1 范围、回退边界、验收；确认 600 行 trait 与自由函数例外表 | REV/EDITOR | O0 签字；未签不得开 O1 |
| O1 | O0 后 | `PkgInstall` 对象化样板 | DEV | 对象有状态/不变量；C ABI 薄壳不变；逐字节 |

**O0 不改代码、不 bump、不打 tag。** O1 的开工条件是 O0-c 签字，不是日期自动到期。

### 2.1 O1–O6 条件排期（provisional）

> **性质：条件排期，不是冻结承诺。** O0-c 签字后 48 小时内复核一次；
> 若 O0 暴露出新的对象边界/环，日期顺延，不以日期倒逼设计。

| 阶段 | 目标窗口 | 工作日 | 交付/闸门 |
| --- | --- | --- | --- |
| O1 | 2026-12-11 ～ 12-17 | 5 | `PkgInstall` → `Installer`/`GitFetcher`/`InstallPlanner`；C ABI 薄壳不变 |
| O2 | 2026-12-18 ～ 12-22 | 3 | `RuntimeAmalgam` → `AmalgamWriter`；逐字节 |
| O3 | 2026-12-23 ～ 12-31 | 7 | `EmitEntry`/`EmitDecl`/`EmitShell` → writer 对象；清 `g_plan` |
| O4 | 2027-01-04 ～ 01-08 | 5 | `TBuilder` → 对象方法 + 子 builder；`tb_*` 清零/薄适配 |
| O5 | 2027-01-11 ～ 01-22 | 10 | `Expr`/`Parser`/`Stmt` 子对象；O5 内再拆 3 片 |
| O6 | 2027-01-25 ～ 02-05 | 10 | `EmitWriters`/`Module`；O6 内再拆 2 片 |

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
