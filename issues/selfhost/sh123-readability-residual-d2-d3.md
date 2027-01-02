---
id: SH-123
title: "生成 C 可读性残留：Symbols 54 行 / EmitExpr 159 行超 120，D2/D3 未清零"
status: verified
area: selfhost
severity: P2
opened: 2026-11-28
confirmed-by: REV-s8-ir2
---

# SH-123 · 生成 C 可读性残留

## 来源

[2026-11-27-s8-ir2-diff-list](../../docs/reviews/2026-11-27-s8-ir2-diff-list.md) §3e.3；
[dogfooding §3.7 REV-NOTE](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)（2026-11-28）。

## 现象

- `bootstrap/ct-ast/Symbols.c` 有 **54 行**超过 120 字符；
- `bootstrap/ct-ast/EmitExpr.c` 有 **159 行**超过 120 字符（多为长条件/声明）；
- §3.6 的 D2（`realloc` 表）与 D3（`snprintf` 拷贝）剩余仍在：
  `Pkg` 53、`Symbols` 41 等；D2 的 `funcs`/`vars`/`structs` 仍是裸指针 + 容量；
- REV 已抽查：未发现 minify 式压缩；但按“机械对等 ≠ 已降级”，这些不計入已降级。

## 定性

不是新回归，而是可读性/结构债的**未完成部分**；四项签收通过不等于这些剩余项已关闭。

## 期望

- D2/D3 按 §3.6 原清单逐项收敛，或登记明确的“不降级”边界；
- 120 字符长行给出规则（哪些允许、哪些拆），不靠个人抽查；
- 生成 C 行为/逐字节不因可读性重构改变；每片可独立回退。

## 验收

- `awk 'length>120'` 的计数有基线/目标，不静默增长；
- D2/D3 每项有“改完/不改理由”；
- `check-goldens-ast`（带 `CT_C_BOUNDARY=allow`）、`check-seed`、`check-docs` 绿；
- REV-NOTE 与本 issue 保持交叉引用，不把未完成项算作已降级。

## 范围

P2；v1.2.0 pre-tag 清理；不改产品语义。

## 状态口径（REQ，2026-11-29）

**canonical: `open`。** v1.2.0 pre-tag 清理；不是 v1.3，不新增语言特性。

## 处置（DEV，2026-11-29，分支 `issue/sh123`）

> 按 card §7.1 冻结顺序执行；本 issue 保持 `open`，片末证据交 REV 复核。
> `bootstrap/**` 未经手改；改 `selfhost` 的片由 `gen-seed.sh` 重生成 seed。

### S1a：120 列规则与基线

- 规则与逐文件快照：[readability-120](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md)、
  [readability-120-baseline.tsv](../../docs/planning/readability-120-baseline.tsv)；
  交叉引用 [dogfooding §3.8.2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md#382-120-列规则与基线sh-123-s1a2026-11-29)。
- 实测（HEAD `cccb4c3a`，`code` 口径 = 排除每文件第 1 行 banner）：
  `bootstrap/ct-ast/Symbols.c` **76**（`all` 77）、`EmitExpr.c` **171**（`all` 172）；
  全部生成 C **2,956**（`.c` 2,882 + `.h` 74），`target` 只降不升。
- 口径差异：本 issue 与 card §7.1 写的 `54 / 159` 是更早的引用值；本分支历史提交
  （`981f2ee9`、`233727d5`、`cbdf359c`）的 `Symbols.c` 已是 75–76 行、`EmitExpr.c`
  170–172 行，按较严的实测 **76 / 171** 冻结（与 card §6 E-V3-9b 的 REV 结论一致），
  不把 54/159 当作可达目标。
- 生成 C 未变（未动 `selfhost`，未重生成 seed）；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25。

### S1b：D3 `snprintf` 一组（Pkg / Symbols）

- **改完 7 项**：`Pkg.h.ct` 的 `index_row_check` 把 `kind` 出参改为 `const char **`，
  7 处 `snprintf(kind, kcap, "%s", "…")` 改借用字面量；3 个调用点同步。7 个字面量都短于
  旧的 32 字节 `kcap`，字符串与 `index_err_add` / `fprintf` 输出逐字不变；`test/pkg` 165/0。
- **不改 59 项**（逐项行号与理由）：[readability-120 §4.2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md#42-s1bd3-snprintf-一组2026-11-29)：
  `vsnprintf` 4、`ct.lock` 3、调用方 `out/cap` 3、定长字段 25（Pkg）、Symbols buffer API 13、
  `MAX_TEXT`/`1024` 行 9、`ct_inst_resolve` 2。
- 计数：`Pkg.h.ct` 43→**36**（实际调用 42→35）、`Symbols.h.ct` 24→24、全仓 292→**285**；
  `Pkg.c` 长行 115→**114**（`code`，排除 banner）；发射 C 98,785→98,787（`p88_metrics` live pin 同批校准）。
- 门禁：`check-seed` 两轮逐字节 + 手改负例红；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；
  `check-ast` 1786/0/6；`check-warnings` 629/0；`check-docs` OK；`g1/g6/g8` OK。

### S1c：D2 `realloc` 表一组（funcs / vars / structs）

- **冻结交付物已在 card §7.1 冻结前落地**：`funcs` 由 R5 `9a0312a0`（96→92）、
  `vars`/scope 由 R6 `3026f9bb`（92→90）、`structs`/fields 由 R7 `233727d5`（90→87）
  迁成 `Vec<T>` 行块；当前三表分别为 `FnTable` / `VarTable` + `ScopeStack` / `StructTable`，
  无裸指针 + 容量、无并行数组（`Symbols.h.ct:168/257/265/460`）。
- 本片**无代码改动**：逐项核验 + D2 残余登记。`realloc(` 87→87（三表 −9 已在 R5/R6/R7）；
  `snprintf(` 285→285；长行 2,881/74 不变；发射 C 98,787 行不变。
- **D2 残余（Symbols 20 处）**：18 处是单行块 `ensure_*_capacity`，不构成并行数组故障；
  唯一剩余并行对是 `traits[].m[].ptype` + `pann`（L2063/L2069），因要动 53 + 25 个
  读写站点，超出 S1c 冻结范围，登记为后续 D2 清理片输入。逐项表见
  [readability-120 §4.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md#43-s1cd2-realloc-表一组funcs--vars--structs2026-11-29)。
- 门禁：`check-seed` 两轮逐字节 + 手改负例红；`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；
  `check-docs` OK；`g1/g6/g8` OK。
- **REQ 注意**：card §7.1 的 S1c 描述（funcs/vars/structs “仍是裸指针 + 容量”）沿用 §3.6
  的旧状态，早于 R5/R6/R7；若要让 S1c 产生新的 realloc 下降，需 REQ 重切到下一组表
  （例如 `ptype`/`pann` 行块），DEV 不自行跳片/改卡。

## 处置（EDITOR 签收，2026-11-29）

> 依据 REV 独立复核报告 [2026-11-29-sh123-s1-rev.md](../../docs/reviews/2026-11-29-sh123-s1-rev.md)：§8 判 **S1a verified / S1b verified / S1c verified（no-op；冻结前提过期）**；三片提交 `1b357f26` / `b0ba5195` / `1e80004e` 均为本工作树 HEAD `eefa266f` 的祖先（`git merge-base --is-ancestor` 三条均真）。
> **本 issue 状态字段保持 `open`**：片级 verified 只证明 S1a–S1c 三片交付通过复核，不等于 issue 级清零；D2 的 `ptype`/`pann` 残余与 120 列可读性规则（§期望第 2 条）仍在。

| 项 | 落点与证据 |
| --- | --- |
| S1a（规则/基线） | `1b357f26`：`docs(selfhost): SH-123-S1a 120 列规则与基线`（4 文件）：[readability-120](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md) 的 code/all 口径与 R2–R6、148 文件基线 TSV、dogfooding §3.8.2。复核复算：148 文件 `code` **2,956**（`.c` 2,882 + `.h` 74）；`Symbols.c` 76 / `EmitExpr.c` 171；`git diff cccb4c3a 1b357f26 -- bootstrap` 为空（生成 C 未变） |
| S1b（D3 snprintf） | `b0ba5195`：`refactor(pkg): SH-123-S1b D3 kind 借用文本（snprintf 43→36）`（7 文件）：**7 处改完**（`index_row_check` 的 `kind` 改 `const char **`，3 个调用点同步），**59 处逐项不改理由**见 readability-120 §4.2；计数 **`Pkg.h.ct` 43→36（实际调用 42→35）、`Symbols.h.ct` 24→24、全仓 292→285**；`Pkg.c` `code` 115→114；新旧 seed 编译器对 30 次 `ct index verify` + 2 例 `ct get` + pkg17/pkg18 的输出/退出码逐字节相同；`check-seed` 两轮逐字节 + 手改负例红、`CT_C_BOUNDARY=allow check-goldens-ast` 25/25、`check-ast` 1786/0/6、`check-warnings` 629/0 |
| S1c（D2 表） | `1e80004e`：`docs(planning): SH-123-S1c D2 funcs/vars/structs 核验与残余清单`（2 文件，**0 代码改动**）：`funcs` / `vars`+scope / `structs` 三表已分别由 R5 `9a0312a0`、R6 `3026f9bb`、R7 `233727d5` 迁成 `Vec<T>` 行块（`Symbols.h.ct` 当前 L165/L254/L262/L457；复核记 168/257/265/460），无裸指针 + cap、无并行数组；`realloc(` 87→87 |
| S1c no-op 理由 | 冻结提交 `cccb4c3a`（2026-11-29 04:36）晚于 R5（2026-11-28 09:10）/R6（09:40）/R7（10:21），三者均为冻结提交的祖先；card §7.1 的 S1c 描述沿用 §3.6 旧状态（“funcs/vars/structs 仍是裸指针 + 容量”），与树不符 → **冻结前提过期**。故 no-op 是正确处置，不是 DEV 漏做；**S1c 不记为新下降**，三表 −9 归 R5/R6/R7，不计入 S1c 交付 |
| REQ 待办（登记） | D2 唯一剩余并行对是 `traits[].m[].ptype` + `pann`（[readability-120 §4.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md) 记 L2063/L2069；当前树 `Symbols.h.ct` L2060/L2066，`79cc6ad6` 后 −3 行），约 53 + 25 个读写站点，超出 S1c 冻结范围。**需 REQ 新切一片**（如 `S1c2`）并给 effort 与验收，或明确延后并登记为 open 残留；DEV 不自行扩围/跳片 |
| 观察项 | 复核 §7 另列：B1（HEAD `check-all` gate 8 的 10 个 docs 探针红，归因 DOC-108，不归因 S1a–c；本分支已由 `0ea79429` 把 10 个探针改认 H2，本签收未重跑 `check-ast`/`check-all`）、M1（`98,787` 单位应为“行”，§S1c 原字已随之更正）、M2（冻结前提过期，流程项，按不重写卡处理）、O1（SH-124-S0 未落地，范围外，交 REQ/所有者） |
| 门禁 | 见下（本工作树 `issue/sh123edit`，HEAD `eefa266f`，签收实跑） |
| 签收 | EDITOR（2026-11-29，非作者）：只追加本段、更正 §S1c 的单位笔误；不改 `状态口径`、DEV 段判据与 §验收，不改源码/版本/seed/文档；未 push、未打 tag |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3926 relative links in 486 files, 2038 fragment(s) in 867 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (331 issues; open=4 verified=310 rejected=13 deferred=2 superseded=2)
```

### 未覆盖（签收边界）

- 未重跑 `check-all` / `check-ast` / `check-seed` / `check-goldens-ast`；S1a–c 的逐字节与计数证据引用 REV 报告 §2–§5，本次签收只复跑 `check-docs`、`g1`、`g6`。
- 未在 Linux/x86-64、QEMU、dist 产物复核，未跑 sanitizer（同 REV §6）。
- 未复跑每一个片提交的完整门禁；仅核三提交的祖先关系与路径集合。
- 未改 readability-120 §4.3 的“98,787 字节”（M1 文档侧）与 L2063/L2069 的过期行号；issue 侧只把 §S1c 单位改为“行”，文档侧留给 DEV/REQ 下一片。
- 未把 S1c 记为新的 realloc 下降；D2 残余 20 处（含唯一的 `ptype`/`pann` 并行对）仍以 `open` 跟踪。
- 未 push、未打 tag；未改源码/版本/seed/文档。

## 处置（DEV，2026-11-29，S1c2：D2 残余 `ptype`/`pann` 行块）

> 分支 `issue/sh123d2`；单提交（本文件同批）。**不改 `status` 字段**，留 `open` 待 REV
> 复核；不改版本/tag，不 push。

- **改动**：`Symbols.h.ct` 的 `MethodSig` 去掉 `const char **ptype` /
  `char *pann` / `pcap` 三条并行列，改为 `struct MethParam { type; ann }` 的
  `Vec` 行块（`MethodSig.pset → MethParamSet { Vec<struct MethParam> rows }`）；
  `nparams` 仍是 live count，`ensure_meth_param_capacity` 的 CAP_LIMIT / OOM /
  越界消息不变，该表 `realloc` 2 → 0。新增 `MethodSig::type_at` / `ann_at` /
  `has_params` / `set_param`，11 个源文件的 53 + 25 个引用站点（issue 口径；
  `MethodSig` 直接读写 45 + 21 处）全部迁移；泛型实例克隆按 R5 `fn_copy_row`
  的 detach + 深拷贝形状。
- **计数**：`realloc(` 87 → **85**（`Symbols` 20 → 18），`calloc(` 52 → 53，
  `snprintf(` 285 → 285；源码 LOC 82,647 → 82,717（+70，`Symbols.h.ct` +65）；
  `bootstrap/ct-ast/Symbols.c` `code` 长行 76 → **73**，`Parser.c` 370 → **369**，
  全部生成 C `code`/`all` 2,955/3,008 → **2,951/3,004**；发射 C 98,638 → 99,149 行
  （仅 `.c`，p88 live pin 同批校准）。
- **门禁**：`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；`check-ast` 1785/1/6
  （唯一失败是 `p88_metrics` 的 live pin，校准后 9/0，见
  [readability-120 §4.4](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md#44-s1c2d2-ptype--pann-行块2026-11-29)）；
  `check-seed` 两轮逐字节 + 手改负例红；`check-warnings` 0；`check-docs` OK；
  `g1/g6/g8` 绿（提交后复跑）。生成 C 用户语料逐字节不变，语法/诊断/ABI 未改。

## 处置（REV 复核 → `verified`，EDITOR 落库，2026-11-29）

> 依据两份 REV 独立复核：[S1a/S1b/S1c 复核](../../docs/reviews/2026-11-29-sh123-s1-rev.md) §8 判
> **S1a verified / S1b verified / S1c verified（no-op；冻结前提过期）**；
> [S1c2 复核](../../docs/reviews/2026-11-29-sh123-s1c2-rev.md) §7 判 **S1c2 verified**，并在同表
> 给出“**SH-123 可转 verified**”的判定及其两个前置：§5 O2 的**切片授权落库**与 O5 的**残余边界记录**。
> 本段落库 `verified`：O2 由 EDITOR 在 card §7.1 追加第 `3+` 行（effort `M`、依赖 S1c、提交
> `2b4ffda2`）完成；O5 由下表“不改理由”一行完成。状态字段的机械改写由 EDITOR 代 REV 执行，
> 判定本身出自上述两份 REV 报告，非 EDITOR 自判。

| 片 | 结论 | 提交 | 关键证据 |
| --- | --- | --- | --- |
| S1a 规则与基线 | verified | `1b357f26` | 120 列规则（`code` = 排除每文件第 1 行 banner）+ 148 文件基线 TSV；`code` **2,956**（`.c` 2,882 + `.h` 74）；`Symbols.c` 76 / `EmitExpr.c` 171；`git diff cccb4c3a 1b357f26 -- bootstrap` 为空 |
| S1b D3 `snprintf` | verified | `b0ba5195` | **7 处改完**（`index_row_check` 的 `kind` 改 `const char **`，3 个调用点同步）+ **59 处逐项不改理由**；全仓 `snprintf` 292→**285**（`Pkg.h.ct` 43→36）；新旧 seed 编译器 30 次 `ct index verify` + 2 例 `ct get` + pkg17/pkg18 逐字节；`check-ast` 1786/0/6 |
| S1c D2 三表 | verified（**no-op**） | `1e80004e` | `funcs`/`vars`+scope/`structs` 已由 R5 `9a0312a0`、R6 `3026f9bb`、R7 `233727d5` 在冻结提交 `cccb4c3a` **之前**迁成 `Vec` 行块；本片 0 代码改动，`realloc(` 87→87；**−9 记 R5–R7，不记入 S1c 交付** |
| S1c2 D2 `ptype`/`pann` | verified | `2b4ffda2`（`issue/sh123d2` 同补丁 `0ceb98ec`） | 唯一剩余并行对 `MethodSig.ptype` + `pann`（+`pcap`）→ `MethParamSet{ Vec<struct MethParam> }`；`realloc(` 87→**85**（`Symbols` 20→18、该表 2→0）；`Symbols.c` `code` 76→**73**、`Parser.c` 370→369；`check-all` 8/8、`check-seed` 两轮、`check-ast` 1786/0/6、`check-warnings` 629/0、`check-goldens-ast` 25/25、sanitizers 700/0；`test/cases` 25/25 与 `test/ast/errors` 358/358 诊断逐字节 |

### 不改理由与边界（不是待办）

- **18 处 D2 单块 `ensure_*_capacity`：不改。** 走 `Vec<T>` 只把 `realloc` 调用搬进 `Vec`，不改错误路径与生成行为；
  这 18 处都是“一个 ensure 只动一个行块”，**不存在旧 D2 的“第二次 `realloc` 失败后并行块不同步”故障**。
  唯一的并行对（`ptype`/`pann`）已由 S1c2 清零，故 D2 不再有并行数组故障项。
  逐项表见 [readability-120 §4.3](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md#43-s1cd2-realloc-表一组funcs--vars--structs2026-11-29)。
- **`EmitExpr.c` 171 行长行（`code` 口径；`all` 172）：不改，由 120 列规则管理。**
  [readability-120](https://github.com/samxxu/ct-governance/blob/main/docs/planning/readability-120.md) 定 `target` 只降不升（R4）、“行为优先”（R5）；
  171 是 S1a 冻结基线，本 issue 只要求“有基线/目标、不静默增长”，**不按 clean 签**，也不把未清零的长行算作已降级。
- **S1c 的 D2 残余口径**：S1c 与 S1c2 的 `realloc` 下降不重复记账——S1c 的 −9 归 R5/R6/R7，S1c2 的 −2 归 S1c2。

**门禁末行（落库后实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3960 relative links in 488 files, 2071 fragment(s) in 869 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (331 issues; open=2 verified=312 rejected=13 deferred=2 superseded=2)
```

### 未覆盖（落库边界）

- 本次只实跑 `check-docs`、`g1`、`g6`；`check-all` / `check-ast` / `check-seed` / `check-goldens-ast` / sanitizer
  的逐字节与计数证据引用 REV 报告 §4–§5，未在本次落库会话重跑。
- 未在 Linux/x86-64、QEMU、dist 产物上复核；未跑 nightly / tsan（同两份 REV 的未覆盖声明）。
- 未改源码 / seed / 版本 / tag；未改 card §6 的 E-V3 判据与版本字段；未 push、未打 tag。
- 未改本 issue 的标题（仍写 `54 / 159` 与“D2/D3 未清零”的历史表述）与 REQ 2026-11-29 的 `状态口径` 段；
  本次状态以 front-matter `status: verified` 与本段为准。
