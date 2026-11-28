# 用户文档结构扫描与 IA 检查表（DOC-105）

> 用途：[DOC-105](../../issues/docs/doc-105-docs-structure-scan.md) 的交付物之一——13 份用户文档的
> 结构扫描表、tutorial 锚点影响清单（[DOC-102](../../issues/docs/doc-102-tutorial-entry-structure.md)
> 拆分决策的前置）、以及本 issue 已做的低风险结构修复清单。
>
> 基线：HEAD `2e54e9c2`（2026-11-28）。扫描对象是**结构**（定位 / 首屏 / TOC / 标题层级 / 长度 /
> 围栏 / 死链），不含技术内容判断；内容刷新归 DOC-104。
>
> 判据来源：G4（`tools/check.sh g4` → `python3 test/docs/check-docs.py`）、AGENTS §0.4（中文默认、
> 无 `## English` 段）、`test/ast/p82_docs.sh` 与 `p84_docs.sh` 里钉住的节锚点。
>
> **本表 13 行，无空行、无空单元格**；每行结论都指向 DOC-101 / DOC-102 / DOC-104，或本 issue
> 已落的修复项。

## 1. 口径

| 项 | 口径 |
| --- | --- |
| 标题层级 | 看**读者可见的顶层**：`##` 为顶层才合格；`## 中文` 这类语言标记若正文全在其下的 `###`，记「顶层实为 `###`」。提升层级只改 `#` 个数，锚点由标题文字决定，因此 `#slug` 不变 |
| 断号 | 只核对编号连续性（`0.`、`1.`、`2.`…）。**断号或风格不一致只注明，不重排**——重排会改锚点，且 `test/ast/` 有脚本钉住原文 |
| 长度 | README 目标 ≤260（DOC-101）；tutorial 见 DOC-102；其余按 G4 的「单份 ≤300 行」口径。本仓 `tools/check.sh` 里**没有** `g4-size` 的实现，所以长度超标不产生门禁红，只作为待拆候选登记 |
| 围栏 | `ct` = Ct 代码；`c` = C 对照（应能看出「这是 C」）；图表 / 目录树 / 纯输出用 `text` 或 `console` |
| 死链/锚点 | 由 `check-docs` 统一校验（相对链接 + 节锚点 + 行锚点范围）；表内给「0 死链」+ 入站锚点数量（改标题/插 TOC 会影响的引用面） |

## 2. 扫描表（13 份）

| 文档 | 定位 | 首屏（前 60 行） | TOC | 标题层级 | 长度 | 围栏 | 死链/锚点 | 结论 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `README.md` | 第一入口（首页） | 否：前 60 行只有 `### 0.` 的 C 互操作样例（`char *`、`.m.ct`），安装与 Hello World 在 L622 | 无 | 顶层 `###` 8 个（无 `##`），`####` 13 个；`0.9` 断号 | 727（目标 ≤260） | `ct` 9 / `c` 4——4 个 `c` 块实为 Ct，3 个带 `// source:` 指向 `.ct` | 0 死链；入站 76 行锚点 + 2 节锚点 | 需修 → DOC-101（首屏、长度、顶层标题、围栏） |
| `README.en.md` | 第一入口（英文镜像） | 部分：`### 1. Quick start` 在 L19，但内容过期（11 道门禁、默认无类型检查） | 无 | 顶层 `###` 7 个（无 `##`） | 103 | 仅 `bash` 1 | 0 死链；入站 2 行锚点 | 需修 → DOC-101（镜像同事实、同结构） |
| `docs/tutorial.md` | 第一入口（教程） | 否：L23 `## 核心范式` 即 C 互操作，首个围栏是 `#include <stdio.h>`，安装在 L252 | 无 | `##` 26 章 + `###` 36；编号 0–24 连续 | 2502（无目标，拆分见 DOC-102） | `ct` 40 / `c` 38 / 无标签 1——`c` 块是否实为 Ct 需逐块抽查 | 0 死链；入站 75 行 + 4 节锚点（见 §3） | 需拆 → DOC-102 |
| `docs/README.md` | 导航（文档总入口） | 是：L15 起即「从哪读起」三列入口表 | 有（本次补） | 原 `## 中文` + 4 个 `###`（顶层实为 `###`）；本次删冗余 `## 中文`、`###`→`##` | 151 | 无围栏 | 0 死链；入站 5 行锚点 | 合格（本 issue 已修） |
| `docs/guide-for-c-programmers.md` | 专题：C→Ct 迁移（内存心智） | 是：适用版本、读者假设、一句话总纲 | 有（本次补） | `##` 1–10 连续 + `###` 8 | 567（>300） | `c` 8 / `ct` 14（C 块在前、Ct 块在后，成对）/ 2 个无标签→`text` | 0 死链；入站 3 行 + 1 节锚点 | 需拆候选（长度）→ DOC-104；TOC 已修 |
| `docs/memory-guide.md` | 专题：指针层内存实践（逃生层 / 旧代码） | 是：「新代码先读 guide」、适用版本、口诀 | 有（本次补） | 原 `## 中文` + 17 `###` + 11 `####`；本次 `###`→`##`、`####`→`###` | 608（>300） | 13 个 `c` 中 7 个是 Ct（`use Drop` / `impl Drop` / `own` / `delete`），本次改标 `ct` | 0 死链；入站 14 行锚点 | 需拆候选（长度）→ DOC-104；TOC / 围栏已修 |
| `docs/idioms.md` | 选型：惯用优先级 | 是：定位、适用版本、同步门禁 | 有（本次补） | `##` 1–11 + `## 附录 briefing` | 154 | 仅 `text` 1 | 0 死链；无入站锚点 | 合格（本 issue 已修） |
| `docs/patterns.md` | 专题：设计模式 | 是：目的段说明「不为模式加语言特性」 | 有（本次补） | `##` 1–7；`## 5 父子结构（树）` 缺句点（**不重排**：`test/ast/p82_docs.sh` 钉 `^## 5 父子结构`） | 189 | `ct` 3 | 0 死链；入站 1 行 + 4 节锚点（含 p84 钉的 `#6-kind-…`） | 合格（本 issue 已修）；缺 `适用版本` 头 → DOC-104 |
| `docs/package-guide.md` | 专题：包作者（清单与工具行为） | 是：状态 / 复核日期 / 实现与配套链接 | 有（本次补） | 原 `## 中文` + 9 `###` + 8 `####`；本次提升一级，`##` 0–8 连续 | 353（>300） | `sh` 3 + 3 个无标签→`text` | 0 死链；入站 22 行 + 5 节锚点 | 需拆候选（长度）→ DOC-104；TOC 已修 |
| `docs/dist.md` | 专题：分发产物 | 是：L3 版本、契约与 ADR 指针 | 有（本次补） | `##` 1–5 连续 | 108 | `text` 2 / `console` 4 | 0 死链；无入站锚点 | 合格（本 issue 已修） |
| `docs/glossary.md` | 规范：术语唯一对照表 | 是：L3 用途与「冲突以代码 / spec 为准」 | 有（本次补） | 原 `## 中文` + 11 `###`；本次提升一级，`##` 0–10 连续 | 297（贴近 300） | 无围栏 | 0 死链；入站 25 行 + 1 节锚点 | 合格（本 issue 已修）；再加内容须先拆 |
| `docs/diagnostics/codes.md` | 规范：诊断码 registry | 是：状态、门禁校验、只登记已接入的码 | 有（本次补） | `##` 1–5；节号写 `1 码制`（不带句点，全仓唯一风格；**不重排**） | 109 | `console` 1 | 0 死链；无入站锚点 | 合格（本 issue 已修） |
| `examples/README.md` | 索引：可运行样例 | 是：L2 六组概览 + `49_socket` 例外说明 | 有（本次补） | `##` 10 个，按组名不编号 | 185 | 无围栏 | 0 死链；无入站锚点；`70_const_key_fold` / `71_iface_subscript` 两行已在 L145–146 | 合格（本 issue 已修） |

## 3. tutorial 锚点影响清单（DOC-102 前置）

统计口径：真实 Markdown 链接（`[..](docs/tutorial.md#…)`），排除代码块与行内代码；`docs/history/**`
是冻结快照，单列。

| 项 | 数值 |
| --- | --- |
| 引用文件数 | **27**（另有 `docs/history/**` 8 条在同一批文件内，已计入） |
| 链接数 | **79** |
| 形态：行锚点 `#L…` | **75** 条（94.9%），**56** 个不同锚点 |
| 形态：节锚点 | **4** 条，只有 2 个不同锚点：`#10-标准库std` ×2、`#11-命令行速查` ×2 |
| 来源分布 | `issues/` 59、`docs/reviews/` 6 + `docs/std-catalog.md` 1、`docs/history/` 8、`battle/` 3、两个 README 2 |

**Top 文件**（引用条数）：

| 文件 | 条数 | 形态 |
| --- | --- | --- |
| `issues/docs/doc51-tutorial-impl-unit-import.md` | 6 | 全行锚点（`#L250`–`#L740`） |
| `issues/docs/doc52-line-pipeline-scope-stale.md` | 6 | 全行锚点（`#L463`–`#L951`） |
| `issues/docs/doc54-unit-kinds-naming-import.md` | 6 | 全行锚点（`#L281`、`#L760`） |
| `issues/docs/doc59-tutorial-check-missing.md` | 6 | 全行锚点（`#L506`–`#L1078`） |
| `issues/docs/doc65-compile-import-boundary-undocumented.md` | 6 | 全行锚点（`#L506`–`#L1071`） |
| `issues/docs/tutorial-claims-vs-impl.md` | 6 | 全行锚点（`#L305`–`#L705`） |
| `docs/history/reports/review-2026-11-01/review-2026-11-01.md` | 4 | 全行锚点（冻结快照） |
| `docs/reviews/2026-11-17-pkg-index-audit.md` | 4 | 全行锚点（`#L706`、`#L1746`–`#L1747`） |
| `issues/docs/doc45-tutorial-memory-delete-null.md` | 4 | 全行锚点（`#L303`–`#L803`） |
| `issues/docs/doc62-check-import-undocumented.md` | 4 | 全行锚点（`#L508`、`#L1066`） |

对 DOC-102 的含义：

1. **拆分的成本几乎全在行锚点**：79 条里 75 条是 `#L<数字>`，一旦章节搬家或文件被拆，它们指向的
   就不再是原来那段话——拆分必须同批改成节锚点（或逐条重算行号），否则「零死链」只能证明范围合法，
   不能证明引用还对。
2. **节锚点只有 2 个**：`#10-标准库std`、`#11-命令行速查`。拆分若要保这两个锚点，`10.`/`11.` 两章
   的标题文字必须原样留在某个文件里（或补 `<a id>`）。
3. 结论：拆分前先做「行锚点 → 节锚点」的批量重指（或先决定哪些行锚点随历史冻结）、再拆文件；
   **不得先拆后补**（本 issue 不做拆分）。
4. 附带影响：本次给这 13 份文档插 TOC 使目标行号整体下移，指向被改文档的入站行锚点共 **70 条**
   （`issues/` 30、`docs/reviews/` 19、`docs/history/` 13、`battle/` 8；`FRAGMENT_EXEMPT` 的 6 条不指向这 10 份文档）。它们都是「当时行号」的记录，按历史不改写；`check-docs` 只校验范围，
   仍绿。tutorial 本次**未改**，DOC-102 动手时同样会面对这批行号。

## 4. 本 issue 已落的低风险结构修复

只动结构，不动技术内容；`README.md`、`README.en.md`、`docs/tutorial.md`、`docs/language-spec.md`
一律不碰（分别归 DOC-101 / DOC-102 / DOC-103）。落库提交 `09690d92`（10 份，纯文档、不 bump 版本）。

| # | 修复 | 文件 | 说明 |
| --- | --- | --- | --- |
| 1 | 补 `## 目录` | `docs/README.md`、`guide-for-c-programmers.md`、`memory-guide.md`、`idioms.md`、`patterns.md`、`package-guide.md`、`dist.md`、`glossary.md`、`diagnostics/codes.md`、`examples/README.md` | 共 10 份；条目由脚本按 `check-docs` 的 GitHub slug 规则生成，逐条可解析 |
| 2 | 顶层 `###`→`##`（锚点兼容） | `docs/README.md`（4）、`memory-guide.md`（17 + 11 个 `####`→`###`）、`package-guide.md`（9 + 8）、`glossary.md`（11） | 只改 `#` 个数；标题文字不动，`#slug` 不变（`#1-语言构造`、`#3-命名与依赖版本范围`、`#8-v1-迁移ct-migrate` 等入站锚点仍命中） |
| 3 | 删冗余 `## 中文` | 同上 4 份 | 这 4 份开头已有 `> 中文` 语言标记，`## 中文` 是空节；全仓 `#中文` 入站引用为 0（`docs/language-spec.md` 与 `examples/wave1-demo/README.md` 只自指） |
| 4 | 围栏统一 | `memory-guide.md` 7 块 `c`→`ct` | 判定只看块内是否出现 Ct 专有形态（`use Drop` / `impl Drop for` / `own` / `delete`）；其余 6 块保留 `c`（C 习惯反例） |
| 5 | 无标签围栏补 `text` | `guide-for-c-programmers.md` 2 块（层级图、口诀）、`package-guide.md` 3 块（目录树、索引行格式） | 不改内容，只给信息串 |
| 6 | 断号 / 风格 | 只注明，不重排 | `patterns.md` 的 `## 5 父子结构（树）` 缺句点、`codes.md` 的 `1 码制` 不带句点——两处都有脚本或锚点依赖原样，重排即断 |

长度变化（TOC 行数）：`docs/README` 146→151、`guide` 554→567、`memory-guide` 590→608、
`idioms` 139→154、`patterns` 179→189、`package-guide` 343→353、`dist` 100→108、`glossary` 285→297、
`codes` 101→109、`examples/README` 172→185。超过 300 行的三份（`guide` / `memory-guide` /
`package-guide`）本来就已经超过；拆它们要改内容，**不属**本 issue。

## 5. 结论 → issue 映射

| 结论 | 文档 | 归属 |
| --- | --- | --- |
| 需修：首屏顺序、长度、顶层 `###`、`c` 围栏、缺 TOC | `README.md`、`README.en.md` | DOC-101（文件集不重叠，本 issue 不碰） |
| 需拆：2502 行、入口顺序、`c` 围栏逐块抽查、缺 TOC | `docs/tutorial.md` | DOC-102 |
| 需拆候选：>300 行（567 / 608 / 353） | `guide-for-c-programmers.md`、`memory-guide.md`、`package-guide.md` | DOC-104 内容重刷时同批评估；本 issue 只出清单、不改长度。**若 DOC-104 判定不拆，须另立 issue**（编号由 REQ 给，本 issue 不预设） |
| 需修：缺 `适用版本` 头 | `patterns.md` | DOC-104（内容口径，本 issue 只补 TOC） |
| 已修：TOC / 层级 / 围栏 | 见 §4 的 10 份 | 本 issue |
| 无遗留 | `idioms.md`、`dist.md`、`glossary.md`、`diagnostics/codes.md`、`docs/README.md`、`examples/README.md` | — |

## 6. 复现

计数随文件数变化：下面的链接/文件数是**只含 §4 的 10 份修复、还没有本报告**时的实跑
（3666 条链接 / 476 个文件 / 848 个 Markdown 文件）；本报告计入后同一条命令印
**3668 / 477 / 849**，片段数 1879 不变。再改本文件或新增文档时请重跑、按新数记账。

```console
$ python3 test/docs/check-docs.py | tail -2
check-docs: OK (3666 relative links in 476 files, 1879 fragment(s) in 848 Markdown files, …)
design window: ok (73/12)
$ python3 test/docs/check-docs.py --selftest | tail -1
readme-snippet selftest: OK (6 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (326 issues; open=7 verified=302 rejected=13 deferred=2 superseded=2)
$ bash test/ast/p84_docs.sh | tail -1
OK p84docs
```

`g4` 内含 `check-docs`（末行同 §6 第一条），另加 `matrix: OK`。

## 7. 范围外观察（未立结论）

- `examples/README.md` 已含 `70_const_key_fold` / `71_iface_subscript` 两行（L145–146），
  DOC-104 现象段的「缺行」已过时；本条不构成本 issue 的修复项。
- `g4-size`（单份 ≤300 行）在本仓 `tools/check.sh` 未见实现，长度判据目前是文档口径，不是门禁红；
  是否补实现由 REQ 决定，不在本 issue。
- `docs/` 下另有约 20 份文档（`vision.md`、`roadmap.md` 等）仍是 `## 中文` + `###` 的形态；
  不在 DOC-105 的 13 份范围内，未立结论。
