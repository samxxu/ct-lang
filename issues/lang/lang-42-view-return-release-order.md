# LANG-42 · 「返回借用视图」函数的释放位次修正（D34-8 档2）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 清理边：每出口 release 注入位次，AST + LIR 两路） |
| 定性 | 内存债（D34-8 剩余面 (g)②：现状 release 在 `return` 之后不可达=泄漏；档1 落地后同位次成悬垂风险） |
| 严重度 | **High**（触碰每出口；错放=直接 UAF——视图指向已释放 owner） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(g)②、§3 档2](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md):178-181（同事实记录）；spec:3279-3285（视图逃逸 lint 口径） |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → REV 复核 → EDITOR 签收 2026-12-01）；与 LANG-41 同树；证据见下行「处置证据」与 §6 |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-C**（与 LANG-41 同批硬约束）；评估报告 §4 的「v1.3 后段～v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | **同批硬约束 [LANG-41](lang-41-arg-temp-owner-release.md)**；[SH-106](../selfhost/sh106-str-view-escape-no-lint.md)（探针扩展）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |
| 处置证据 | DEV 2026-11-30（分支 `issue/lang4142`；最终链在本分支 `issue/lang4044edit`，HEAD `db7fe50d`）：红 `46c033f5`（父 `ef60683d`）→ 实现 `12fe2e0b` → 同批 seed/pin `ed65cc0e` → 处置 `62574e34`；与源分支逐提交等价（REV [报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §8.3 的 `git range-diff` 全 `=`）。REV 2026-12-01（基线 `6bc5d643`，报告 `db7fe50d`）判 **J1–J6 verified**（§4 / §7）；夹具 `lang42_release_order` 7/7，基线 `ef60683d` 复跑 3 checks / 4 failed；`p106_str_escape: OK (28/28)`、goldens 25/25 不变（无需重 bless）。门禁：`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)`。EDITOR 2026-12-01 签收（非作者，见 §6）。 |

## 1 问题

评估报告 §1(g)②：当前 emitter 把「返回借用视图」函数的局部 owner `release` 放在 **`return`
之后**——不可达。现状表现为**泄漏而非 UAF**（SH-106 卡 :178-181 同记录）；一旦
[LANG-41](lang-41-arg-temp-owner-release.md)（档1）开始释放临时量，逃逸面即从「泄漏」
变「悬垂」，故释放位次修正必须与档1 同批（评估 §1(g) 行末结论）。

## 2 方案 / 路线（引用评估报告 §3 档2，不重复正文）

技术路线以 [D34-8 评估报告 §3 档2](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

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

## 5 DEV 处置（分支 `issue/lang4142`；未 push / 未改版本 / 未打 tag）

### 5.1 实现（AST + LIR 两路同形）

- `backend/emit/EmitExpr.h.ct`：`em_node_ret` 的 `sb_ret_release` 把 owner
  分两类——
  - **视图仍命名的局部 owner**：保持既有泄漏，不提前释放。释放会把 caller
    拿到的视图变成悬垂（`U16String.to_utf8()` 这类「返回新建 buffer 的
    视图」正是该形态；SH-106 口径「漏放优于错放」）。
  - **按值形参**：只释放本帧入口 retain 的引用；caller 自己的引用仍保证
    视图有效，故在 `__ct_sretN` 写入之后、`return` 之前释放。
  - **未被视图命名的 owner**：同一位置释放。原实现把 release 留在
    `return` 之后（不可达）；修复后函数体 / 块尾在该块最后一条顶层语句是
    无条件 `return` 时不再重复打印尾释放。
- `backend/emit/EmitDecl.h.ct`、`EmitShell.h.ct`：`sb_end_body` 增加
  `last` 参数，impl / default / instance 方法体按同一规则跳过已释放的结尾。
- `backend/lir/Lower.h.ct`：return 边的 owner 循环只对「视图命名的局部
  owner」保留，其余（含按值形参）作为 block cleanup 在 `return` 前打印；
  `lw_sb_tail` 对以 `LT_RETURN` 结尾的块不再追加 tail release；
  `sb_param` 记录形参来源。

### 5.2 判据 J1–J6

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | `test/ast/lang42_release_order.sh`：`name_of` / `param_of` 的生成 C 中 `__ct_sretN = ...` 行 < owner `release` 行 < `return __ct_sretN;` 行，且每个 owner 只出现一次；`--ir=off` 与 `--ir=on` 逐字节相同。修复前 `param_of` 的 `s` release 在 `return` 之后，`name_of` 的 `scratch` 出现两次 |
| J2 | ✅ | 同一夹具运行输出 `h w / h / h`（视图在 caller 可用）；ASan/UBSan 无报告；`p80_methods`（`U16Str.to_utf8` 的新建 buffer 视图）恢复绿 |
| J3 | ✅ | `check-goldens-ast.sh` 25/25（本卡改动只删/移死 release，goldens 无需重 bless）；`check-ast` fixpoint 0 failed 见 J6 |
| J4 | ✅ | `p106_str_escape.sh` 28/28（lint 行为不变，只改位次）；`ret_param` / `ret_field` / `ret_global` / `ret_immortal_owner` / `ret_literal` 运行 exit 0 |
| J5 | ✅ | 与 LANG-41 同一棵树；seed 两轮逐字节、`check-all` 见 J6；p85/p88 pin 同批重钉 |
| J6 | ✅ | `check-all: OK (8 hard gates green)`；`check-ast: 1808 passed, 0 failed, 7 skipped`（含 `lang42/view-return release order`）+ 自举 fixpoint 2 轮逐字节；`check-seed: OK`（73 .c + 75 .h，两轮重建逐字节 + 手改负例红）；`check-goldens-ast: 25/25`（无需重 bless）；`check-warnings: 630 ok, 0 failed`；`check-docs: OK`；`g1` / `g6` / `g8` OK；`check-sanitizers: OK (708 checks, no sanitizer report)`；`p106_str_escape: OK (28/28)`；`p85_spike` 14/0、`p85_m0` 4/0、`p88_emit` 3/0（重钉后的 manifest）；`test/ir/run.sh` 13 checks OK。 |

### 5.3 红绿证据

红（baseline `351297db`，LANG-41 已落、LANG-42 未落）:

```console
$ TMPDIR=<tmp> bash test/ast/lang42_release_order.sh <baseline ct-ast>
scratch: expected one release, found 2
FAIL lang42: J1 emit_off name_of: ordering assertion failed (see stderr)
FAIL lang42: J1 emit_off param_of: ordering assertion failed (see stderr)
FAIL lang42: J1 emit_on name_of: ordering assertion failed (see stderr)
FAIL lang42: J1 emit_on param_of: ordering assertion failed (see stderr)
lang42_release_order: 3 checks, 4 failed
```

绿（最终树）:

```console
$ TMPDIR=<tmp> bash test/ast/lang42_release_order.sh <seed ct-ast>
ok   J1 emit_off name_of (release after the sret write, before the return)
ok   J1 emit_off param_of (release after the sret write, before the return)
ok   J1 emit_on name_of (release after the sret write, before the return)
ok   J1 emit_on param_of (release after the sret write, before the return)
ok   J1 AST/LIR paths emit the same C
ok   run (views usable, owners released)
ok   ASan/UBSan (no report)
lang42_release_order: 7 checks, 0 failed
```

发射 C 抽样（`param_of`，修复后）：

```console
{
    struct Str __ct_sret8 = String_as_str(&s);
    String_release(&scratch);
    String_release(&s);       /* 形参：本帧 retain 的引用 */
    return __ct_sret8;
}
```

### 5.4 提交（本批同树）

| 提交 | 内容 |
| --- | --- |
| `b3103a98` | `test(ast): LANG-42 红`（父 `351297db`；夹具 + check-ast 接线） |
| `867dc696` | `fix(selfhost): LANG-42 返回借用视图的 owner release 移到 return 前` |
| `4ac94e10` | `chore(seed): LANG-41/42 同批重钉 bootstrap/MANIFEST + p85/p88` |
| `5ba98feb` | `chore(seed): LANG-41 V5 同批重钉 bootstrap/MANIFEST + p88` |
| 本提交 | `docs(issues): LANG-42 DEV 处置与红绿证据` |

### 5.5 观察与边界

- **局部 owner 的视图逃逸保持泄漏**：这是本卡与「泄漏→悬垂」风险的分界。
  SH-106 lint 仍按原口径报 `borrowed 'Str' view escapes 'return'`；本卡只
  改释放位次，不改 lint 行为。跨过程逃逸（评估 §1(g)①）仍归 REQ-MEM-2。
- `p80_methods` 的 `U16Str.to_utf8()` 曾因「提前释放新建 buffer 的 owner」
  失败；最终规则把「视图命名的局部 owner」排除在提前释放之外，恢复绿。
- LANG-42 删除 `return` 后的死 release 后，26 个 example 的发射 C 变化，
  按同批 pin 口径重钉 `test/probes/p85_corpus_sha.tsv`；goldens 25/25 无需
  重 bless。
- D-013 / D-015、版本号、tag 未动；未 push；D1 dist 与 p85/p88 最终树
  重钉按 s10 §13 留 v1.2 收口批。

## 6 处置签收（EDITOR，2026-12-01，非作者）

> 依据 [REV 报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §4 / §7 / §9。本段只落
> `状态` / `进度` / `处置证据` 与本段；不改 §1–§5 的判据、范围与 DEV 记录，不改源码 /
> `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（独立构建 + 逐卡
> 红证复跑 + 逐条对照），本段不替代复核。

### 6.1 最终链

| 环节 | 提交 / 报告 |
| --- | --- |
| 红（父 `ef60683d`） | `46c033f5` `test(ast): LANG-42 红` |
| 实现 | `12fe2e0b` `fix(selfhost): LANG-42 返回借用视图的 owner release 移到 return 前` |
| seed / pin | `ed65cc0e`（LANG-41/42 同批） |
| DEV 处置 | `62574e34` |
| REV | [2026-12-01-lang40-44-rev.md](../../docs/reviews/2026-12-01-lang40-44-rev.md)（`db7fe50d`） |
| 复核结论 | J1–J6 verified；`lang42_release_order: 7 checks, 0 failed` |

> 卡 §5.4 的 `b3103a98` / `867dc696` / `4ac94e10` / `5ba98feb` 是 rebase 前口径；
> 本分支最终链见上表，REV §8.3 的 `git range-diff` 对三批逐提交全部为 `=`。

### 6.2 判据与门禁

| 项 | 结果 |
| --- | --- |
| J1 | ✅ `__ct_sretN` 写入行 < owner `release` 行 < `return __ct_sretN;` 行；每个 owner 只释放一次；AST/LIR 同形 |
| J2 | ✅ 运行输出 `h w / h / h`；ASan/UBSan 无报告；`p80_methods` 恢复绿 |
| J3 | ✅ `check-goldens-ast: 25/25` **不变**（本卡只删/移死 release，无需重 bless；s10 C26 的「golden 全量重钉」是保守措辞，REV §8.3 观察 3 同口径） |
| J4 | ✅ `p106_str_escape: OK`（28 个 ok 行），lint 行为不变 |
| J5 / J6 | ✅ 与 LANG-41 同树；`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)` |

### 6.3 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-12-01） |
| 依据 | REV §4 / §7 / §9：J1–J6 verified，§9 建议 `verified` |
| 签收人 | EDITOR（非作者，2026-12-01） |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag；D1 dist 待最终树由 DEV 重出 |
| 再复核触发 | ①`em_node_ret` / `sb_end_body` / LIR return 边再变；②`test/ast/lang42_release_order.sh` 或 `p106_str_escape.sh` 再变；③SH-106 lint 口径再变 |
