# LANG-44 · 局部 `Vec`/`Map`/`Box` 句柄作用域自动释放（D34-8 档4）

| 项 | 值 |
| --- | --- |
| 模块 | lang / selfhost（backend 清理边：局部容器/Box 句柄登记与出口释放） |
| 定性 | 内存债（D34-8 剩余面 (c) 残余：容器字段级联已做（LANG-27），**局部**句柄仍须显式 `release()`） |
| 严重度 | **Medium**（显式 `release()` 已是文档化惯用法、独立价值中等；错放表现为 abort 而非静默 UAF） |
| 版本 | 目标 **v1.2.0（tag 前）**；立案基线 HEAD `d357bf29` |
| 锚点 | 2026-11-30，所有者裁定「**不要推到 v1.3，v1.2，全部搞定这些。请做排期**」 |
| 依据 | [D34-8 评估报告 §1(c) 残余、§3 档4](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md)；`Lower.h.ct:2393-2396`（「Container/Box value … `release()` 是源里的显式调用」）；spec:2676-2677（容器二次 `release` 是 abort）、spec:682-683（漏放优于错放） |
| 状态 | verified |
| 进度 | 已交付并 `verified`（DEV 实现 → REV 复核 → EDITOR 签收 2026-12-01）；与 LANG-43 同树；证据见下行「处置证据」与 §6 |
| 负责人 | ARCH（✅ 评估路线）→ DEV → REV |
| 交付窗口 | **v1.2.0（tag 前）**——批次 **B-D**（与 LANG-43 同批）；评估报告 §4 的「v2」窗口建议已被所有者 2026-11-30 裁定取代 |
| 关联 | [LANG-43](lang-43-option-result-payload-autodrop.md)（同批 B-D）；[LANG-41](lang-41-arg-temp-owner-release.md)/[LANG-42](lang-42-view-return-release-order.md)（临时量-逃逸基础设施先行）；[LANG-27](lang-27-container-cascade.md)（字段级联先例）；[REQ-AUTODROP](../../docs/planning/requirements-pool.md) |
| 处置证据 | DEV 2026-11-30（分支 `issue/lang4344`；最终链在本分支 `issue/lang4044edit`，HEAD `db7fe50d`）：红 `e626896d`（父 `62386367`）→ 实现 `b8f6c30d` → 同批收口 `23b6fe85` → seed/pin `25f1bd74` → 原始句柄写入按转手处理 `edd6214d` → seed `8db32150` → 处置 `6bc5d643`；与源分支逐提交等价（REV [报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §8.3 的 `git range-diff` 全 `=`）。REV 2026-12-01（基线 `6bc5d643`，报告 `db7fe50d`）判 **J1–J5 verified**（§6 / §7）；夹具 `lang44_local_container` 8/8，两阶段重出 seed 的基线 `62386367` 复跑 4 checks / 4 failed（j1/j2/j3 + ASan SEGV）；LANG-27 夹具零回归。门禁：`check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)`。EDITOR 2026-12-01 签收（非作者，见 §6）。 |

## 1 问题

评估报告 §1(c) 残余：容器**字段级联**已随 LANG-27 落地，但**局部** `Vec`/`Map`/`Box`
句柄仍不自动释放——`Lower.h.ct:2393-2396` 写明其 `release()` 是源里的显式调用；块尾不释放句柄，
元素若绑了 owning 载荷还会连带泄漏。容器二次 `release` 是 `abort`（spec:2676-2677），
修复必须精确区分「块尾仍持有」与「已转手」。

## 2 方案 / 路线（引用评估报告 §3 档4，不重复正文）

技术路线以 [D34-8 评估报告 §3 档4](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-d34-8-remaining-surface-arch-eval.md) 为准：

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

## 5 DEV 处置（分支 `issue/lang4344`；未 push / 未改版本 / 未打 tag）

### 5.1 路线

复用现有值-local 出口账本（`sb_push` / `sb_release_from`，LIR 同表）：

- `backend/emit/EmitExpr.h.ct`：`Vec_*` / `Map_*` / `Box_*` 值局部登记 adrop
  行；无初始化器时按值声明 `= { 0 }`（空句柄释放是 no-op）；块尾与每个出口
  走 `<Inst>_release`（Vec/Map 带 `.h != 0` 守卫，Box release 自空判）。
- **转手保守不释放**：赋字段/全局/别名、按值传出、取地址、返回视图/闭包、
  显式 `release()`/`drop()` 都撤销该行；非零 `.h`/`.ptr` 原始句柄写入
  （LANG-27 视图别名）也按转手处理；`v.h = 0` 是初始化，保留自动释放。
- **借用视图**（`get` / `entry` / `foreach item`）不登记：解析期给容器声明补
  `sflags` 借用位（`frontend/parse/Stmt.h.ct`），emitter 据此跳过。
- 泛型实例体内的局部容器保持旧形态（实例自身 `release` 无前向原型）。
- LIR：含此类值局部的函数 abort 到 AST body，两路逐字节一致。
- spec 容器语义补局部句柄自动释放与转手例外。

### 5.2 红证（baseline `1e923c2f`，LANG-43 impl）

```console
$ bash test/ast/lang44_local_container.sh /tmp/ct-l44-base
FAIL lang44: j1 run
FAIL lang44: j2 run
FAIL lang44: j3 run
ok   J2 caller keeps one explicit release, none for the transfers
ok   J3 escaped handle is not released
ok   J1 AST/LIR paths emit the same C
FAIL lang44: J1 ASan run: AddressSanitizer:DEADLYSIGNAL ... SEGV
ok   J4 LANG-27 cascade suite unchanged
lang44_local_container: 4 checks, 4 failed
exit=1
```

基线局部句柄未初始化（也没有出口释放），j1/j2/j3 直接崩溃；修复同时给出
`= { 0 }`。

### 5.3 判据 J1–J5（最终树）

| # | 结果 | 证据 |
| --- | --- | --- |
| J1 | ✅ | `j1`：`base 0 / vec 2 len=2 / after vec 0 / map 1 len=1 / after map 0 / box 1 refs=1 / after box 0` |
| J2 | ✅ | `j2`：`eat ok 0 / field ok 1 / explicit ok 0 / done 0`，无 abort；main 内 `Vec_String_release(&v)` 只有显式块一次 |
| J3 | ✅ | `j3`：`addr 1 / global 2 / leak ok 2`，无 abort；main 内 `Vec_String_release(&v)` = 0 |
| J4 | ✅ | `J4 LANG-27 cascade suite unchanged`（`p_lang27_cascade.sh` OK：glue/负例/runtime/ASan/leak） |
| J5 | ✅ | 见 5.5 |

### 5.4 发射 C 抽样（最终 seed）

```console
int main(void) {
{
        struct Vec_String v = { 0 };
        ...
        eat(v);                 /* 转手：调用方无 release */
}
{
        ...
        h.v = v;                /* 转手：调用方无 release */
        Vec_String_release(&h.v);
}
{
        ...
        Vec_String_release(&v); /* 显式 release：恰好一次 */
}
```

### 5.5 门禁（最终树）

```
selfhost/check-all.sh            -> check-all: OK (8 hard gates green)
  gate 8 check-ast               -> self-compile (fixpoint: 2 rounds byte-identical);
                                    ir: OK (85 corpus byte-identical, 4 TIR negatives,
                                    6 LIR negatives, 9 LIR fixtures, 2 module builds, selfhost=1)
  gate 9 check-warnings          -> 630 ok, 0 failed
  gate 11 check-docs             -> OK (v1.2.0, 8 hard gates, 4375 links, ...)
  gate 12 goldens                -> 25/25
  gate 13 check-seed             -> OK (73 .c + 75 .h, two rebuild rounds byte-identical)
selfhost/check-sanitizers.sh     -> OK (708 checks, no sanitizer report)
tools/check.sh g0/g1/g6/g8       -> OK
test/ast/p85_spike/p85_m0/p88_emit/p88_metrics -> 14/4/3/9 passed
```

### 5.6 提交（本批同树）

| 提交 | 内容 |
| --- | --- |
| `c7e33651` | `test(ast): LANG-44 红`（父 `1e923c2f`；夹具 + check-ast 接线） |
| `5c10210c` | `fix(selfhost): LANG-44 局部 Vec/Map/Box 句柄作用域释放` |
| `0783434a` | `fix(selfhost): LANG-43/44 同批收口修正`（range 声明、set 移动、LIR 出口） |
| `a4e8a64d` | `chore(seed): LANG-43/44 同批重钉 bootstrap/MANIFEST + p85/p88` |
| `30bd51d2` | `fix(selfhost): LANG-44 原始句柄写入按转手处理` |
| `c40f05c8` | `chore(seed): LANG-44 别名写入口径同批重钉 + p88` |
| 本提交 | `docs(issues): LANG-43/44 DEV 处置与红绿证据` |

### 5.7 观察与边界

- 容器二次 `release` 是 `abort`，因此任何不能证明「块尾仍持有」的形态一律
  不释放：字段/全局/别名、按值传出、取地址、视图/闭包转手、显式 release、
  非零 `.h`/`.ptr` 原始写入都走漏放。
- 泛型实例体内的局部容器保持旧形态（`release` 原型不在体内）；LIR 对含
  值-local 容器的函数整体回退 AST body。
- `Vec<String> v; v.push(a); a.release();` 的块尾释放走元素协议，元素引用
  计数回到 0；`Vec<String>`/`Map<int,String>`/`Box<String>` 的 J1 计数见 5.3。
- 未动 D-013 / D-015、版本号、tag；未 push。

## 6 处置签收（EDITOR，2026-12-01，非作者）

> 依据 [REV 报告](../../docs/reviews/2026-12-01-lang40-44-rev.md) §6 / §7 / §8.2 / §9。
> 本段只落 `状态` / `进度` / `处置证据` 与本段；不改 §1–§5 的判据、范围与 DEV 记录，
> 不改源码 / `lib/core` / `bootstrap/` / 版本号，不 push、不打 tag。结论归 REV（独立构建 +
> 逐卡红证复跑 + 逐条对照），本段不替代复核。

### 6.1 最终链

| 环节 | 提交 / 报告 |
| --- | --- |
| 红（父 `62386367`） | `e626896d` `test(ast): LANG-44 红` |
| 实现 | `b8f6c30d` `fix(selfhost): LANG-44 局部 Vec/Map/Box 句柄作用域释放` |
| 同批收口修正 | `23b6fe85`（LANG-43/44；range 声明、set 移动、LIR 出口） |
| seed / pin | `25f1bd74`（LANG-43/44 同批） |
| 原始句柄写入口径 | `edd6214d` → seed `8db32150` |
| DEV 处置 | `6bc5d643` |
| REV | [2026-12-01-lang40-44-rev.md](../../docs/reviews/2026-12-01-lang40-44-rev.md)（`db7fe50d`） |
| 复核结论 | J1–J5 verified；`lang44_local_container: 8 checks, 0 failed` |

> 卡 §5.6 的 `c7e33651` / `5c10210c` / `0783434a` / `a4e8a64d` / `30bd51d2` / `c40f05c8`
> 是 rebase 前口径；本分支最终链见上表，REV §8.3 的 `git range-diff` 对三批逐提交全部为 `=`。
> REV §1 的 LANG-44 红基线为 `62386367`（两阶段重出 seed，避免用未含 LANG-43 的旧 seed 造成
> `p27` 假红），与卡 §5.2 的 `1e923c2f`（rebase 前）等价。

### 6.2 判据与门禁

| 项 | 结果 |
| --- | --- |
| J1 | ✅ `base 0 / vec 2 len=2 / after vec 0 / map 1 len=1 / after map 0 / box 1 refs=1 / after box 0` |
| J2 | ✅ `eat ok 0 / field ok 1 / explicit ok 0 / done 0`；`main` 内 `Vec_String_release(&v)` 只有显式块一次 |
| J3 | ✅ `addr 1 / global 2 / leak ok 2`；`main` 内 `Vec_String_release(&v)` = 0，无 abort |
| J4 | ✅ `J4 LANG-27 cascade suite unchanged`；`295_container_cascade` / `p80_methods` 均绿 |
| J5 门禁 | ✅ `check-all: OK (8 hard gates green)`、`check-ast 1810 passed, 0 failed, 7 skipped`、fixpoint 2 轮、`check-seed` 两轮、goldens 25/25、warnings 630/0、`check-docs` OK、`g1`/`g6`/`g8` OK、`check-sanitizers: OK (708 checks)` |

### 6.3 非阻塞清理项（不改变 verified）

REV §8.2 观察 2：`test/ast/lang44_local_container.sh:238-239` 的 `n_transfer` 与 `n_explicit`
是同一表达式，后者无用；判据本身（只允许 1 次显式 release）仍有效。属夹具清理项，未在本轮
改动（EDITOR 不改夹具），留 DEV 下次触碰该夹具时一并处理。

### 6.4 签收

| 项 | 值 |
| --- | --- |
| 状态变更 | `open` → `verified`（2026-12-01） |
| 依据 | REV §6 / §7 / §9：J1–J5 verified，§9 建议 `verified` |
| 签收人 | EDITOR（非作者，2026-12-01） |
| 未做 | 不改源码 / `lib/core` / `bootstrap/` / 版本号；不 push、不打 tag；D1 dist 待最终树由 DEV 重出 |
| 再复核触发 | ①值-local 容器 adrop 登记或转手判定再变；②`Stmt.h.ct` 借用位 / LIR 回退再变；③夹具 `lang44_local_container.sh` 再变 |
