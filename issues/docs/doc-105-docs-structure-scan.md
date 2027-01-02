# DOC-105 · 用户文档结构扫描与 IA 检查表

| 项 | 值 |
| --- | --- |
| 模块 | docs（信息架构） |
| 定性 | 结构审计（先出清单，再按清单修） |
| 严重度 | **Medium** |
| 锚点 | `40bd04df`（2026-11-28） |
| 依据 | 所有者 2026-11-28 要求“扫描一下结构是否合理”；两份样例评审的 IA 结论 |
| 状态 | verified |
| 负责人 | DEV（写作/修复）；REQ（检查表与验收）；EDITOR（编排/签收）；REV（复核） |
| 处置证据 | 已交付（2026-11-28）：扫描表 [docs/planning/docs-ia-scan.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/docs-ia-scan.md)（13 份 × 9 列）；结构修复 `45331ca1`（10 份）、报告 `fa824178`、计数口径 `30752c90`、本轮勘误 `aa38e91d`（来源分布、入站 76→70）；旧评审分支 sha `09690d92`/`32e88130`/`7d8baf3d` 与上述 rebase 对应。复核报告 [2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV 第二轮，§3.3 判 `verified`）；门禁末行 `check-docs`/`g1`/`g6` 均 OK（原始行见文末 EDITOR 签收段）；EDITOR 签收 2026-11-28（非作者） |
| blocked-by | 无；其“tutorial 锚点清单”用于确认 DOC-102 重排后零死链（拆分已裁 A：不拆） |
| tag 前置 | **是**（所有者 2026-11-28 更新：全部文档大改在 tag 前完成） |

## 要求

1. **先产出扫描报告** `docs/planning/docs-ia-scan.md`，逐文档给一张表：

   | 列 | 判据 |
   | --- | --- |
   | 文档 | 路径 |
   | 定位 | 第一入口 / 迁移 / 规范 / 内部 |
   | 首屏 | 前 60 行是否给出读者要的第一件事 |
   | TOC | 有/无 |
   | 标题层级 | 是否 `##` 顶层、是否断号 |
   | 长度 | 行数；是否超过目标（README ≤260；tutorial 拆分见 DOC-102） |
   | 围栏 | `ct` / `c` 是否按语义使用 |
   | 死链/锚点 | `check-docs` 结果 |
   | 结论 | 合格 / 需修 / 需拆 |

   覆盖至少：`README.md`、`README.en.md`、`docs/tutorial.md`、`docs/README.md`、
   `docs/guide-for-c-programmers.md`、`docs/memory-guide.md`、`docs/idioms.md`、`docs/patterns.md`、
   `docs/package-guide.md`、`docs/dist.md`、`docs/glossary.md`、`docs/diagnostics/codes.md`、
   `examples/README.md`。

2. **tutorial 锚点影响清单**：统计全仓 `tutorial.md#<anchor>` 链接（文件数、链接数、Top 文件），
   供 DOC-102 决定是否拆分；不得先拆后补。

3. **低风险结构修复**（不改技术内容）：
   - 缺 TOC 的加 TOC；顶层 `###` 改 `##`（保持锚点兼容或补显式 `<a id>`）；
   - 断号章节不重排编号，改用新顺序或注明；
   - 统一 `ct`/`c` 围栏：Ct 代码 `ct`，C 对照 `c` 并标注；
   - README/教程入口顺序按 DOC-101/102 执行，不在本 issue 重复。

## 验收

- `docs/planning/docs-ia-scan.md` 覆盖上表全部文档，无空行；
- tutorial 锚点影响清单给出具体数量与文件列表；
- 低风险修复后 `python3 test/docs/check-docs.py` + `--selftest` OK；
- 每个“需修/需拆”结论都有对应 issue（DOC-101/102/103/104）或本 issue 内的修复项；
- `bash tools/check.sh g1` / `g6` 不因文档改动变红。

## 不做

- 不改技术判据、代码、测试、seed、`AGENTS.md`、`docs/spec/**`、ADR、版本号；
- 不在本 issue 做 tutorial 拆分（只出影响清单）；不 push、不打 tag。

## 关联

- [DOC-101](doc-101-readme-first-impression.md)、[DOC-102](doc-102-tutorial-entry-structure.md)、
  [DOC-103](doc-103-spec-generation-and-coverage.md)、[DOC-104](doc-104-user-docs-refresh.md)
- [docs/README](../../docs/README.md)、[feature-examples-matrix](../../docs/planning/feature-examples-matrix.md)

## 处置（DEV，2026-11-28）

**交付物**

| 项 | 落点 |
| --- | --- |
| 扫描表 | [docs/planning/docs-ia-scan.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/docs-ia-scan.md)：13 份 × 9 列，无空行、无空单元格 |
| 结构修复 | `09690d92`：10 份——补 `## 目录`、`###`→`##`（锚点兼容）、删冗余 `## 中文`、Ct/C 围栏统一 |
| 报告 | `32e88130` |

**tutorial 锚点影响清单（报告 §3 摘要）**：真实链接 79 条 / 27 个文件；行锚点 75 条
（94.9%，56 个不同锚点），节锚点 4 条（`#10-标准库std`、`#11-命令行速查` 各 2）；按来源
`issues/` 59、`docs/reviews/` 7、`docs/history/` 8、`battle/` 3、两个 README 2。拆分成本几乎
全在行锚点，必须先把行锚点重指到节锚点再拆，不得先拆后补。

**已修 vs 移交**

| 结论 | 文档 | 去向 |
| --- | --- | --- |
| 本 issue 已修 | `docs/README`、`guide`、`memory-guide`、`idioms`、`patterns`、`package-guide`、`dist`、`glossary`、`codes`、`examples/README` | TOC / 层级 / 围栏，提交 `09690d92` |
| 需修 | `README.md`、`README.en.md` | DOC-101（文件集不重叠，本 issue 未碰） |
| 需拆 | `docs/tutorial.md` | DOC-102 |
| 需拆候选（>300 行） | `guide`（567）、`memory-guide`（608）、`package-guide`（353） | DOC-104 内容重刷时同批评估；若判定不拆须另立 issue（编号由 REQ 给） |
| 需修 | `patterns.md` 缺 `适用版本` 头 | DOC-104 |

**门禁末行（2026-11-28，两个提交之后实跑）**

```console
$ python3 test/docs/check-docs.py | tail -1
check-docs: OK (3668 relative links in 477 files, 1879 fragment(s) in 849 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 7 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 10 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 96 active file(s), 12 README snippet source(s), 45/45 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
readme-snippet selftest: OK (6 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (326 issues; open=7 verified=302 rejected=13 deferred=2 superseded=2)
```

**未做（不在本 issue）**：tutorial 拆分；三份长文档的内容级拆分；不 bump 版本、不打 tag、
不 push；不改技术判据、代码、测试、seed、`AGENTS.md`、`docs/spec/**`、ADR。

## EDITOR 签收（2026-11-28，非作者）

> 状态 `verified` 依 REV 第二轮复核报告 §3.3。EDITOR 只落状态与证据，不改扫描表内容与范围字段；
> 上方 DEV 段的门禁末行保留为当时基线（3668 links），本段是签收时实跑。

| 项 | 落点 |
| --- | --- |
| 结构修复 | `45331ca1`（10 份：补 `## 目录`、`###`→`##`、删冗余 `## 中文`、Ct/C 围栏统一；189+/77-） |
| 扫描报告 | `fa824178`（13 份 × 9 列、无空单元格）；计数口径 `30752c90` |
| 本轮勘误 | `aa38e91d`：来源分布改为 `docs/reviews/` 6 + `docs/std-catalog.md` 1；入站行锚点改为 **70**（30+19+13+8） |
| 复核报告 | [docs/reviews/2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV，非作者，第二轮） |
| 签收 | EDITOR（2026-11-28，非作者）：只改 `状态` 与 `处置证据` |

`09690d92`/`32e88130`/`7d8baf3d` 是旧评审分支 `issue/docrev` 上的 sha，与主工作树 rebase 后的
`45331ca1`/`fa824178`/`30752c90` 内容同树（REV §0.1），本 issue 以主工作树 sha 为准。

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3797 relative links in 479 files, 1902 fragment(s) in 851 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 12 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
readme-snippet selftest: OK (6 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (326 issues; open=4 verified=305 rejected=13 deferred=2 superseded=2)
```
