# LANG-41 · 实参位表达式临时 owner 调用后释放（D34-8 档1）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 调用发射：`EmitExpr` AST 路径 + `Lower` LIR 清理边） |
| 定性 | 内存债（D34-8 剩余面 (f)：实参位临时 owner 无人释放，默认形态即泄漏） |
| 严重度 | **High**（`take(s.concat(…))` 每调一次漏一块，verdict J-2 实测 1000 调 `live=1000`；且是 REQ-STRVIEW 分配方向与 `f(s.concat(t))` 易用性的共同钥匙） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29`；探针实测于安装版 `ct v1.2.0` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」；实测探针 `/private/tmp/d348_probe/t1.ct` |
| 依据 | [D34-8 评估报告 §2](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)（技术路线）、§3 档1（判据草样）、§1(f)（实测复现）；`battle/string-cast-1/verdict.md:11` J-2；spec:682-683「漏放优于错放」 |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → REV 复核 → EDITOR 签收 2026-12-01）；与 LANG-42 同树；证据见下行「处置证据」与 §6 |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-C**（与 LANG-42 同批）；评估报告 §4 的「v1.3」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | **同批硬约束 [LANG-42](lang-42-view-return-release-order.md)**；[REQ-AUTODROP](../../docs/planning/requirements-pool.md)；D34-8（[v0-PH-34 卡](../../docs/phases/v0-PH-34/card.md)）；[LANG-40](lang-40-string-str-implicit-view.md)（分配方向后续） |
| 处置证据 | DEV 2026-11-30（分支 `issue/lang4142`；最终链在本分支 `issue/lang4044edit`，HEAD `db7fe50d`）：红 `f2502bb1`（父 `93f54291`）→ 实现 `ef60683d` → trait/inherent 路红 `b9930169` → 修正 `079c8baa` → V5 负例红 `6677824b` → 修正 `10f9ab86` → seed/pin `ed65cc0e` / `632cfd08` → 处置 `d8451173` / `db766692`；与源分支逐提交等价（REV [报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §8.3 的 `git range-diff` 全 `=`）。REV 2026-12-01（基线 `6bc5d643`，报告 `db7fe50d`）判 **J1–J6 verified**（§3 / §7）；夹具 `lang41_arg_temp` 10/10，基线 `93f54291` 复跑 4 checks / 2 failed；AST/LIR 两路逐字节一致；ASan 绿，V5 负例 `E-IR-105` 可红。门禁：`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)`。EDITOR 2026-12-01 签收（非作者，见 §6）。 |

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

技术路线以 [D34-8 评估报告 §2](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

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

## 5 DEV 处置（分支 `issue/lang4142`；未 push / 未改版本 / 未打 tag）

### 5.1 实现

沿 LANG-26 outconv 的既有形状（parser 记录 + AST 语句表达式）：

- `runtime/arena/Arena.h.ct`：每单元 `argtemp[512]` 边表（`call` /
  `actual` / `temp` / `type` / `ret`），`reset` 清零；表满即跳过该条（保持
  现状泄漏，绝不二次释放）。
- `frontend/parse/Expr.h.ct`：在 `bind_outconv_rewrite` 的同一次实参走查中
  新增 owning 临时量分支。`argtemp_formal_owns` 只认 `String` /
  `U16String` / 递归 owning 的 ADT（指针、`Str`/`U16Str` 视图、容器显式
  `release` 一律不碰）；`argtemp_fresh` 只认调用结果 / `.format()` sink /
  ADT 构造 / `?` 载荷 / 其 cast，place 与字面量排除。命中时把实参换成
  形参类型的 `_ct_argtmpN` N_VAR，原表达式存入边表。
- `backend/emit/EmitExpr.h.ct` + `EmitterCore.h.ct`：`emit_argtemp` 以一条
  GNU 语句表达式物化（声明 → 调用 → 逆序 release；非 void 调用走
  `__ct_outretN`），`emit_outconv` 同时含 out 与 argtemp 时两段都发。
- `backend/lir/Lower.h.ct`、`frontend/module/{Unit,Module}.h.ct`：该单元的
  语句表达式是 parser scratch，按 `has_outconv` 同一先例以 `has_argtemp`
  让该单元 body 走 AST seam；`--ir=on` 与 `--ir=off` 生成 C 逐字节一致。
- `backend/verify/Verifier.h.ct`：V5 扩展 `lver_argtemp` 校验边表纪律
  （call/actual/temp 节点、`_ct_argtmp` 前缀、type/ret 拼写、名字唯一），
  违反即 `E-IR-105`；`CT_ARGTEMP_FAULT` 故障 seam 供负例。
- 补 `void` inherent 方法的入口：原先 `inst_method_ret_text` 返回 0 时整段
  实参重写被跳过，`b.put(s.concat(...))` 的临时量无人释放；改为 `inm >= 0`
  即运行，void 以空结果拼写传入。

语义依据：按值形参 callee 入口已 `retain`、出口已 `release`
（spec:3297-3298），caller 释放自己的临时量副本天然安全；未识别的形态
保持泄漏（spec:682-683「漏放优于错放」）。

### 5.2 判据 J1–J6

| # | 状态 | 证据 |
| --- | --- | --- |
| J1 | ✅ | 夹具 `test/ast/lang41_arg_temp.sh` `j1`：`take(s.concat("!".as_str()))` ×4 后 `after temps live=1`、`end live=0`；修复前同一夹具 `live=5` / `end=4`（每次 +1） |
| J2 | ✅ | `j2`：命名 / 字段 / 全局实参调用前后 live 均 2，生成 C 无 `_ct_argtmp`；L41-only 树与 baseline `93f54291` 的 `--emit-c --no-line` 树 `diff -r` 为空（逐字节不变，无二次 release）；三路径 `paths`：`free=3 / trait=4 / inh=5 / live=1`，三条都物化并释放 |
| J3 | ✅ | `j1` 的 ASan 构建运行无报告；`CT_ARGTEMP_FAULT=1` 负例被 V5 以 `E-IR-105` 拒绝；`check-sanitizers` 见 J6 |
| J4 | ✅ | `j1` / `j2` / `paths` 的 `--ir=off` 与 `--ir=on` 生成 C 树 `diff -r` 为空；`test/ir/run.sh` 13 checks OK（85 语料逐字节、TIR/LIR 负例） |
| J5 | ✅ | 与 LANG-42 同一棵树；seed 两轮逐字节、goldens 25/25、`check-all` 见 J6 |
| J6 | ✅ | `check-all: OK (8 hard gates green)`；`check-ast: 1808 passed, 0 failed, 7 skipped`（含 `lang41/argument temporary owner release`）+ 自举 fixpoint 2 轮逐字节；`check-seed: OK`（73 .c + 75 .h，两轮重建逐字节 + 手改负例红）；`check-goldens-ast: 25/25`；`check-warnings: 630 ok, 0 failed`；`check-docs: OK`；`g1` / `g6` / `g8` OK；`check-sanitizers: OK (708 checks, no sanitizer report)`；`p88_metrics` 9/0（emitted 48223 -> 102779）、`p85_spike` 14/0、`p85_m0` 4/0、`p88_emit` 3/0；`test/ir/run.sh` 13 checks OK。 |

### 5.3 红绿证据

红（主路径）:

```console
$ TMPDIR=<tmp> bash test/ast/lang41_arg_temp.sh <baseline ct-ast>   # baseline 93f54291
FAIL lang41: j1 output: 5,6c5,6 < after temps live=1 < end live=0 --- > after temps live=5 > end live=4
FAIL lang41: J3 ASan output: 5,6c5,6 < after temps live=1 < end live=0
lang41_arg_temp: 4 checks, 2 failed
```

绿（最终树）:

```console
$ TMPDIR=<tmp> bash test/ast/lang41_arg_temp.sh <seed ct-ast>
ok   j1
ok   paths emit (free / trait / inherent all materialised)
ok   J4 paths (AST and LIR C identical)
ok   j2
ok   j2 emit (no argument temporary for a place)
ok   J4 j1 (AST and LIR C identical)
ok   J4 j2 (AST and LIR C identical)
ok   V5 negative (malformed argument temporary is rejected)
ok   J3 ASan (no report, live baseline)
lang41_arg_temp: 10 checks, 0 failed
```

发射 C 抽样（修复后）：

```console
for (i = 0; i < 4; i++) {
    ({ struct String _ct_argtmp0 = String_concat(&s, ...); take(_ct_argtmp0); String_release(&_ct_argtmp0); });
}
```

### 5.4 提交（本批同树）

| 提交 | 内容 |
| --- | --- |
| `8e8bf6ca` | `test(ast): LANG-41 红`（父 `93f54291`；夹具 + check-ast 接线） |
| `351297db` | `fix(selfhost): LANG-41 实参位 owning 临时量调用后释放` |
| `1a17049a` | `test(ast): LANG-41 trait/inherent 路径红` |
| `a1dff297` | `fix(selfhost): LANG-41 void inherent 方法也走实参位临时量释放` |
| `6042d736` | `test(ast): LANG-41 Verifier V5 负例红` |
| `36966ab4` | `fix(selfhost): LANG-41 Verifier V5 实参临时量纪律` |
| `4ac94e10` | `chore(seed): LANG-41/42 同批重钉 bootstrap/MANIFEST + p85/p88` |
| `5ba98feb` | `chore(seed): LANG-41 V5 同批重钉 bootstrap/MANIFEST + p88` |
| 本提交 | `docs(issues): LANG-41 DEV 处置与红绿证据` |

### 5.5 观察与边界

- **V5 口径**：LIR 的 `lver_v5` 临时量表未改；argtemp 与 LANG-26 outconv
  同形，是 AST 语句表达式而非 LIR block temp，故以 `lver_argtemp` 在
  Verifier 内补上这半边的纪律检查（`E-IR-105` + 故障 seam 负例）。
- 未识别为「纯临时量」的形态（三元两臂均为 place、`match` 表达式结果等）
  保持泄漏，不释放；方向为「漏放优于错放」。
- `bind_outconv_rewrite` 的形参遍历补齐既有 16 行缓冲上界（100 形参的
  `cap_grow` 探针此前会被新分支读到越界）。
- D-013 / D-015、版本号、tag 未动；未 push。

## 6 处置签收（EDITOR，2026-12-01，非作者）

> 依据 [REV 报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §3 / §7 / §9。本段只落
> `状态` / `进度` / `处置证据` 与本段；不改 §1–§5 的判据、范围与 DEV 记录，不改源码 /
> `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（独立构建 + 逐卡
> 红证复跑 + 逐条对照），本段不替代复核。

### 6.1 最终链

| 环节 | 提交 / 报告 |
| --- | --- |
| 红（父 `93f54291`） | `f2502bb1` `test(ast): LANG-41 红` |
| 实现 | `ef60683d` `fix(selfhost): LANG-41 实参位 owning 临时量调用后释放` |
| trait / inherent 路红 → 修 | `b9930169` → `079c8baa` |
| V5 负例红 → 修 | `6677824b` → `10f9ab86` |
| seed / pin | `ed65cc0e`（LANG-41/42 同批）、`632cfd08`（V5） |
| DEV 处置 | `d8451173`、`db766692`（补 J2 逐字节） |
| REV | [2026-12-01-lang40-44-rev.md](../../docs/reviews/2026-12-01-lang40-44-rev.md)（`db7fe50d`） |
| 复核结论 | J1–J6 verified；`lang41_arg_temp: 10 checks, 0 failed` |

> 卡 §5.4 的 `8e8bf6ca` / `351297db` / `1a17049a` / `a1dff297` / `6042d736` / `36966ab4` /
> `4ac94e10` / `5ba98feb` 是 rebase 前口径；本分支最终链见上表，REV §8.3 的
> `git range-diff` 对三批逐提交全部为 `=`。

### 6.2 判据与门禁

| 项 | 结果 |
| --- | --- |
| J1 | ✅ `j1`：循环 4 次后 `after temps live=1 / end live=0`；修复前 `live=5 / end=4` |
| J2 | ✅ 命名 / 字段 / 全局实参零误伤；L41-only 树与基线 `93f54291` 的 `--emit-c --no-line` 产物树 `diff -r` 为空 |
| J3 | ✅ ASan 无报告；`CT_ARGTEMP_FAULT=1` 被 V5 以 `E-IR-105` 拒绝 |
| J4 | ✅ `--ir=off` 与 `--ir=on` 产物树 `diff -r` 为空；`test/ir/run.sh` 13 checks OK |
| J5 / J6 | ✅ 与 LANG-42 同树；`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)` |

### 6.3 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-12-01） |
| 依据 | REV §3 / §7 / §9：J1–J6 verified，§9 建议 `verified` |
| 签收人 | EDITOR（非作者，2026-12-01） |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag；D1 dist 待最终树由 DEV 重出 |
| 再复核触发 | ①`argtemp` 边表 / `emit_argtemp` 再变；②V5 `lver_argtemp` 或 `E-IR-105` 再变；③夹具 `lang41_arg_temp.sh` 再变 |
