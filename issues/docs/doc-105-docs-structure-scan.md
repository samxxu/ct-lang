# DOC-105 · 用户文档结构扫描与 IA 检查表

| 项 | 值 |
| --- | --- |
| 模块 | docs（信息架构） |
| 定性 | 结构审计（先出清单，再按清单修） |
| 严重度 | **Medium** |
| 锚点 | `40bd04df`（2026-11-28） |
| 依据 | 所有者 2026-11-28 要求“扫描一下结构是否合理”；两份样例评审的 IA 结论 |
| 状态 | open |
| 负责人 | DEV（写作/修复）；REQ（检查表与验收）；EDITOR（编排/签收）；REV（复核） |
| 处置证据 | 待交付；交付后登记提交、扫描报告与门禁末行 |
| blocked-by | 无；其“tutorial 锚点清单”用于确认 DOC-102 重排后零死链（拆分已裁 A：不拆） |
| tag 前置 | **否**（所有者 2026-11-28 选 C：仅 DOC-101/103 阻塞 tag） |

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
