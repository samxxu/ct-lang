---
phase-id: v1-PH-9
version-minor: 9
---

# v1-PH-9 — v1.9.0：SH-225 字符串转换 API 对称化（追溯登记卡）

> **状态：✅ 已收口（2026-12-22，`v1.9.0`）。**
> **性质**：**追溯补卡（登记性）**——v1.9.0 的 MINOR bump 于 2026-12-22 由
> [SH-225](../../../issues/selfhost/sh225-string-conversion-symmetry.md) A6 直接完成
> （USER 批准），当时未开 phase 卡；2026-12-26 审计指出该缺口（spec §6.7 V-1 要求
> MINOR 与 `v<M>-PH-<n>` 收口同步；先例 `v1-PH-7`↔`v1.7.0`、`v1-PH-8`↔`v1.8.0`），
> USER 确认后补开本卡完成登记。本卡**不重做任何交付、不改 tag、不改版本、不重发版**；
> 交付证据的单一事实源 = SH-225 卡 A6 段。

- 签收：USER（2026-12-26 追溯批准补卡；原始版本裁定 = 2026-12-22 SH-225 A6「MINOR 发版 `v1.9.0`，收口提交 `32883685e`，tag `v1.9.0`」）

## 0 卡片字段

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-9`（`MINOR = 9` ↔ `v1.9.0`） |
| 目标 | 字符串转换 API 对称化（`Str`/`String` 参数位隐式转换 + API break），按 D-49② 走 MINOR 发版、不占 PATCH（V-2） |
| 范围 | 全部由 [SH-225 卡](../../../issues/selfhost/sh225-string-conversion-symmetry.md)承载；本卡只做**版本-卡登记**，不含实现任务 |
| 交付物 | SH-225 A6 三件套：收口提交 `32883685e` + annotated tag `v1.9.0` + GitHub Release（run `50975045022`，五资产）；附带 seed 重签与 p39 ABI golden 重 pin（D-48①） |
| 退出判据 | 实现侧 = SH-225 卡 A1–A6（本卡不另立）；登记侧 = E9-1（§3） |
| 依赖 | `v1.8.0` 已收口（[v1-PH-8](../v1-PH-8/card.md)） |

## 1 版本对照（替代 §6.2 式收口记录）

- `1.8.1` → `1.9.0`（`MINOR = 9` ↔ `v1-PH-9`，PN-2；PATCH 归零）——bump 实际完成于
  2026-12-22：`CTC_VERSION`、`install.sh`、`README.md`/`README.en.md`/`docs/README.md`、
  `docs/tutorial(.en).md`、`AGENTS.md` 当前版本行、[CHANGELOG](../../../CHANGELOG.md)
  v1.9.0 条目、release 夹具 banner 重 pin（56 处）——全部证据见 SH-225 卡 A6。
- **V-1/V-2 对照**：语言行为新增（参数位隐式转换）+ API break → 不占 PATCH（V-2，
  CHANGELOG 条目已引）；`MINOR = 9` 与 `v1-PH-9` 本地 `n` 一致（V-1，登记侧由本卡补齐）。

## 2 非目标

- 不重发版、不改 tag 指向、不改 CHANGELOG（v1.9.0 条目已存在且正确）；
- 不把 SH-225 的实现细节复制进本卡（单一事实源 = SH-225 卡）；
- **不开先例**：后续 MINOR bump 恢复「先开卡、后收口」顺序；本卡为一次性追溯登记，
  不构成"先 bump 后补卡"的惯例依据。

## 3 登记判据（E9-1）

| # | 断言 | 证据 |
| --- | --- | --- |
| E9-1 | V-1 链闭合：卡片 `version-minor = 9` = [phase-id-ledger](../../planning/phase-id-ledger.md) 版本列 = tag `v1.9.0` = `CTC_VERSION` | 本卡 front-matter + 台账行（migrated）+ SH-225 A6 |
| E9-2 | 台账注记登记追溯性质与日期 | phase-id-ledger `v1-PH-9` 注记行 |
| E9-3 | 派工决议行记录裁定链 | [task-dispatch](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) D-81 |

## 4 开卡记录

- 2026-12-26：审计发现缺口（v1.9.0 无 phase 卡、台账无行）→ USER 批准追溯补卡 →
  REQ 线落卡 + 台账行 + 派工决议行，未触碰任何源码与版本产物。
