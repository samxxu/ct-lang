# DOC-106 · 英文文档镜像体系与入口层（EN-0 / EN-1 / EN-2）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像 + 门禁） |
| 定性 | 文档新增（并行英文镜像）+ 门禁扩展 |
| 严重度 | **High** |
| 锚点 | `f67acc02`（2026-11-28；行数统计在 `73119a33` 树上执行，此后两条提交只动 issues/reviews） |
| 依据 | 所有者 2026-11-28 裁定**方案 B**；清单与筹划见本文 §1–§3 |
| 状态 | open |
| 负责人 | DEV（译写/门禁）；EDITOR（编排/签收）；REV（抽查）；ARCH（术语英译） |
| 处置证据 | 待交付；交付后在此登记提交与门禁末行 |
| tag 前置 | **是**（所有者 2026-11-28 方案 B：tag 前做到入门层） |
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

其余 7,854 行（spec / 实践 / 生态 / 工具）见 [DOC-107](doc-107-english-docs-reference-backlog.md)，**不阻塞 tag**。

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
