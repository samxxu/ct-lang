# LANG-43 · Option/Result 值载荷自动释放（D34-8 档3）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core`（`Option.h.ct` / `Result.h.ct`）+ backend（泛型实例化的 Drop 胶着） |
| 定性 | 内存债（D34-8 字面原始面 (e) 残余：`Option.h.ct:13`、`Result.h.ct:13` 的「release 是 no-op（D34-8）」注释 removal） |
| 严重度 | **Medium**（no-op 是文档化推迟而非隐藏错误；D34-8 的字面对象；P36 已评估为 M，不确定性解除） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(e) 残余、§3 档3](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；**[P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)（前置 P0 ✅）**；D34-8（[v0-PH-34 卡](../../docs/phases/v0-PH-34/card.md)「`own` payload 的自动释放推迟到 P36」）；spec:2668 |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30）；**前置 P0（P36）✅ 已评估：规模 M、泛型 Drop 轴已交付、留 v1.2**；待 DEV |
| 负责人 | ARCH（✅ P0）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-D**（与 LANG-44 同批）；评估报告 §4 的「v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-44](lang-44-local-container-autodrop.md)（同批 B-D）；[LANG-41](lang-41-arg-temp-owner-release.md)/[LANG-42](lang-42-view-return-release-order.md)（临时量-逃逸基础设施先行）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |

## 1 问题

评估报告 §1(e)：用户 ADT 载荷胶着已做（LANG-29 S2/B3），**Option/Result 值载荷**未做——
`lib/core/Option.h.ct:13` 与 `lib/core/Result.h.ct:13` 的注释自述「release 是 no-op（D34-8）」；
spec:2668 写明「自动释放与 pattern matching 属后续阶段」。D34-8 的原始推迟理由即
**泛型 Drop 轴（P36）未落地**——**✅ [P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)
（2026-11-30）实测解除：泛型 Drop 轴（PH-36 E36-1/2/4）早已交付，`Option<String>` 的 Drop 胶水体
已在生成并级联（EmitDecl.h.ct:951-1064），真正缺的只是值-local 出口登记
（`lw_own_kind`，Lower.h.ct:2384 经 `lw_spelling_container:2877` 排除 Option_/Result_）。P36 = M。**

## 2 方案 / 路线（引用评估报告 §3 档3，不重复正文）

技术路线以 [D34-8 评估报告 §3 档3](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

- **前置子项 P0 ✅ 已关闭**（2026-11-30 [P36 评估](../../docs/design/2026-11-30-p36-generic-drop-arch-eval.md)）：
  泛型 Drop 轴已交付，路线1（库方法变真 + helpers 门放开 + 两路清理边登记）成立，规模 M——
  **留 v1.2，无需回报所有者裁决**（原「L 以上风险回报裁决」条款未触发）；
- **同批配套（P36 评估 §4 唯一实质风险）**：`unwrap()` 浅拷贝别名——载荷自动释放后，
  `o.unwrap()` 的返回副本必须同批改 `retain`，否则 owner 释放后取值即 UAF；
- 冲突面（评估 §3 档3 风险列）：与 `release()`/`clear()` 的双释放冲突——
  `Option.h.ct:33-34` 已有零载荷守卫；显式 `impl Drop` 宿主不叠加
  （先例：`EmitDecl.h.ct:966`/`:974` 显式 impl 整体关闭胶水体）；
- 规模 **M**（P36 评估 §5，编译器 ~150-200 行 + 夹具）。

## 3 判据（评估报告 §3 档3 草样）

| # | 判据 |
| --- | --- |
| J1 | `Option<String> o = {1, s.to_string()};` 作用域出口载荷自动释放，`ct_str_live_count()` 回基线（live=0 贡献） |
| J2 | `clear()` 后载荷释放**一次**：无二次 `release`、无泄漏 |
| J3 | 显式 `impl Drop` 宿主不叠加（负例夹具：胶水体不写第二份 release，先例口径 `EmitDecl.h.ct:966`/`:974`） |
| J4 | **P0 ✅ 已关闭**（2026-11-30 P36 评估入档，结论 M）；`unwrap()` 同批改 `retain`——负例夹具：`o.unwrap()` 所得值在 owner 作用域出口后仍有效（无 UAF，ASan 绿） |
| J5 | ASan 绿 + 全门禁：`check-all`、`check-ast` + fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-D）

1. ~~ARCH P0 专项~~ ✅ 已关闭（2026-11-30 P36 评估 = M，留 v1.2）；
2. DEV 红证：`Option`/`Result` 载荷 live 探针收进夹具（如 `test/ast/lang43_payload_drop.sh`），先红后绿（T-7）；
3. DEV 实施：载荷 release 语义 + `clear()` 一次性 + 显式 Drop 宿主豁免 + `unwrap()` retain（同批配套）；
4. 与 LANG-44 同批（B-D）统一重钉；REV 复核 J1–J5 → EDITOR 签收（非作者席位）。

## 5 签收（留空）

> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
