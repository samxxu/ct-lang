# DOC-108 · 清除 `## 中文` 空包装节（6 份）+ 导航索引补两行

| 项 | 值 |
| --- | --- |
| 模块 | docs（结构清理） |
| 定性 | 结构修复 + 索引补全 |
| 严重度 | **Medium** |
| 锚点 | `65d59cfd`（2026-11-29） |
| 依据 | DOC-105 的 IA 扫描已把「删冗余 `## 中文`」列为第 3 项并修了 4 份（`docs/planning/docs-ia-scan.md` §4）；DOC-107 S4 交付时发现另 6 份仍有空节，且英文镜像与中文结构因此分叉 |
| 状态 | verified |
| 负责人 | DEV（写作）；EDITOR（签收）；REQ（验收） |
| 处置证据 | 实现 `eea510e7`（`docs: DOC-108 清除 ## 中文 包装节 + 导航索引补两行`，28 文件）：6 份目标文档 + P1 扫净 20 份删 `## 中文` 空节，`docs/README.md` 补 closure-conventions / bindings-and-patterns 两行，`docs/patterns.md:188` 改在库表述；门禁/自检 `1a10015b`（`SECTION_HEAD` 接受 H2 编号节 + toc/briefing selftest）；复核报告 [2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)（REV，非作者，判 `verified`，未过项 0）；范围例外 R1：另改 6 份 `docs/history/design/*` 与 `docs/history/README.md` 的标题层级，与 `docs/README.md` 的 history 冻结快照口径冲突（仅层级、正文零改动，见文末「范围例外」）；门禁末行 `check-docs: OK (3919 relative links in 485 files, …)`、`g1: OK (12 active phase cards: …)`、`g6: OK (331 issues; open=4 verified=310 …)`（原文见文末 EDITOR 签收段）；EDITOR 签收 2026-11-29（非作者，只落状态与证据） |
| tag 前置 | **是**（`language-spec.md` 的结构改动必须早于 DOC-107 S5，否则 S5 译的是将被改动的结构） |
| blocked-by | 无；**DOC-107 S5 反过来依赖本 issue** |

## 1 现象（已核实）

- 6 份文档在 H1 与语言标记引用块之后有一个 `## 中文` **空节**，其下全部正文挂在 `###` 下：
  `docs/closure-conventions.md`(L15)、`docs/construction.md`(L18)、`docs/language-spec.md`(L109)、
  `docs/polymorphism.md`(L14)、`docs/roadmap.md`(L14)、`docs/vision.md`(L10)。
- 它与 AGENTS §0.4 禁止的 `## English` 段是同一类残留：语言标记已用引用行（`> 中文 · [English](…)`）
  表达，本节无任何内容价值。
- **英文镜像已按"无包装 + 顶层 `##`"翻译**（`construction.en.md` 9 个 `##`、`polymorphism.en.md` 10 个、
  `closure-conventions.en.md` 8 个），中文侧仍挂 `###` —— 两侧结构分叉，`check-docs` 只校验"英文不少于中文"
  所以没红，但这正是镜像体系要避免的漂移。
- 全仓 `#中文` 入站引用为 **0**；只有 `docs/language-spec.md:25` 的 TOC 自指与
  `examples/wave1-demo/README.md:3`（与本节无关）。

## 2 要求

### P0

1. **删 `## 中文` 空节**（6 份），把其下标题整级上提：`###`→`##`、`####`→`###`，**标题文字与顺序不动**
   （slug 由文字决定，`###`/`##` 不影响锚点，入站链接不会断）。
2. **`docs/language-spec.md` 的 TOC**：删掉自指行 `- [中文](#中文)`（L25）；其余 TOC 条目全部保留、顺序不动。
   改完 `check-docs` 的 outline 校验必须仍全绿（当前 46/46）。
3. **英文镜像对齐**：`construction.en.md`、`polymorphism.en.md`、`closure-conventions.en.md` 已是对应形态，
   改完中文后逐对核 `#`/`##` 数量相等；若因中文侧变化需要微调英文，只调层级、不改译文。
4. **`docs/README.md` 补两行索引**：`bindings-and-patterns.md` 与 `closure-conventions.md` 目前**没有**
   任何导航入口（DOC-107 S4 想加 EN 入口时才发现）。补中文行 + `· [EN](…en.md)`，归入合适分组
   （前者→「查语法 / 实践」，后者→「查语法」）。
5. **`docs/patterns.md:188` 的过期陈述**：`docs/idioms.md`（**待入库**）→ 该文件早已在库，改为在库表述。

### P1

6. 同一批扫一遍其余文档是否还有 `## 中文` / `## English` 残留（`grep -rn '^## \(中文\|English\)$'`），
   有则一并清掉；`docs/spec/**` 的逐字副本除外（门禁已豁免）。

## 3 验收

- `python3 test/docs/check-docs.py` + `--selftest` OK；`46/46 outline` 不降；
- `grep -rn '^## 中文$' docs --include='*.md' | grep -v 'docs/spec/'` 为 **0**；
- 6 份文档的 `##` 数 = 原 `###` 数 + 原 `##` 数 − 1（删掉的那一节）；英文镜像与中文 `#`/`##` 数相等；
- `#中文` 入站引用为 0（除 `examples/wave1-demo/README.md` 的自指）；
- `docs/README` 的每个消费者文档都有一行入口（含 `bindings-and-patterns` / `closure-conventions`）。

## 4 不做

- 不改任何技术内容、不改标题文字、不重排章节顺序；
- 不改 `docs/diagnostics/codes.md` 的码表、不改版本号、不改代码/测试/seed；
- 不为 `roadmap.md` / `vision.md` 新建英文镜像（不在 DOC-107 的 18 份范围内）；
- 不 push、不打 tag。

## 5 关联

- [docs-ia-scan.md](../planning/docs-ia-scan.md) §4 第 3 项（已修 4 份，本 issue 收尾其余）
- [DOC-105](doc-105-docs-structure-scan.md)、[DOC-107](doc-107-english-docs-reference-backlog.md)（S5 前置）

## 6 处置（EDITOR 签收，2026-11-29，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)：§0 判 DOC-108 `verified`，未过项 0；§3 逐条核删除范围、标题文字/顺序、6 份 H2 算术、spec 结构/TOC、3 镜像、`SECTION_HEAD`、索引与版本/源码边界；§4 P3-1 由 `193dc264` 闭合（`docs/README.en.md` 补两行，中英索引表逐表行数相等）。
> EDITOR 只落 `状态` 与 `处置证据`，并追加本段与「范围例外」；不改 §1–§5 的正文判据、不改 `tag 前置` / `blocked-by` / §4「不做」范围。

| 项 | 落点 |
| --- | --- |
| 实现 | `eea510e7`：`docs: DOC-108 清除 ## 中文 包装节 + 导航索引补两行`（28 文件，538+/512−）：6 份目标（closure-conventions / construction / language-spec / polymorphism / roadmap / vision）删 `## 中文` 并整级上提；P1 扫净其余 20 份；`docs/README.md` 补两行索引；`docs/patterns.md:188`「待入库」→ 已在库 |
| 门禁/自检 | `1a10015b`：`test(docs): DOC-108 briefing 节号接受 H2 编号节 + selftest`（`test/docs/check-docs.py`，42+/1−）：`SECTION_HEAD` `^#{3,4}` → `^#{2,4}`，补 toc selftest 2 例、briefing selftest 5 例；生产代码仅 briefing 的 §N 解析使用该常量，未放宽其它判据 |
| 复核报告 | [docs/reviews/2026-11-29-doc-107-108-rev.md](../../docs/reviews/2026-11-29-doc-107-108-rev.md)（REV，非作者；§3 证据、§4 P1-1/P2-1/P2-2/P3-1 复核、§5 门禁、§6 未覆盖声明） |
| 等价提交 | REV 报告 §3 核对的是主干上同 patch 的提交：`864dffa0`（门禁/自检）与 `c857db26`（实现）；两对提交的 `git patch-id --stable` 相同，且 `1a10015b`/`864dffa0` 同树、`eea510e7`/`c857db26` 同树，仅提交元数据不同 |
| 范围例外 R1 | 见下「范围例外（登记）：`docs/history/**` 标题层级」 |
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

### 范围例外（登记）：`docs/history/**` 标题层级

REV §4-4：本 issue 的 `eea510e7` 除 26 份 `## 中文` 清理外，另改 6 份 `docs/history/design/*` 与 `docs/history/README.md` 的标题层级；而 [docs/README.md:165](../README.md)（文档约定 #2）称 `docs/history/**` 是**冻结快照、整棵豁免**。二者口径冲突，EDITOR 按 REV 建议登记，不改变验收结论：

- **范围**：`docs/history/README.md` + `docs/history/design/{batch2-cross-unit-oo,bootstrap,borrow,dialect,global-mangling,restore}.md`，共 7 个文件；这 7 份在 §2 P1-6「其余文档」扫描内，确有 `## 中文` 空节。
- **改动性质**：只删 `## 中文` 并把其下标题整级上提（`###`→`##`、`####`→`###`）；`git show eea510e7 -- docs/history/` 的增删行只有标题层级与包装节，**标题文字与正文逐字未动**，不涉事实、不重排章节。
- **边界**：history 的路径与行号豁免、冻结口径不变；本次不因该例外放宽 `check-docs`，也不为 history 新增门禁分支。
- **裁定**：属 DOC-108 P1 授权与「history 冻结」描述的口径冲突；EDITOR 据此签收，不计为 DOC-108 未过项，也不把「其余文档」解释为排除 history。后续对历史档案不再重复此类层级清理；若需再动 history，另立条目并先改冻结口径。

### 未覆盖（引用 REV §6，不重跑）

- 未做 GitHub 实际渲染验证；`SECTION_HEAD` 的判据变更以 `check-docs.py --selftest` 与 REV §3 的实跑为据，未新增独立负例文件（`1a10015b` 内含 selftest 断言）。
- 未在 `1a10015b`/`eea510e7` 的每个中间提交复跑 `g1`/`g6`/`g4`；只在 `193dc264` 树与本次签收树实跑。
- 未评估 `docs/spec/**` 逐字副本（门禁已豁免）；未改源码、版本、seed；未 push、未打 tag。
- §4「不做」写「不在 DOC-107 的 18 份范围内」沿用旧台账数字（实为 17 份，见 DOC-107 §1 勘误）；路线图/vision 仍不在 DOC-107 范围，范围措辞不动。
- 本次签收只复跑 `check-docs`（含 `--selftest`）、`g1`、`g6`；未跑 `g4`、G5 红证、G7/G8/G9。
