# REF-3 · OO 单元化维护工作流

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3`（无 phase 号、不占 MINOR、不 bump） |
| 状态 | **规划中（未开工）**；O0 设计/基线可并行 `v1.3.6`；O0 签字后才开 O1，且 O1 不早于 `v1.4.0` 收口 |
| 性质 | selfhost 结构重构；不新增语言特性、不改 C ABI/诊断/用户可见行为 |
| 依据 | [OO 单元评审 2026-12-07](../reviews/2026-12-07-oo-unit-decomposition-review.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) |
| 前置 | REF-2 已完成（v1.3.4）；当前版本 1.3.5；O1 让路 `v1.4.0` |
| 完成判据 | 样板对象化 + 600 行 trait 复核 + 自由函数门槛 + 全量 DoD |

## 1 范围

把“文件级拆分”推进到对象化：

- 空壳 `int unused` → 有状态对象，或显式 static-only 命名空间；
- 自由函数宿主 → 对象方法 / 窄 trait / 显式协作者；
- 过宽 trait/宿主 → 子对象；
- 全局 `g_*` → 对象字段/注入；
- 先低风险样板，后核心高耦合。

## 2 排期（建议）

| 阶段 | 内容 | 前置 | 验收 |
| --- | --- | --- | --- |
| O0 | 设计/基线：重扫 32/16；列 >600 行 trait；冻结样板对象边界；`free_fn_check` 规格 | 无 | 审计表 + ARCH 设计；不改代码 |
| O1 | `PkgInstall` → `Installer` / `GitFetcher` / `InstallPlanner` | O0 | 对象有状态/不变量；396 行 fetch 拆步骤；C ABI 薄壳不变 |
| O2 | `RuntimeAmalgam` → `AmalgamWriter` | O1 | 空壳收进对象；逐字节 |
| O3 | `EmitEntry` / `EmitDecl` / `EmitShell` → writer 对象 | O2 | 空壳/`g_plan` 清除；逐字节 |
| O4 | `TBuilder` → 对象方法 + 子 builder | O3 | `tb_*` 自由函数族清零或薄适配 |
| O5 | `Expr` / `Parser` / `Stmt` 子对象 | O4 | 对象边界 + 窄 trait；行为不变 |
| O6 | `EmitWriters` / `Module` | O5 | 递归簇收敛；cycle 0；逐字节 |

每阶段独立提交、独立回退；不按行数硬切，按对象/状态/协作者拆。

## 3 障碍

| # | 障碍 | 处理 |
| --- | --- | --- |
| B1 | 具体对象设计未定 | O0 先 ARCH 设计，未签不开 O1 |
| B2 | 600 行 trait 只有规则、无检查 | 先做扫描/审计，后决定是否入门禁 |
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
