---
id: SH-94
title: "ct-ast 巨型单元与重复上限常量：Expr/Emitter 6–7k 行，MAX_GENERIC_INSTS/MAX_TEXT 多份"
status: verified
area: selfhost
severity: P2
opened: 2026-11-20
confirmed-by: REQ-review-v077-1
---

# SH-94 · 巨型单元与重复常量

## 来源

[full-review-v0.77.0](../../docs/reviews/full-review-v0.77.0.md) §6 风险 1/2；battle [review-v077-1](../../battle/review-v077-1/verdict.md)。

## 现象

- `Expr.h.ct` 7575 行、`Emitter.h.ct` 6694 行、`Stmt.h.ct` 4458 行；改一处跨多个子对象；
- `MAX_GENERIC_INSTS=64` 同时在 `Symbols.h.ct` 与 `Expr.h.ct`；`MAX_TEXT=160` 多单元重复；改上限易漂移。

## 期望

- 1.0 冻结后按“纯函数/子对象”做行为保持拆分，不改生成物；
- 上限常量集中到单一权威头（或生成），重复定义删除；
- 拆分前后逐字节 golden / 自举不动点。

## 验收

- 常量只剩一处定义（或明确生成源）；
- 拆分任务各自可回滚，生成物不变；
- 记录拆分前后行数/门禁。

## 范围

P2；v1.2.0 pre-tag 清理（2026-11-29 所有者改判；不再等 1.0 后）。

## 状态口径（REQ，2026-11-29）

**canonical: `open`。** v1.2.0 pre-tag 清理；不是 v1.3，不新增语言特性。

- 2026-11-20/11-21 的 deferred 与 2026-11-25 的 open 排期均为历史记录；
- 当前按 v1.2.0 tag 前 P2 清理处理；完成前 tag 暂缓。

> 2026-11-29 EDITOR 签收：S2a/S2b/S2c 经 REV 独立复核 verified，front-matter `status` 已置 `verified`；
> 上面「canonical: `open`」是 S2 开工时口径，保留为历史。


## 历史处置（2026-11-20，DEV；已被 2026-11-29 pre-tag 取代）

**历史结论：deferred（当时口径；2026-11-29 改为 pre-tag open）。**

已核实现状：

```console
$ wc -l selfhost/ct-ast/frontend/parse/Expr.h.ct selfhost/ct-ast/backend/emit/Emitter.h.ct selfhost/ct-ast/frontend/parse/Stmt.h.ct
    7575 selfhost/ct-ast/frontend/parse/Expr.h.ct
    6694 selfhost/ct-ast/backend/emit/Emitter.h.ct
    4458 selfhost/ct-ast/frontend/parse/Stmt.h.ct
   18727 total
$ grep -rn 'MAX_GENERIC_INSTS' selfhost/ct-ast --include='*.ct'
selfhost/ct-ast/frontend/sym/Symbols.h.ct:47:#define MAX_GENERIC_INSTS 64
selfhost/ct-ast/frontend/parse/Expr.h.ct:66:#define MAX_GENERIC_INSTS 64
$ grep -rn 'define MAX_TEXT' selfhost/ct-ast --include='*.ct' | wc -l
10
```

（两份 `MAX_GENERIC_INSTS` 值相同，预处理不报错，属维护漂移风险，不是构建错误。）

当时为什么不做：行为保持拆分要逐字节 golden + 自举不动点；
TEST-23 的 ct-ast 单测/覆盖率是同批前置。本批是 P1/P2 缺陷处置，混入
6–7k 行单元拆分会破坏“一提交一事”。

下一最小动作：

1. 新建 `selfhost/ct-ast/frontend/sym/Limits.h.ct` 作为上限唯一权威（或生成源），
   先搬 `MAX_TEXT`/`MAX_GENERIC_INSTS`/`MAX_CLOSURES`/`MAX_PARAMS`/
   `MAX_STRUCT_TPARAMS`，删除重复 `#define`；验证生成物逐字节不变 +
   `check-ast` fixpoint；
2. 拆分按“纯函数/子对象”各开一个 phase 任务，每任务独立 golden 与回滚。

## 复核（2026-11-20，REV）

**历史复核：REV 当时认可 defer 理由；2026-11-29 已改判为 pre-tag open。**

```console
$ wc -l selfhost/ct-ast/frontend/parse/Expr.h.ct selfhost/ct-ast/backend/emit/Emitter.h.ct selfhost/ct-ast/frontend/parse/Stmt.h.ct
    7575 selfhost/ct-ast/frontend/parse/Expr.h.ct
    6694 selfhost/ct-ast/backend/emit/Emitter.h.ct
    4458 selfhost/ct-ast/frontend/parse/Stmt.h.ct
$ grep -rn 'MAX_GENERIC_INSTS' selfhost/ct-ast --include='*.ct'
selfhost/ct-ast/frontend/sym/Symbols.h.ct:47:#define MAX_GENERIC_INSTS 64
selfhost/ct-ast/frontend/parse/Expr.h.ct:66:#define MAX_GENERIC_INSTS 64
```

行为保持拆分要逐字节 golden + 自举 fixpoint，且 TEST-23 是前置；defer 理由成立。
复核发现 `MAX_TEXT` 实测 **14** 处（`grep -rn 'define MAX_TEXT'`），处置段写 10，
迁移时须以脚本重扫为准；该差异不改变 defer 结论。

## 历史处理（REQ，2026-11-21）

- 历史状态：`deferred`（P2，当时口径）
- 触发：v1.0 冻结后
- 不能关闭：Expr/Emitter 拆分与常量集中未做；不影响当前正确性

## 历史排期（REQ，2026-11-25；已并入 v1.2.0 pre-tag）

- 状态：`open`（`v1-PH-2` S1a-1；前置 S1a-0 容量上限动态化）
- 已完成（v1.1 S1）：`Limits.h.ct` 上限单源 + 镜像 selftest；`ExprCore` / `StmtCore` / `EmitterCore` 与 `ExprAdtCtor` / `ExprNewObject` / `StmtDefer` / `EmitterTry` 五个子单元。
- 剩余（S1a-1 纯搬移 + S8 后收尾），完整切片表见 [sh94-m1-core-layout §4](../../docs/design/sh94-m1-core-layout.md#4-剩余拆分计划2026-11-25)：
  - **Phase A（A1–A7）**：`ExprTypes` / `ExprSubscript` / `ExprOptional` / `ExprTraitInst` / `ExprRecvMut` / `ExprTry` / `ExprBinding` 七个小组各自成单元；
  - **Phase B（B1–B5）**：`ExprOps` 拆 `ExprCallCheck` / `ExprClosure` / `ExprInstantiate` / `ExprTypeParse` / `ExprStaticType`，`ExprOps` 只留文法；
  - **Phase C（C1–C5）**：`StmtOps` 拆 `StmtMatch` / `StmtLoop` / `StmtSwitch` / `StmtControl` / `StmtUninit`；
  - **Phase D1–D3（S1a-1）**：Emitter 只拆 `EmitHoist` / `EmitInvariant` / `EmitInit`；
  - **Phase D4–D6（S8 后）**：按 `LModule` 新形状拆 `EmitHeader` / `EmitDecl` / `EmitExpr`。
- 判据：每片 `tools/sh94_split_check.py` 函数体多重集不变、生成物逐字节、seed 两轮；`ExprOps` 不再顶 `MAX_METHODS`；环数 0。

## 处置（DEV，2026-11-29，分支 `issue/sh94v3`）

> 按 card §7.1 冻结顺序执行（S2a → S2b → S2c）；本 issue 保持 `open`，片末证据交 REV 复核。
> `bootstrap/**` 未经手改；改 `selfhost` 的片由 `gen-seed.sh` 重生成 seed。

### S2a：上限常量单源与冗余镜像清零

- **权威**：`selfhost/ct-ast/frontend/sym/Limits.h.ct`（v1.1 S1 已建立）仍是唯一取值处；
  `tools/limits_sync.py --check` 拒绝漂移。本片把三条判据机械化：
  ① 镜像必须被本单元引用（死副本拒绝）；② 同一单元不得重复定义同名镜像；
  ③ 带行尾注释的 `#define` 也算镜像——旧正则只认裸定义，`Pkg` 的 `CAP_LIMIT`、
  `Diag` 的 `TEXT_LIMIT`、`Module` 的 `MAX_KEY` 因此长期绕过漂移检查。
  `--selftest` 覆盖 clean / dead / duplicate / drift / commented / rogue / repair。
  理由：宏不跨编译单元，镜像不能删；但**单元从不引用的 `#define` 是搬移后留下的死副本**，
  它让 `grep` 误报“还需要这个上限”，也让漂移检查长期养着无效定义。
- **改前**（`HEAD 1e80004e`，按本片后的识别口径）：**50 caps / 258 mirrors**；其中 120 条
  镜像的名字在所在单元只出现在 `#define` 行本身，另有 5 条同单元重复定义
  （`EmitDecl.h.ct` 的 `MAX_LAYOUT_*` 两组、`Pkg.h.ct` 的 `CAP_LIMIT` 三条）；还有 6 个
  `MAX_*`（`MAX_CMD` / `MAX_ERRORS` / `MAX_FLAGS` / `MAX_INDEX_ROWS` / `MAX_LOCK` /
  `MAX_PKG_GITERR`）只在单元内定义、不在权威里。
- **改后**：**56 caps / 133 mirrors**（+6 权威；镜像 258 → 133）。0 死镜像、0 同单元重复、
  0 漂移。删除 125 条 `#define`（120 死镜像 + 5 重复）与 9 条失去所指的 `cap mirrors` /
  单条说明注释（源内 134 行删除，0 行新增）；6 个本地上限补进 `Limits.h.ct`，10 条带行尾
  注释的镜像纳入检查。`limits_sync.py --check` → `56 caps, 133 mirrors, 0 drift`；
  `--selftest` → OK。
- **纯清理证据**（`1e80004e` 为父）：
  - `python3 tools/sh94_split_check.py --baseline 1e80004e` → `1703 bodies, multiset identical`；
  - `python3 tools/p85_inventory.py cycles` → `cycles: 0`；
  - `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <ct>` → `25/25`；
  - `bash selfhost/gen-seed.sh` + `bash selfhost/check-seed.sh` → 两轮逐字节 + 手改负例红；
  - `bash selfhost/check-ast.sh` → `1786 passed, 0 failed, 6 skipped`；
  - `bash selfhost/check-warnings.sh` → `629 ok, 0 failed`；`check-docs` OK；`g0/g1/g6/g8` OK。
- **生成物**：编译器自身发射 C 98,787 → **98,662**（−125，仅少源内宏行，语义不变）；
  `Emitter.h.ct` 1,594 → **1,591**。82 语料/自举 C 树语义不变；`p88_metrics` live pin
  （`emitter_after` / `emitted_after`）与 [capacity-limits §4](https://github.com/samxxu/ct-governance/blob/main/docs/planning/capacity-limits.md#4-实现约定)
  同批更新。
- **口径说明**：`2f70c862` 是 v1-PH-1 的函数体冻结基线，晚于它的 S8/R5/R6/R7 已改过函数体，
  故 S2a 的“多重集不变”按 **父提交** 判定（design §4.6 的 `--skeleton-baseline <parent>` 同口径）；
  对 `2f70c862` 复跑会报历史差异，不构成本片回归。

### S2b：Expr 小组切片（A1–A7 / B1–B5）

- **审计结论：已在 v1-PH-2 S1a-1 落盘，本片无代码改动、不重复搬移。**
- 新增 `tools/sh94_slice_audit.py`（S2b 段）：把 design §4.2 / §4.3 的方法组编码成
  清单，断言每个方法在 `selfhost/ct-ast/**` 只定义一次、是 trait-impl 方法、且落在
  指定单元。本片覆盖 A1–A7 / B1–B5 共 **67** 个方法。
  ```console
  $ python3 tools/sh94_slice_audit.py --host-residual
  A1  7 /7  ExprTypes.h.ct
  ...
  B5  16/16 ExprStaticType.h.ct
  host ExprOps  ok (17 method(s), design says 17)
  sh94_slice_audit: 12 slice(s), 67 method(s) in place
  ```
- `ExprOps` 只剩 17 个文法方法（design §4.3「约 17」），不再顶 `MAX_METHODS`；
  S1a-1 落地提交均为本片父提交 `1e80004e` 的祖先：
  `a35e70b5`(A1) `8a87055f`(A2) `967a6a4c`(A3) `9a32fe2f`(A4) `57d4b0a0`(A5)
  `c59cb436`(A6) `b346aaca`(A7) `429278de`(B1) `d3c77a9e`(B2) `c8e6fde7`(B3)
  `78ec5cf1`(B4) `f2887809`(B5)。
- **为什么不重搬**：方法已在目标单元、宿主无同名定义；再搬只会制造空提交或把方法
  在宿主/子单元间来回挪，违反“只搬移不改语义”。这与 S1c 的“card §7.1 描述早于
  实际落地（R5/R6/R7）”是同一类偏差，按审计记录处理，不改冻结卡片。
- **判据**：本片无源码改动 → 函数体多重集与父提交一致、无新环、生成物/seed 不变
  （`sh94_split_check --baseline c4cbc1cf`；`p85_inventory.py cycles`）。
- **定位**：`tools/sh94_slice_audit.py` 不是新门禁，不改变 `check-ast` 的通过条件；
  它把设计表变成可复跑的只读断言，防止后续把整组方法又内联回宿主而无人发现。

### S2c：Stmt / Emitter 切片（C1–C5 / D1–D3）

- **审计结论：已在 v1-PH-2 S1a-1 落盘，本片无代码改动、不重复搬移。**
- `tools/sh94_slice_audit.py` 扩展到 C1–C5 与 D2 → D1 → D3：20 片共 **109** 个方法
  全部唯一、均为 trait-impl 方法、且落在 design 指定单元；宿主 `StmtOps` 剩 8 个、
  `EmitOps` 剩 4 个（`emit_program` / `emit_unit` / `fail` / `fail_from`），与
  design §4.4 / §4.5 的“剩余”表一致。
  ```console
  $ python3 tools/sh94_slice_audit.py --host-residual
  ...
  C5  7 /7  StmtUninit.h.ct
  D1  5 /5  EmitHoist.h.ct
  D2  4 /4  EmitInvariant.h.ct
  D3  4 /4  EmitInit.h.ct
  host ExprOps  ok (17 method(s), design says 17)
  host StmtOps  ok (8 method(s), design says 8)
  host EmitOps  ok (4 method(s), design says 4)
  sh94_slice_audit: 20 slice(s), 109 method(s) in place
  ```
- 执行顺序与 design §4.5.1 一致：D2 `df99743b` → D1 `bfdb90c9` → D3 `c1f07558`；
  C 片 `4c701645`(C1) → `be139306`(C2) → `609ff6bf`(C3) → `44af388d`(C4) →
  `dd9239ff`(C5)，均为 `1e80004e` 的祖先。
- **判据**：本片无源码改动 → 函数体多重集与父提交 `7c47a8e1` 一致、无新环、
  生成物/seed 不变；`check-docs` 与 `g0/g1/g6/g8` 绿。

## 处置（EDITOR 签收，2026-11-29）

> 依据 REV 独立复核报告 [2026-11-29-sh94-s2-rev.md](../../docs/reviews/2026-11-29-sh94-s2-rev.md)：**S2a verified**（S2a-fix `18bbb68d` 后）、**S2b verified**（no-op；偏差登记）、**S2c verified**（no-op；偏差登记）。本签收把 front-matter `status` 由 `open` 置 `verified`。
> 签收基线 HEAD `7d1ce487`；S2a `79cc6ad6`、S2b `ff3b6fff`、S2c `3558a553`、S2a-fix `18bbb68d` 四条均为其祖先（`git merge-base --is-ancestor` 四条均真）。

| 项 | 落点与证据 |
| --- | --- |
| S2a（常量单源） | `79cc6ad6`：`refactor(ct-ast): SH-94-S2a 上限常量收口到单一权威并清除冗余镜像`；删除 125 条 `#define`（120 死镜像 + 5 同单元重复）与 9 条失去所指的注释，6 个本地上限补进 `Limits.h.ct`（源内 +6/−134）。复核：S2a 时点 `limits_sync.py --check` **56 caps / 133 mirrors / 0 drift**（旧「原始文本」口径，24 条注释死镜像未识别；fix 后 52/109 见下行）；`sh94_split_check --baseline 1e80004e` → `1703 bodies, multiset identical`；`p85_inventory.py cycles` → 0 |
| S2a 首轮未过项 | 首轮按「原始文本」计引用，24 条只在注释里被提及的 `#define` 未被判死，`--check` 是假绿；REV 用 `p85_inventory.blank()` 后的代码引用复算出 24 条（报告 §2.4），构成 S2a 首轮唯一未过项 |
| S2a-fix（死镜像口径） | `18bbb68d`：24 条「仅注释提及」死镜像 + 4 条删除镜像后不再被任何单元镜像的权威上限（`MAX_FUNCS`/`MAX_INIT_ITEM`/`MAX_SCOPE`/`MAX_STRUCTS`）删除；`selfhost` **+0/−28**，`bootstrap` 15 个 `.c` 删 24 条宏 + `MANIFEST.sha256` 15 条摘要。复核：`--check` **52/109/0 drift**、独立 `blank()` 扫描 **0 死镜像**；`--selftest` 七类 OK；`check-all` **OK（8 hard gates green）**、`check-ast` **1785 passed / 0 failed / 7 skipped**、`check-seed` **73 `.c` + 75 `.h` 两轮逐字节**、`check-goldens-ast` 25/25 |
| S2b（Expr 切片审计） | `ff3b6fff`：**no-op 审计**；12 片 A1–A7 / B1–B5 共 **67** 方法全部唯一、均为 trait-impl、落在 design 指定单元；宿主 `ExprOps` 剩 **17** 个文法方法。`git diff --stat 79cc6ad6 ff3b6fff -- selfhost bootstrap` 为空（无源码/seed 改动） |
| S2c（Stmt/Emitter 审计） | `3558a553`：**no-op 审计**；扩到 20 片 C1–C5 / D1–D3 共 **109** 方法；宿主 `ExprOps` / `StmtOps` / `EmitOps` = **17 / 8 / 4**。`git diff --stat ff3b6fff 3558a553 -- selfhost bootstrap` 为空 |
| S1a-1 落盘事实 | A1–A7 / B1–B5 / C1–C5 / D2→D1→D3 共 20 个历史提交均为 `1e80004e` 的祖先；REV 对 A1、B5、C1、D2 四个提交做了 `--methods` 纯搬移复跑（各 `multiset identical`），其余 16 片按「主题 + 触及单元 + 祖先 + 最终落位」对账（报告 §3.3/§4.3/§7.2） |
| 偏差登记（S2b/S2c no-op） | 方法组已由 v1-PH-2 S1a-1 落盘；S2b/S2c 只把设计表变成可复跑的只读审计，不重复搬移，避免空提交与宿主/子单元来回挪（REV §5.1 判可接受，不改冻结卡片）。design §4.5 另记 D4–D6（`EmitHeader`/`EmitDecl`/`EmitExpr`）在 S8 尾落盘，不属 S2 片、不在本报告判据内 |
| 偏差登记（基线 sha） | DEV 处置段写的 `--baseline c4cbc1cf` / `7c47a8e1` 是 amend 前旧提交，**不是 HEAD 祖先**，fresh clone 抓不到；按 REV §3.4/§4.4 映射为 **`c4cbc1cf` → `79cc6ad6`、`7c47a8e1` → `ff3b6fff`**，复跑以映射后的 sha 为准 |
| 已知缺口（非阻断） | `tools/sh94_slice_audit.py` 无 `--selftest`、未接 `check-all`（REV §3.4/§4.4）；`limits_sync.py --selftest` 尚未含「仅注释提及即死」负例（REV §2.6/§5.2）；两项保留为后续建议，不改变本片结论 |
| 计数口径 | 容量 **52 caps / 109 mirrors**；p88 live pin `emitter_after=1587` / `emitted_after=98638`。S2a 历史段 56/133、1,591/98,662 是 S2a-fix 前快照，勿与当前数混用 |
| 旧分支副本 | `issue/sh94v3` 上的 `e8db44c9`(S2a) / `95d0a542`(S2b) / `1e199ce3`(S2c) 与本分支三提交 **patch-id 逐对相同**（`git patch-id --stable`），但**不是本工作树 HEAD 的祖先**；证据以本分支 sha 为准，旧号只作历史对照 |
| 门禁 | 见下（本工作树 `issue/sh94edit`，HEAD `7d1ce487` + 本签收提交，签收实跑） |
| 签收 | EDITOR（2026-11-29，非 S2a/S2b/S2c 作者）：只改 front-matter `status` 并追加本段；不改 DEV 处置段、REQ 状态口径与验收判据，不改源码/版本/seed/文档正文；未 push、未打 tag |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3955 relative links in 487 files, 2067 fragment(s) in 868 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (331 issues; open=3 verified=311 rejected=13 deferred=2 superseded=2)
```

### 未覆盖（签收边界）

- 未重跑 `check-all` / `check-ast` / `check-seed` / `check-goldens-ast` / `p88_metrics`；逐字节与计数证据引用 REV 报告 §2.5/§2.6/§6，本次签收只复跑 `check-docs`、`g1`、`g6`。
- 未复跑 20 片 S1a-1 历史提交的完整门禁；仅按 REV 报告核对其祖先关系、路径集合与审计输出（§3.3/§4.3）。
- `check-ast` 的 1785/0/7 与 S2a 段的 1786/0/6 差 1 个网络 skip（`PH-77-S5 external` 外网超时）；未联网复跑，不把 skip 当通过。
- 未独立复核 D4–D6 落盘（design §4.5 记 S8 尾已落），也未把其纳入本签收判据。
- 平台为 macOS arm64 + Apple clang；未在 Linux/x86-64、CI/nightly、dist 产物复核，未跑 sanitizer。
- 未 push、未打 tag；未改源码/版本/seed/文档正文。
