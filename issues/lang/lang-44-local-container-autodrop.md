# LANG-44 · 局部 `Vec`/`Map`/`Box` 句柄作用域自动释放（D34-8 档4）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 清理边：局部容器/Box 句柄登记与出口释放） |
| 定性 | 内存债（D34-8 剩余面 (c) 残余：容器字段级联已做（LANG-27），**局部**句柄仍须显式 `release()`） |
| 严重度 | **Medium**（显式 `release()` 已是文档化惯用法、独立价值中等；错放表现为 abort 而非静默 UAF） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(c) 残余、§3 档4](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；`Lower.h.ct:2393-2396`（「Container/Box value … `release()` 是源里的显式调用」）；spec:2676-2677（容器二次 `release` 是 abort）、spec:682-683（漏放优于错放） |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30），路线已由 ARCH 评估（评估报告即签名基础）；待 DEV |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-D**（与 LANG-43 同批）；评估报告 §4 的「v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-43](lang-43-option-result-payload-autodrop.md)（同批 B-D）；[LANG-41](lang-41-arg-temp-owner-release.md)/[LANG-42](lang-42-view-return-release-order.md)（临时量-逃逸基础设施先行）；[LANG-27](lang-27-container-cascade.md)（字段级联先例）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |

## 1 问题

评估报告 §1(c) 残余：容器**字段级联**已随 LANG-27 落地，但**局部** `Vec`/`Map`/`Box`
句柄仍不自动释放——`Lower.h.ct:2393-2396` 写明其 `release()` 是源里的显式调用；块尾不释放句柄，
元素若绑了 owning 载荷还会连带泄漏。容器二次 `release` 是 `abort`（spec:2676-2677），
修复必须精确区分「块尾仍持有」与「已转手」。

## 2 方案 / 路线（引用评估报告 §3 档4，不重复正文）

技术路线以 [D34-8 评估报告 §3 档4](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

- 复用档1 的清理边基础设施（`frontend/parse/StmtDefer.h.ct:51` `autodrop_append`、
  `backend/lir/Lower.h.ct:2319` `lw_tail_cleanups`），把局部容器/Box 句柄登记进作用域出口；
- 转手判定（赋字段 / 按值传出 / 逃逸出返回值）：评估 §3 档4 口径——转手逃逸判定复杂，
  **先按「保守不释放」漏放兜底**（spec:682-683 漏放优于错放）；
- 风险口径（评估 §3 档4）：中；错放表现为 **abort**（响亮，非静默 UAF），J2/J3 夹具为主防线；
- 规模 **M**。

## 3 判据（评估报告 §3 档4 草样）

| # | 判据 |
| --- | --- |
| J1 | `Vec<String> v; v.push(...);` 块尾 `ct_str_live_count()` 回基线（live=0）；`Map` / `Box` 同形夹具 |
| J2 | 句柄转手（赋字段 / 按值传出）后块尾**不重复 release**：无 abort、无二次释放 |
| J3 | 保守兜底：无法静态判定转手的形态（取地址、存全局等）一律不释放——夹具断言「漏放但不崩」（spec:682-683 口径） |
| J4 | LANG-27 既有夹具零回归：`test/ast/295_container_cascade/`、`test/ast/p_lang27_cascade.sh` 全绿且输出不变 |
| J5 | ASan 绿 + 全门禁：`check-all`、`check-ast` + fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-D）

1. DEV 红证：live 计数 + 转手负例收进夹具（如 `test/ast/lang44_local_container.sh`），先红后绿（T-7）；
2. DEV 实施：局部句柄登记进清理边 + 转手保守兜底；
3. 与 LANG-43 同批（B-D）：批内重 bless goldens + seed 两轮过 `check-all`；p85/p88/bootstrap 与 D1 dist 留 v1.2 最终树统一；
4. REV 复核 J1–J5 → EDITOR 签收（非作者席位）。

## 5 签收（留空）

> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
