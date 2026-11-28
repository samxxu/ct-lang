# DOC-106 · 英文文档镜像体系与入口层（EN-0 / EN-1 / EN-2）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像 + 门禁） |
| 定性 | 文档新增（并行英文镜像）+ 门禁扩展 |
| 严重度 | **High** |
| 锚点 | `f67acc02`（2026-11-28；行数统计在 `73119a33` 树上执行，此后两条提交只动 issues/reviews） |
| 依据 | 所有者 2026-11-28 裁定**方案 B**；清单与筹划见本文 §1–§3 |
| 状态 | verified |
| 负责人 | DEV（译写/门禁）；EDITOR（编排/签收）；REV（抽查）；ARCH（术语英译） |
| 处置证据 | 交付 `f79f76c5`（EN-0/EN-1，`issue/en0`；REV 核对的同树等价 `47bc07ae`，树 `1bdce13c`）、`b92dfc05`（EN-2，`issue/en2`；REV 同树等价 `6ce5756d`，树 `632c24ba`）；复核报告 [2026-11-29-doc-106-rev.md](../../docs/reviews/2026-11-29-doc-106-rev.md)（REV，非作者，EN-0/1/2 全过，DOC-106 判 `verified`，未过项 0，3 条非阻塞观察）；门禁末行 `check-docs: OK (3825 relative links …)`、`g1: OK (12 active phase cards: …)`、`g6: OK (329 issues; open=4 verified=308 …)`（原文见文末 EDITOR 签收段）；范围例外 O1：EN-2 为满足 §2.3 改了 3 份中文第 3 行切换行与 `README.en.md` 4 条链接，不改中文事实（见文末「范围例外」）；EDITOR 签收 2026-11-29（非作者，只落状态与证据） |
| tag 前置 | **是**（所有者 2026-11-28 方案 B：tag 前做到入门层；**2026-11-29 更新**：[DOC-107](doc-107-english-docs-reference-backlog.md) 的其余 7,854 行同样 tag 前完成，即全量 12,591 行） |
| blocked-by | `tutorial.en.md` 依赖 [DOC-102](doc-102-tutorial-entry-structure.md)；`README.en.md` 归 [DOC-101](doc-101-readme-first-impression.md)。EN-0 与 `guide-for-c-programmers.en.md` 可立即开工 |

## 1 事实（已核实，2026-11-28）

消费者文档共 **25 份中文、12,591 行、811 处内部链接**（统计命令见 §6）。英文现状：

| 项 | 事实 |
| --- | --- |
| 已有英文 | 仅根 [README.en.md](../../README.en.md)，**103 行** |
| 该文件状态 | 已漂移：仍写 `gcc selfhost/l0/ctc.c`、默认路径 "no type checking"、11 hard gates、"Documentation other than this file is Chinese-only"；历史上曾近千行（旧 issue 引 `:953`） |
| 其余 24 份 | **全部无英文** |
| 代码片段 | 语言中立：`docs/snippets/README/` 10 个 `.ct` + 2 个 examples 源（共 12 片段源），注释按 AGENTS 用英文、DOC-96 要求逐字节一致 → **英文文档复用同一批片段，零重复维护** |
| 现行禁令 | [AGENTS.md §0.4 文档语言](../../AGENTS.md#04-文档语言项目加严)：英文仅 `README.en.md`，其他文档不得保留 `## English` 段（`grep` 门禁）。**并行文件不触发该 grep**，只有文内英文段触发 |

## 2 已定方案（所有者 2026-11-28 选 B，以下为施工口径）

### 2.1 布局：同目录并行文件 `foo.en.md`

- 不建 `docs/en/` 树。理由：与 `README.en.md` 现状一致；811 处相对链接与 tutorial 60 个锚点改动最小；中英改动在 diff 里成对出现，漂移易查。
- 根 README 沿用现有文件名 `README.en.md`。

### 2.2 权威关系

- **中文 normative，英文 informative**；冲突以中文为准，英文文件头必须写明这一句。
- **AI 代理仍只读中文**（AGENTS 保留该条）；英文仅供人类阅读。

### 2.3 链接规则

1. 顶部切换行：中文 `> 中文 · [English](foo.en.md)`；英文 `> English · [中文](foo.md)`。根 README 沿用现有形态。
2. 英文文件内链接**优先指向 `.en.md` 兄弟**；该兄弟不存在时回落到中文原文，链接文本后加 `（中文）`。**不允许死链**。
3. `#fragment` 用目标文件**真实标题的 slug**：中文目标用中文 slug，英文目标用英文 slug。跨语言链接不得带对方的锚点。
4. 英文文件**不写 `## English` 段**，现行 `grep` 禁令继续有效。

### 2.4 术语唯一来源

- [glossary.md](../../docs/glossary.md) 增加 **`英文` 列**（术语 → 英译唯一对照），成为译写与抽查的唯一依据。
- **glossary 是双语单文件，不生成 `glossary.en.md`**（白名单例外，登记在 EN-0 的门禁白名单里）。理由：术语表一旦分成两份必然漂移。

## 3 交付批次（本 issue = EN-0 / EN-1 / EN-2）

| 批 | 内容 | 目标文件 | 行 | 前置 |
| --- | --- | --- | --- | --- |
| EN-0 | 基础设施与门禁（见 §4） | `AGENTS.md`、`docs/README.md`、`docs/glossary.md`、`test/docs/check-docs.py` | — | 无（可立即开工） |
| EN-1 | 入口层 | `docs/README.en.md`(179)、`examples/README.en.md`(203)、`lib/core/README.en.md`(191) | 573 | EN-0 |
| EN-2 | 入门层 | `tutorial.en.md`(2,502)、`guide-for-c-programmers.en.md`(575)、`c-interop-semantics-matrix.en.md`(60，guide 的附录必须同批) | 3,137 | `tutorial.en.md` 须在 DOC-102 定稿后译；guide 及附录可随时 |
| — | 根 README | `README.en.md` 完整镜像 | 727 | **归 DOC-101**，本 issue 不重复计工 |

其余 7,854 行（spec / 实践 / 生态 / 工具）见 [DOC-107](doc-107-english-docs-reference-backlog.md)，
**同属 tag 前置**（所有者 2026-11-29 更新：25 份全量英文在 v1.2.0 tag 前完成）。

## 4 EN-0 任务清单（其他批次全部依赖）

1. **AGENTS 语言块改写**：`§0.4 文档语言`（第 547–549 行）由"英文仅 `README.en.md`"改为
   "英文为并行镜像 `X.en.md`（`README.en.md` 沿用原名）；中文 normative、英文 informative；AI 代理只读中文"；
   原 `grep '^#{2,3} .*English'` 判据**保留**（并行文件不触发，文内英文段仍红）。
2. **`docs/README.md` 文档约定 #1**（第 157 行）同步改写，口径与 AGENTS 一致；同时头行第 9 行的
   "英文仅根 `README.en.md`" 一并更新。
3. **glossary 增 `英文` 列**：覆盖现有全部术语；由 ARCH 出英译、EDITOR 签收后冻结，之后译写不得自造译名。
4. **`check-docs.py` 新增断言**（并入现有脚本，不新建门禁脚本）：
   - **成对**：存在 `X.en.md` ⇒ `X.md` 顶部有指向它的切换行，反向亦然；
   - **结构对齐**：英文文件的 `#` 一级标题数、`##` 章节数不少于中文；`##` 级差 >1 需白名单登记；
   - **链接**：相对链接可解析、fragment 命中（复用现有能力）；
   - **片段同源**：英文块引用与中文**完全相同**的 `// source:` 路径，禁止出现英文片段副本；
   - **白名单**：`glossary.en.md` 豁免（§2.4）；
   - **`ct` 命名棘轮**：`ct_is_active()` 增加 `rel.endswith(".en.md") → False`，并补 `--selftest` 用例。
5. **`docs/snippets` 不新增**：英文文档一律复用现有 12 个片段源及 `.expected.out`。

## 5 验收

1. `python3 test/docs/check-docs.py` 与 `--selftest` OK（含 §4.4 全部新用例）；
2. 每份英文文件：顶部切换行、权威声明、无 `## English` 段、无死链/死锚点；
3. EN-1 + EN-2 的英文内链目标要么是对应 `.en.md`，要么是带 `（中文）` 标记的中文原文——REV 抽样 20 条链接核对；
4. REV 抽查 3 条内容：术语与 glossary 英文列一致、代码块可原样运行（输出与 `.expected.out` 一致）、事实与中文原文无矛盾；
5. `bash tools/check.sh g6` OK；英文文件不新增 issue 状态词。

## 6 复现命令（统计口径）

```console
$ wc -l README.md docs/*.md docs/diagnostics/codes.md examples/README.md lib/core/README.md
$ grep -rho '// source: [^ ]*' README.md | sort -u | wc -l   # 12
$ grep -rlE '^#{2,3} .*English' --include='*.md' . | wc -l   # 0
```

## 7 不做

- 不改编译器、测试、seed、版本号；不改根 `README.md`/`README.en.md`（DOC-101）；不改 `tutorial.md`（DOC-102）；
- 不译 spec、实践、生态、C 互操作与工具（DOC-107）；
- 不 push、不打 tag；不为凑绿放宽 `## English` 禁令。

## 8 关联

- [DOC-101](doc-101-readme-first-impression.md)（`README.en.md` 完整镜像）、
  [DOC-102](doc-102-tutorial-entry-structure.md)（`tutorial.en.md` 的源）、
  [DOC-107](doc-107-english-docs-reference-backlog.md)（其余批次）、
  [DOC-105](doc-105-docs-structure-scan.md)（IA 检查表）。

## 9 进度登记（REQ，2026-11-28）

### EN-0.3 glossary 英文列：已交付，待 EDITOR 签收

| 项 | 内容 |
| --- | --- |
| 提交 | `a0b48d70`（`docs/glossary.md`，ARCH 出译） |
| 规模 | 10 张术语表（§0–§8、§10）插入 `英文` 列；**194 个术语行**，无空值、无重名 |
| 不动项 | `## 9 易混淆术语对照` 未改；11 个 `##` 编号标题、全部中文列、链接、行序逐字节未变（REQ 复核：去英文列后与 `HEAD` 逐行 0 差异，300 行对 300 行） |
| 口径 | 头部追加一行：英文列为 informative、中文为准；关键字/命令/路径/类型名不译 |
| 门禁 | `check-docs: OK (3800 links / 479 files)`；`--selftest` 6 cases OK |
| 待办 | EDITOR 签收后即冻结，`tutorial.en.md` 等译写以本列为准 |

**ARCH 登记的 2 处中文歧义（未改，待裁定，不阻塞译写）**：① §0「Ct（单入口）」与 §4「单入口 `ct`」同一形态两处登记；② §5「测试套件（runner）」名指 `test/run.sh`（已按 `test runner` 译）。两者都属术语表结构变更，需单独裁定，不在本 issue 内动。

## 10 签收（EDITOR，2026-11-28）

### 10.1 判定

**无条件通过**。机械核验四条全绿，194 条术语全部有英文值、无汉字、列未错位；原「有条件通过」的唯一待修项（§8 两格美式 `license`）**已由 ARCH 于 `c2f63e30` 关闭**（改为英式 `licence`），复核确认后转无条件通过。

### 10.2 证据

| 项 | 内容 |
| --- | --- |
| 交付提交 | `a0b48d70`（父 `b944207b`）；`git show --name-only` 仅 `docs/glossary.md`；`+215 / −214` |
| 关闭提交 | `c2f63e30`（2 insertions / 2 deletions，仅英文列） |
| 规模 | 术语数据行 **194**（§0:5 · §1:72 · §2:12 · §3:31 · §4:15 · §5:17 · §6:16 · §7:17 · §8:3 · §10:6）；§9 的 24 条对照行未改 |
| 表数 | 10 张（§0–§8、§10 插 `英文` 列）；§9 仍 2 列；`grep -c '^## [0-9]'` = `11` |
| 核验 1 · 原内容零改动 | `diff count: 0; line counts equal: True`（父 300 行，去英文列与新增注记行后 300 行） |
| 核验 2 · 列完整性 | `table lines checked: 240; bad column count: 0` |
| 核验 3 · 无空值/无遗漏 | `term rows (excl. §9): 194 (expect 194)`；`empty English cells: 0` |
| 核验 4 · 英文列无中文 | `CJK in English column: 0` |
| 命令 1 末行 · `git show --stat a0b48d70` | ` 1 file changed, 215 insertions(+), 214 deletions(-)` |
| 命令 2 末行 · `check-docs.py \| tail -2` | `design window: ok (73/12)`（上一行 `check-docs: OK (3800 relative links in 479 files, …47 diagnostic code(s))`） |
| 命令 3 末行 · `check-docs.py --selftest \| tail -1` | `readme-snippet selftest: OK (6 cases)` |
| 命令 4 · `grep -c '^## [0-9]' docs/glossary.md` | `11` |

核验脚本置于 `/tmp/verify_glossary.py`（未入库）：按 `(?<!\\)\|` 切分单元格、剥掉新增第 2 列（§9 不剥）后与 `b944207b:docs/glossary.md` 逐行比对。

### 10.3 抽查记录

抽查覆盖 **§0–§8、§10 全部 10 张表**，逐条比对 194 条，其中重点复核 60 条（含所有者点名的全部高风险项）。确认无误的关键译名示例：

- `特征（trait）` → `trait`（非 feature）；`接口值` → `interface value`，§1 与 §2 `interface value type` 全表统一。
- `装箱` / `派发` → `boxing` / `dispatch`；`闭包` / `跳板` → `closure` / `trampoline`。
- `析构胶水` → `drop glue`；`常量键折叠` → `constant-key folding`；`接口值下标` → `interface subscript`。
- `契约包` / `平台包` → `contract package` / `platform package`；`包根` / `单元树根` → `package root` / `unit-tree root`；`棘轮` → `ratchet`；`探针` → `probe`；`方言` → `dialect`。

不译项原样保留：§0 `lib/core vs std`、§1 `self`、`match`、`Option / Result`、`Str` / `String`、`impl block`、`use clause`、`static trait` 等，未被意译。拼写风格（§3 `artefact banner`、§6 `behavioural equivalence`、§8 `compiler licence` / `licence identifier`）均为英式，一致。

### 10.4 冻结声明

自本次签收起，`docs/glossary.md` 的 `英文` 列是**英文文档的唯一术语来源**。此后 EN-1 / EN-2 及 DOC-101 / DOC-102 / DOC-107 的译写，凡遇到本表已收术语一律照用；需要新译名时，**先改 glossary（ARCH 出译、EDITOR 签收）**，不得在译文中自造译名。中文 normative、英文 informative 的关系不变，冲突以中文为准。待修项已于 `c2f63e30` 关闭，**无条件冻结已生效**。

### 10.5 待 ARCH 修订

| 位置 | 当前值 | 建议值 | 理由 |
| --- | --- | --- | --- |
| §8「编译器许可」（`docs/glossary.md:259`） | `compiler license` | `compiler licence` | 本仓英文取英式（`licence` / `artefact` / `behavioural`；§7 清单键为 `licence`），`license` 是美式名词拼写 |
| §8「许可标识」（`docs/glossary.md:261`） | `license identifier` | `licence identifier` | 同上，且需与 §7 / [package-guide](package-guide.md) 的 `licence` 口径一致 |

已关闭：`c2f63e30`（2 格改英式 `licence`，diff 仅 2 行）

### 10.6 备注（不阻塞）

- `位置式初始化` / `指定初始化` → `positional / designated initialization`：`-ization` 属牛津拼写，且与 C 标准 `initializer` 一致；本仓 `-ise/-ize` 混用，不判为不一致。
- `单元树根` → `unit-tree root` 的连字符与任务口径 `unit tree root` 略有差异，语义无误，属措辞偏好。
- `自动释放（AutoDrop）` → `AutoDrop` 直接给机制名、未给 "automatic release"；因括号内即机制名，可接受。
- 已确认 §9 登记的两处中文歧义（§0/§4「Ct 单入口」重复登记、§5「测试套件」名实指向 `test/run.sh`）在交付中未被顺手改动；本签收不含术语表结构变更。
- 若所有者认为 §8 的 `license` 为 SPDX 语境有意保留，可书面裁定豁免，则 §10.1 转为无条件通过、§10.5 撤项。

## 11 处置（EDITOR 签收，2026-11-29，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-29-doc-106-rev.md](../../docs/reviews/2026-11-29-doc-106-rev.md)（§0 判据 1–19 全过、判据 20 由本段闭合；结论 `verified`，未过项 0；§7 记 3 条非阻塞观察）。
> EDITOR 只落状态与处置证据，不改正文判据，不改 `tag 前置` / `blocked-by` / §3 批次范围。
> 本 issue §7「不做」与 EN-2 的实现存在范围冲突，已作为**范围例外**登记在下文，不改变验收结论。

| 项 | 落点 |
| --- | --- |
| 实现提交（EN-0/EN-1） | `f79f76c5`：`docs(en): DOC-106 EN-0/EN-1 英文镜像基础设施与入口层`（8 文件，1013+/14−）：`AGENTS.md` §0.4、`docs/README.md`、`test/docs/check-docs.py` 第 20 条断言与 16 个自检用例、3 份入口 `.en.md` |
| 实现提交（EN-2） | `b92dfc05`：`docs(en): DOC-106 EN-2 入门层英文镜像（tutorial/guide/matrix）`（8 文件，3695+/11−）：`tutorial.en.md` 2956 行、`guide-for-c-programmers.en.md` 649 行、`c-interop-semantics-matrix.en.md` 79 行；3 份中文第 3 行切换行；根 `README.en.md` 与 `docs/README.en.md` 各 4 条链接改指新兄弟 |
| 同树等价提交 | `47bc07ae`（树 `1bdce13c` = `f79f76c5` 树）、`6ce5756d`（树 `632c24ba` = `b92dfc05` 树）：REV 报告核对的是这两个提交（工作树 `issue/en2rev`），与本工作树 `issue/en2edit` 逐字同树，仅提交元数据不同 |
| 复核报告 | [docs/reviews/2026-11-29-doc-106-rev.md](../../docs/reviews/2026-11-29-doc-106-rev.md)（REV，非作者；§1 EN-0、§2 EN-1、§3 EN-2 逐条核对，§5 术语/事实/实跑，§6 门禁，§8 未覆盖声明） |
| 门禁末行 | 见下（本工作树 `issue/en2edit` 上签收实跑） |
| 签收 | EDITOR（2026-11-29，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | tail -1
check-docs: OK (3825 relative links in 482 files, 1944 fragment(s) in 861 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 4 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 395 EN link(s) in 7 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (329 issues; open=4 verified=308 rejected=13 deferred=2 superseded=2)
```

### 范围例外（登记）：EN-2 触达 §7「不做」清单

REV §7 O1：§7 写「不改根 `README.md`/`README.en.md`（DOC-101）；不改 `tutorial.md`（DOC-102）」，但 EN-2 为满足 §2.3 的切换行与兄弟链接规则实际触达 4 份文件。EDITOR 登记如下，**不构成 EN-2 内容缺陷**：

- **三份中文原文第 3 行**：`docs/tutorial.md:3`、`docs/guide-for-c-programmers.md:3`、`docs/c-interop-semantics-matrix.md:3` 各只把 `> 中文` 改为 `> 中文 · [English](X.en.md)`；`git show 6ce5756d -- <三份>` 的差异只有这 3 行，正文逐字未动；不改则 `check-docs` 报 `top switch line ... missing`。
- **根 `README.en.md` 4 条链接**（`:64`、`:168`、`:170`、`:191`）：`docs/tutorial.md` → `docs/tutorial.en.md`、`docs/guide-for-c-programmers.md` → `.en.md`、`docs/c-interop-semantics-matrix.md` → `.en.md`；不改则 `check-docs` 报「有 `.en.md` 兄弟却链中文」。
- **边界**：只动切换行与链接标签/目标，**不改中文事实**、不改根 `README.md` 正文；`README.en.md` 的其余正文（完整镜像）仍归 DOC-101。`docs/README.en.md` 的 4 条入口链接属 EN-1 镜像自身，不在本例外内。
- **裁定**：属 §2.3 与 §7 的口径冲突，按 REV 建议登记范围例外；EDITOR 据此签收，不把冲突记为 EN-2 未过项，也不放宽 §7 的其余条目。

### 观察项（不改判据）

1. **O2（措辞纯 nit，不阻断）**：6 处链接的标签仍写中文文件名、目标已是 `.en.md`：`docs/README.en.md:9`、`:31`、`:48`、`:75`、`:77`，`docs/tutorial.en.md:2947`。链接可达，改标签不影响门禁；留待后续英文轮次。
2. **O3（本段闭合）**：原文「处置证据」为「待交付」，现回填两条实现 sha、同树等价提交、REV 报告与本轮门禁末行；G6 只校验非空，本 issue 按 5.4 的状态证据要求补齐。

### 未覆盖（引用 REV §8，不重跑）

- 未逐句审校英文文风（语法/措辞/行文质量）；未逐块执行 105 + 24 个代码块（代码块与中文逐字节相同，独立实跑 4 块）；未复核 DOC-101 根 `README.en.md` 正文与 DOC-107 范围；未跑 `selfhost/check-all.sh` 的 13 道硬门禁、G5 红证、G7 / G8 / G9；未做浏览器渲染验证。
- 本轮签收只复跑 `check-docs`（含 `--selftest`）、`g1`、`g6`；`g4` 以 REV §6 实跑为据；`spec pin` 在外部主规范不在场时显式 skip，按 G9 口径不红。
