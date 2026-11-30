# LANG-41 · 实参位表达式临时 owner 调用后释放（D34-8 档1）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 调用发射：`EmitExpr` AST 路径 + `Lower` LIR 清理边） |
| 定性 | 内存债（D34-8 剩余面 (f)：实参位临时 owner 无人释放，默认形态即泄漏） |
| 严重度 | **High**（`take(s.concat(…))` 每调一次漏一块，verdict J-2 实测 1000 调 `live=1000`；且是 REQ-STRVIEW 分配方向与 `f(s.concat(t))` 易用性的共同钥匙） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29`；探针实测于安装版 `ct v1.2.0` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」；实测探针 `/private/tmp/d348_probe/t1.ct` |
| 依据 | [D34-8 评估报告 §2](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)（技术路线）、§3 档1（判据草样）、§1(f)（实测复现）；`battle/string-cast-1/verdict.md:11` J-2；spec:682-683「漏放优于错放」 |
| 状态 | open |
| 进度 | REQ 已立案（2026-11-30），路线已由 ARCH 评估（评估报告即签名基础）；待 DEV |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-C**（与 LANG-42 同批）；评估报告 §4 的「v1.3」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | **同批硬约束 [LANG-42](lang-42-view-return-release-order.md)**；[REQ-AUTODROP](../../docs/planning/requirements-pool.md)；D34-8（[v0-PH-34 卡](../../docs/phases/v0-PH-34/card.md)）；[LANG-40](lang-40-string-str-implicit-view.md)（分配方向后续） |

## 1 问题

评估报告 §1(f)：实参是表达式临时量时，生成 C 直接把 refs=1 的结果按值传参；callee 的
`retain/release` 只管自己副本，**调用方的临时量无人释放**。实测 `take(s.concat("!".as_str()))`
×3 后 `live=4→3`；verdict J-2 实验 1000 次调用 `live=1000`。全仓无该形态夹具
（`test/ast/lang38_concat.sh:30-49` 全部绑命名局部并手工 release）——夹具盲区，修复必须补夹具。

红证探针源（原 `/private/tmp/d348_probe/t1.ct`，2026-11-30 实测 `live=4→3`；DEV 收进夹具时以本段为准）：

```ct
void take(String s)
{
    printf("take len=%d\n", s.len());
}

int main(void)
{
    String s = "hello".to_string();
    int i;
    for (i = 0; i < 3; i++) {
        take(s.concat("!".as_str()));
    }
    printf("after temps live=%d\n", ct_str_live_count());
    s.release();
    printf("end live=%d\n", ct_str_live_count());
    return 0;
}
```

## 2 方案 / 路线（引用评估报告 §2，不重复正文）

技术路线以 [D34-8 评估报告 §2](../../docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

- 发射调用时，对「形参按值 owning（`String`/`U16String`/ADT）且实参是表达式临时量」的槽位，
  复用 outconv 的语句表达式形状（`backend/emit/EmitExpr.h.ct:1103-1135`，LANG-26 先例）；
  `backend/emit/EmitterTry.h.ct:102-107`（`try_release_payload`）是同形状的第二先例；
- 临时量物化进 `__ct_tmpN`（hoist 机制现成：`backend/emit/EmitHoist.h.ct:264-273`），调用后追加 `release`；
- 「是否临时量」在前端实参走查处判定，可复用 `frontend/parse/Expr.h.ct:5609-5619` 的 `lit_coerce` 同一遍历；
- 改动面：`EmitExpr`（调用发射）+ `Lower`（LIR 同构边，两路字节一致是硬约束）+
  `Verifier` V5 临时量纪律（`backend/verify/Verifier.h.ct:561`）+ 夹具；约 **100–180 行，规模 M**；
- 语义依据：按值形参 callee 入口已 `retain`（spec:3297-3298），caller 释放自己的临时量副本
  天然安全，不需要新借用分析（审计 2026-11-30 实测复核：生成 C 入口 `String_retain(&s)`、
  出口 `String_release(&s)` 均在）；
- **与 LANG-40 同区排序**：本卡（B-C）与 LANG-40（B-B）同触碰 `frontend/parse/Expr.h.ct`
  实参走查区，必须 B-B 合入后以新树为基开工；
- 风险口径（评估 §3 档1）：错放风险**低**——只处理「纯表达式临时量」，命名变量/字段/全局
  实参一律不动即零误伤；漏放=现状泄漏；「漏放优于错放」（spec:682-683）。

## 3 判据（评估报告 §3 档1 草样 + 同批硬约束）

| # | 判据 |
| --- | --- |
| J1 | 夹具循环 `take(s.concat("!".as_str()))` ×N，`ct_str_live_count()` 循环后回基线（修复前随 N 线性增长，即红证；本次探针即判据原型） |
| J2 | 零误伤：命名变量 / 字段 / 全局实参三种负例夹具的生成 C 逐字节不变，无二次 `release`、无 abort |
| J3 | ASan 绿：`check-sanitizers` 无报告（错放=UAF，为本卡主风险面） |
| J4 | AST 路径与 LIR 路径生成 C 逐字节一致（同夹具同输入两路同形） |
| J5 | **与 LANG-42 同批**：两卡判据在同一棵树上全绿后，批内重 bless goldens + seed 两轮过 `check-all`；p85/p88/bootstrap 与 D1 dist 留 v1.2 最终树统一（评估 §3 档2 行：档1 单独落地则泄漏变悬垂） |
| J6 | 全门禁：`check-all`、`check-ast` + fixpoint、`check-seed` 两轮、goldens、`check-docs`、`g1`/`g6`/`g8` |

## 4 顺序（v1.2 窗口，批次 B-C）

1. DEV 红证：把 §1 探针收进夹具（如 `test/ast/lang41_arg_temp.sh`），先红后绿
   （AGENTS 6.6 T-7，红证带 `baseline: <sha>` 与原始输出）；
2. DEV 实施：路线见 §2（100–180 行）；
3. 与 [LANG-42](lang-42-view-return-release-order.md) 落在同一棵树，批内重 bless goldens + seed 两轮过 `check-all`；p85/p88/bootstrap 重钉与 D1 dist 留 v1.2 最终树；
4. REV 复核 J1–J6 → EDITOR 签收（非作者席位）。

> **同批硬约束**：本卡与 LANG-42 必须同批交付（评估 §3 档2 行：档2 错放=直接 UAF，
> 必须与档1 同批评审；否则档1 落地后「返回借用视图」函数的现状泄漏变悬垂）。

## 5 签收（留空）

> 待 REV 复核通过后由 EDITOR（非作者席位）填写；立案时本节为空。
