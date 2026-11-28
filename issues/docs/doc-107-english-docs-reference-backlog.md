# DOC-107 · 英文文档参考/实践/生态/工具批次（EN-3 … EN-6，v1.2.0 tag 前置）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像 · 参考/实践/生态/工具） |
| 定性 | 文档新增（并行英文镜像） |
| 严重度 | **Medium** |
| 锚点 | `7354a8b5`（2026-11-29；17 份源文件行数复核实测 7,854 行） |
| 依据 | 所有者 2026-11-28 裁定方案 B（tag 前做到入门层）；**所有者 2026-11-29 更新：本卡全部批次改为 v1.2.0 tag 前置**——25 份消费者文档的英文镜像全部在 tag 前完成 |
| 状态 | verified |
| 负责人 | DEV（译写）；EDITOR（编排/签收）；REV（抽查）；ARCH（术语） |
| 处置证据 | S1 `04001c3e`、S2 `68685f08`、S3 `cfba3bdc`、S4 `65d59cfd`、S5 `d1723de8`；S5 复核修复 `193dc264`（P1-1 缺失 bullet、P2-1/P2-2 表格/列表与 README 入口）；复核报告 [2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)（REV，非作者，S1–S5 与整体均判 `verified`，未过项 0；初版 1 P1 + 2 P2 已由 `193dc264` 修复并复核）；门禁末行 `check-docs: OK (3919 relative links in 485 files, …)`、`g1: OK (12 active phase cards: …)`、`g6: OK (331 issues; open=4 verified=310 …)`（原文见文末 EDITOR 签收段）；EDITOR 签收 2026-11-29（非作者，只落状态与证据） |
| tag 前置 | **是**（所有者 2026-11-29 更新：1.2 之前完成；含 EN-3 spec 与 EN-4/5/6） |
| blocked-by | **已满足**：[DOC-106](doc-106-english-docs-parity.md) 的 EN-0 门禁已落地（`47bc07ae`），EN-1/EN-2 已交付并 `verified`（`fc9de2ea`）；`language-spec.en.md` 的中文基线已由 DOC-103 `verified` 冻结；布局/链接/权威口径沿用 DOC-106 §2 与 AGENTS §0.4 |

## 1 范围

| 批 | 内容 | 目标文件（行） | 合计 |
| --- | --- | --- | --- |
| EN-3 | 语言参考 | `language-spec.en.md`(4,127) | 4,127 |
| EN-4 | 实践 | `bindings-and-patterns.en.md`(830)、`memory-guide.en.md`(615)、`construction.en.md`(228)、`polymorphism.en.md`(225)、`patterns.en.md`(205)、`closure-conventions.en.md`(166)、`idioms.en.md`(162) | 2,431 |
| EN-5 | 生态/包 | `package-guide.en.md`(355)、`package-coding-conventions.en.md`(189)、`std-catalog.en.md`(87)、`ct-pkg-index.en.md`(78)、`ct-pkg.en.md`(55) | 764 |
| EN-6 | 工具 | `c-shim-contract.en.md`(226)、`dist.en.md`(113)、`diagnostics/codes.en.md`(109)、`llm-guide.en.md`(84) | 532 |

合计 **7,854 行 / 17 份**（原写 18 份为台账笔误；本表 EN-3…EN-6 文件清单实为 17 份，REV §2.1 复核一致）。加上 DOC-106 的 3,710 行与 DOC-101 的 `README.en.md` 727 行、
glossary 英文列 300 行，即 25 份消费者文档全覆盖（12,591 行）。

## 2 排期（REQ 2026-11-29，按建议顺序切 5 片）

前置已满足：EN-0 门禁落地（DOC-106 `verified`），本卡无阻塞。

| 片 | 交付物 | 行 | 前置 | 执行方 | 状态 |
| --- | --- | --- | --- | --- | --- |
| S1 | `idioms.en.md`(162)、`llm-guide.en.md`(84) | 246 | 无 | DEV | ✅ `83aa9305` |
| S2 | `package-guide.en.md`(355)、`package-coding-conventions.en.md`(189)、`std-catalog.en.md`(87)、`ct-pkg-index.en.md`(78)、`ct-pkg.en.md`(55) | 764 | S1 | DEV | ✅ `4061e587` |
| S3 | `c-shim-contract.en.md`(226)、`dist.en.md`(113)、`diagnostics/codes.en.md`(109) | 448 | S2 | **DEV 子 Agent（REQ 起）** | ✅ `cfba3bdc` |
| S4 | `bindings-and-patterns.en.md`(830)、`memory-guide.en.md`(615)、`construction.en.md`(228)、`polymorphism.en.md`(225)、`patterns.en.md`(205)、`closure-conventions.en.md`(166) | 2,269 | S3 | **DEV 子 Agent（REQ 起）** | ✅ `65d59cfd` |
| S5 | `language-spec.en.md` | 4,127 | S4 **+ [DOC-108](doc-108-clear-language-wrapper-sections.md)** | **主 DEV（所有者派）** | ✅ `d1723de8`（修复 `193dc264`） |

合计 7,854 行 / 17 份，与 §1 一致。

**执行分工（所有者 2026-11-29 选方案 C）**

- **S1 / S2 / S3 / S4 已完成**（`83aa9305`、`4061e587`、`cfba3bdc`、`65d59cfd`），当前 **23 个英文镜像**；
- **S3 / S4 交 REQ 起的 DEV 子 Agent**：2,717 行、机械度高、文件集互不重叠；
- **S5（spec）留给主 DEV 手写**：4,127 行、术语与结构判断最重，且英文 `#`/`##` 标题数**不得少于中文**
  （`check-docs` 硬断言，合并小节即红），值得用最强写手；
- **S5 前置新增 [DOC-108](doc-108-clear-language-wrapper-sections.md)**：`language-spec.md` 有一个 `## 中文`
  空包装节，S4 已暴露同类问题（英文镜像去包装、中文未去，两侧结构分叉）；不先清掉，S5 译的是即将改动的结构。
- **交接点**：S3 完成后 S4 与 S5 可并行（文件集不重叠）；但 S5 的**整片验收**必须等 S4 也在同一树内，
  以便一次跑全量 `check-docs`。

**排期理由与判据**

1. **S3 先做**：三份工具文档最短、术语已由 S1/S2 验证，用来把子 Agent 的交付流程跑顺；
2. **S5 最后**：不是等人（spec 中文基线已由 DOC-103 冻结），而是它 4,127 行、英文须逐条对齐 194 条术语，
   放在长文验证过一轮之后再译，返工面最小。
3. **每片独立提交**，提交信息带片号（如 `docs(en): S3 tooling docs`）；片末必须 `check-docs` OK
   （成对 / 结构 / 链接 / 片段同源四条断言），并在 `docs/README.md` 补该片英文入口。
4. 片内文件可再拆提交，但**一片的验收必须整片过**，不允许半片留待下片。

## 3 要求

与 DOC-106 §2 完全一致，不得自定第二套规则：

- 并行文件 `foo.en.md`；顶部切换行；中文 normative、英文 informative；
- 英文内链优先 `.en.md`，缺失回落中文并标 `（中文）`；fragment 用目标真实 slug；
- 不写 `## English` 段；复用现有 `docs/snippets` 片段源，不建英文副本；
- 每批完成后在 `docs/README.md`（或 EN 索引）补该英文文件的入口，避免"有文件没入口"。

## 4 验收

1. `python3 test/docs/check-docs.py` + `--selftest` OK（DOC-106 §4.4 的成对/结构/链接/片段断言对本批同样生效）；
2. 术语与 `glossary` 英文列一致（REV 抽样，spec 与 tutorial 的同一术语译名必须相同）；
3. 代码块原样可运行，输出与片段 `.expected.out` 一致；
4. 每个英文批次都在索引里有入口，且 `check-docs` 统计的相对链接数与文件数同步增长。

## 5 不做

- 不改编译器、测试、seed、版本号；
- 不为英文重写中文判据；发现中英矛盾时**改英文、报中文**（中文权威，必要时另开文档 issue）；
- 不 push、不打 tag。

## 6 处置（EDITOR 签收，2026-11-29，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)：§0 结论 S1–S5 与 DOC-107 整体均 `verified`，未过项 0；初版（`1cfd89ca`）1 项 P1 + 2 项 P2 已由 `193dc264` 修复，§4 逐项复核通过。
> EDITOR 只落 `状态` 与 `处置证据`、修正 §1/§2 的「18 份」台账笔误（实为 17 份）、回填 §2 的 S3/S5 状态，并追加本段；不改正文判据，不改 `tag 前置` / `blocked-by` / §1–§5 范围。

| 项 | 落点 |
| --- | --- |
| S1 | `04001c3e`：`docs(en): DOC-107 S1 英文镜像 idioms / llm-guide`（9 文件，320+/12−）：新增 `idioms.en.md`(211)、`llm-guide.en.md`(97)，并补既有英文镜像的入口/切换行 |
| S2 | `68685f08`：`docs(en): DOC-107 S2 英文镜像 生态/包五份（EN-5 全部）`：新增 `package-guide.en.md`、`package-coding-conventions.en.md`、`std-catalog.en.md`、`ct-pkg-index.en.md`、`ct-pkg.en.md` |
| S3 | `cfba3bdc`：`docs(en): DOC-107 S3 tooling docs (c-shim-contract, dist, codes)`：新增 `c-shim-contract.en.md`(226)、`dist.en.md`(113)、`diagnostics/codes.en.md`(109)；入口提交 `06fb771e` 只补 `docs/README.md` 英文入口 |
| S4 | `65d59cfd`：`docs(en): DOC-107 S4 practice docs (bindings, memory, construction, polymorphism, patterns, closure)`（6 份实践文档） |
| S5 | `d1723de8`：`docs(en): DOC-107 S5 language-spec 英文完整镜像（1/46/77，TOC 122）`；复核修复 `193dc264`：`fix(en): DOC-107 S5 P1 缺失 bullet、P2 表格/列表与 README 入口`（3 份文档，闭合 P1-1 / P2-1 / P2-2 / P3-1） |
| 等价提交 | REV 报告 §2.6 核对的是主干上同 patch 的提交：S1 `83aa9305`、S2 `4061e587`、S5 `1cfd89ca`；与上列交付分支提交的 `git patch-id --stable` 逐对相同，仅父提交与元数据不同。S3 `cfba3bdc`、S4 `65d59cfd` 在两条历史中同 sha；§2 执行分工行保留 `83aa9305`/`4061e587` 原文，读作同一批提交 |
| 复核报告 | [docs/reviews/2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)（REV，非作者；§0 结论、§2 证据、§2.6 五片独立、§4 初版缺陷复核、§5 门禁、§6 未覆盖声明） |
| 门禁末行 | 见下（本工作树 `issue/doc107edit` 上签收实跑） |
| 签收 | EDITOR（2026-11-29，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3919 relative links in 485 files, 2037 fragment(s) in 866 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 24 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 122/122 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 632 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (331 issues; open=4 verified=310 rejected=13 deferred=2 superseded=2)
```

### 未覆盖（引用 REV §6，不重跑）

- 未对 17 份英文镜像做逐句语义等价审计；REV 用结构 + 诊断消息字面量 + 抽样，不能排除「无行内代码且不改变列表条数」的纯散文遗漏（REV §6-1）。
- 未运行英文代码块、未重建 `ct`、未跑 `selfhost/check-all.sh` 与全量样例输出（REV §6-2）。
- 未在 S1–S4 的每个中间提交复跑 `g1`/`g6`/`g4`；只在 `193dc264` 树与本次签收树实跑（REV §6-4）。
- DOC-106/101 的 7 份既有镜像只核结构、链接、入口与术语，未逐句核语义（REV §6-5）。
- 未做 GitHub 实际渲染与浏览器观感验证（REV §6-6）。
- 本次签收只复跑 `check-docs`（含 `--selftest`）、`g1`、`g6`；未跑 `g4`、G5 红证、G7/G8/G9；未 push、未打 tag。
