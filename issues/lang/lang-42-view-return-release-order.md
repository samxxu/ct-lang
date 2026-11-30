# LANG-42 · 「返回借用视图」函数的释放位次修正（D34-8 档2）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 清理边：每出口 release 注入位次，AST + LIR 两路） |
| 定性 | 内存债（D34-8 剩余面 (g)②：现状 release 在 `return` 之后不可达=泄漏；档1 落地后同位次成悬垂风险） |
| 严重度 | **High**（触碰每出口；错放=直接 UAF——视图指向已释放 owner） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(g)②、§3 档2](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md):178-181（同事实记录）；spec:3279-3285（视图逃逸 lint 口径） |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30），路线已由 ARCH 评估（评估报告即签名基础）；待 DEV |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-C**（与 LANG-41 同批硬约束）；评估报告 §4 的「v1.3 后段～v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | **同批硬约束 [LANG-41](lang-41-arg-temp-owner-release.md)**；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)（探针扩展）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |

## 1 问题

评估报告 §1(g)②：当前 emitter 把「返回借用视图」函数的局部 owner `release` 放在 **`return`
之后**——不可达。现状表现为**泄漏而非 UAF**（SH-106 卡 :178-181 同记录）；一旦
[LANG-41](lang-41-arg-temp-owner-release.md)（档1）开始释放临时量，逃逸面即从「泄漏」
变「悬垂」，故释放位次修正必须与档1 同批（评估 §1(g) 行末结论）。

## 2 方案 / 路线（引用评估报告 §3 档2，不重复正文）

技术路线以 [D34-8 评估报告 §3 档2](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

- 位次修正：owner 的 `release` 放在 **`__ct_retN` 写入之后、临时量物化之前**；
- 把 SH-106 探针扩一条（档2 判据草样的夹具基础）；
- 触碰每出口 → **golden 全量重钉**，规模 **L**；
- 范围外：(g)① 跨过程逃逸 lint 不在本卡（REQ-MEM-2 已排 v1-PH-2 S7 检查器线，v1.3 搭车，
  见评估 §4 末行）。

## 3 判据（评估报告 §3 档2 草样）

| # | 判据 |
| --- | --- |
| J1 | 位次断言：「返回借用视图」夹具的生成 C 中，owner `release` 位于 `__ct_retN` 写入**之后**、临时量物化**之前**（可机械 grep 的次序断言） |
| J2 | ASan 无 UAF：返回视图在调用方可用，`check-sanitizers` 无报告（错放=直接 UAF，为本卡主风险面） |
| J3 | golden 全量重钉：`check-goldens-ast` 25/25 重 bless + `check-ast` fixpoint 0 failed |
| J4 | SH-106 既有夹具 `test/ast/p106_str_escape` 28/28 零回归（lint 行为不变，只改位次） |
| J5 | **与 LANG-41 同批**：两卡判据在同一棵最终树上全绿后才统一重钉（评估 §3 档2 行：必须与档1 同批或后于 SH-106 lint 覆盖面复核） |
| J6 | 全门禁：`check-all`、`check-seed` 两轮、goldens、`check-warnings`、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-C）

1. DEV 红证：SH-106 探针扩展（断言现状位次：release 在 return 后不可达），先红；
2. DEV 实施：位次修正（触碰每出口，AST/LIR 两路同形）；
3. golden 全量重 bless + seed 两轮（在 B-C 批内一次完成并过 `check-all`；p85/p88/bootstrap 与 D1 dist 留 v1.2 最终树）；
4. REV 复核 J1–J6（含 SH-106 lint 覆盖面复核）→ EDITOR 签收（非作者席位）。

> **同批硬约束**：本卡与 [LANG-41](lang-41-arg-temp-owner-release.md) 必须落在同一棵最终树
> 上再重钉 pin、再出 dist；分两批交付会让档1 的泄漏直接变悬垂（评估 §3 档2 行）。

## 5 签收（留空）

> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
