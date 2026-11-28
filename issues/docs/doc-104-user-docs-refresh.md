# DOC-104 · 用户文档重刷（导航、索引、专题）

| 项 | 值 |
| --- | --- |
| 模块 | docs（用户文档） |
| 定性 | 文档刷新（导航 / 索引 / 专题） |
| 严重度 | **Medium** |
| 锚点 | `40bd04df`（2026-11-28） |
| 依据 | 所有者 2026-11-28 要求“其他各类给用户的文档也要重新更新”；结构扫描见 DOC-105 |
| 状态 | verified |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 修复提交 `04651d42`（导航/索引/术语/专题重刷）、`aa38e91d`（`docs/README.md` tutorial 入口描述按当前结构改写）；复核报告 [2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV 第二轮，§2.3 判 `verified`）；门禁末行 `check-docs`/`g1`/`g6` 均 OK、`matrix: OK`（原始行见文末「处置」）；EDITOR 签收 2026-11-28（非作者，只落状态与证据） |
| tag 前置 | **是**（所有者 2026-11-28 更新：全部文档大改在 tag 前完成） |
| blocked-by | 与 DOC-101/102/103 文件集不重叠，可并行 |

## 范围

不在本 issue：`README.md`、`README.en.md`、`docs/tutorial.md`（已由 DOC-101/102 覆盖）、
`docs/language-spec.md`（DOC-103）。

本 issue 覆盖：

| 组 | 文档 | 要求 |
| --- | --- | --- |
| 导航 | `docs/README.md` | 修正 tutorial 的入口描述（不再以“核心范式 C 互操作”作为首章）；补 1.2 新特性入口；文档表按“第一次使用 / 查语法 / 迁移 / 内部”分组 |
| 索引 | `examples/README.md` | 补 `70_const_key_fold`、`71_iface_subscript` 行；与矩阵 27 行一致 |
| 术语 | `docs/glossary.md` | 补/校准 `index`、接口值下标、常量键折叠、包根 `c-boundary`、`leaks` 键 |
| 专题 | `guide-for-c-programmers.md` | 保留 C-first 定位；只检查每个 C 块后是否有对应 Ct 块与“C 对照”标签 |
| 专题 | `memory-guide.md` | 保留指针层定位与“新代码先读 guide”声明；不重排为入门 |
| 专题 | `idioms.md` / `patterns.md` | 已值优先；补 1.2 新特性的惯用写法入口（I1/I2/`println`） |
| 专题 | `package-guide.md` | 补 `c-boundary` / `leaks` 包清单键与 D-032 包根覆盖子树口径 |
| 专题 | `dist.md` | 校准 1.2.0 版本串与产物 sha 占位说明（sha 以最终 dist 为准） |
| 专题 | `diagnostics/codes.md` | 与实现码表保持一致；不新增未接入的码 |

## 要求

1. 每份文档先按 DOC-105 的 IA 检查表过一遍（TOC、顶层 `##`、断号、长度、围栏 `ct`/`c`）；
2. 只改事实、链接与定位声明，不重写技术判据；
3. 跨文档链接必须可解析；示例索引与特性矩阵不得出现 `README —` / 缺行；
4. 1.2 新特性必须在“导航/术语/索引”三处至少各有一个入口。

## 验收

- `python3 test/docs/check-docs.py` + `--selftest` OK；
- `python3 tools/check-feature-matrix.py` OK；
- `examples/README` 行数与 `examples/*/` 目录一致；矩阵无缺行；
- glossary 的新术语能在 spec 找到对应章节；
- `package-guide` / `dist` 的 1.2 口径与 `D-032`、卡 §7 一致。

## 不做

- 不改 `README.md`/`README.en.md`/`tutorial.md`/`language-spec.md`（各自 issue 覆盖）；
- 不改代码、测试、seed、`AGENTS.md`、版本号；不 push、不打 tag。

## 关联

- [DOC-101](doc-101-readme-first-impression.md)、[DOC-102](doc-102-tutorial-entry-structure.md)、
  [DOC-103](doc-103-spec-generation-and-coverage.md)、[DOC-105](doc-105-docs-structure-scan.md)

## 处置（EDITOR 签收，2026-11-28，非作者）

> 状态 `verified` 依 REV 第二轮复核报告（§2.3）。EDITOR 只落状态与证据，不改正文范围与判据。

| 项 | 落点 |
| --- | --- |
| 修复提交 | `04651d42`：`docs/README.md` 四组导航 + 1.2 入口，`examples/README.md` 74/74，`glossary`/`guide`/`memory`/`idioms`/`patterns`/`package-guide`/`dist`/`codes` 口径刷新；`aa38e91d`：tutorial 入口描述一行（与当前 L23/L252/L279/L644/L761 顺序一致） |
| 复核报告 | [docs/reviews/2026-11-28-doc-103-105-rev.md](../../docs/reviews/2026-11-28-doc-103-105-rev.md)（REV，非作者，第二轮） |
| 门禁末行 | 见下（本工作树 `issue/docedit` 上签收实跑） |
| 签收 | EDITOR（2026-11-28，非作者）：只改 `状态` 与 `处置证据`；结论归 REV |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3797 relative links in 479 files, 1902 fragment(s) in 851 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 12 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
readme-snippet selftest: OK (6 cases)
$ python3 tools/check-feature-matrix.py --strict | tail -1
matrix: OK (every feature row has example/test/doc/status)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (326 issues; open=4 verified=305 rejected=13 deferred=2 superseded=2)
```

**后续联动（不改判据）**：REV §2.2 第 2 条——`docs/README` 现描述 tutorial 当前真实结构，
DOC-102 重排 tutorial 后该行需随之更新，属后续联动，不是本 issue 的失败项。
