# DOC-107 · 英文文档参考/实践/生态/工具批次（EN-3 … EN-6，v1.2.0 tag 前置）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像 · 参考/实践/生态/工具） |
| 定性 | 文档新增（并行英文镜像） |
| 严重度 | **Medium** |
| 锚点 | `7354a8b5`（2026-11-29；17 份源文件行数复核实测 7,854 行） |
| 依据 | 所有者 2026-11-28 裁定方案 B（tag 前做到入门层）；**所有者 2026-11-29 更新：本卡全部批次改为 v1.2.0 tag 前置**——25 份消费者文档的英文镜像全部在 tag 前完成 |
| 状态 | open |
| 负责人 | DEV（译写）；EDITOR（编排/签收）；REV（抽查）；ARCH（术语） |
| 处置证据 | 待交付 |
| tag 前置 | **是**（所有者 2026-11-29 更新：1.2 之前完成；含 EN-3 spec 与 EN-4/5/6） |
| blocked-by | **已满足**：[DOC-106](doc-106-english-docs-parity.md) 的 EN-0 门禁已落地（`47bc07ae`），EN-1/EN-2 已交付并 `verified`（`fc9de2ea`）；`language-spec.en.md` 的中文基线已由 DOC-103 `verified` 冻结；布局/链接/权威口径沿用 DOC-106 §2 与 AGENTS §0.4 |

## 1 范围

| 批 | 内容 | 目标文件（行） | 合计 |
| --- | --- | --- | --- |
| EN-3 | 语言参考 | `language-spec.en.md`(4,127) | 4,127 |
| EN-4 | 实践 | `bindings-and-patterns.en.md`(830)、`memory-guide.en.md`(615)、`construction.en.md`(228)、`polymorphism.en.md`(225)、`patterns.en.md`(205)、`closure-conventions.en.md`(166)、`idioms.en.md`(162) | 2,431 |
| EN-5 | 生态/包 | `package-guide.en.md`(355)、`package-coding-conventions.en.md`(189)、`std-catalog.en.md`(87)、`ct-pkg-index.en.md`(78)、`ct-pkg.en.md`(55) | 764 |
| EN-6 | 工具 | `c-shim-contract.en.md`(226)、`dist.en.md`(113)、`diagnostics/codes.en.md`(109)、`llm-guide.en.md`(84) | 532 |

合计 **7,854 行 / 18 份**。加上 DOC-106 的 3,710 行与 DOC-101 的 `README.en.md` 727 行、
glossary 英文列 300 行，即 25 份消费者文档全覆盖（12,591 行）。

## 2 开工顺序（建议）

1. **EN-0 必须先行**（见 [DOC-106 §4](doc-106-english-docs-parity.md#4-en-0-任务清单其他批次全部依赖)）：
   门禁未落就新增 `.en.md`，会被 `ct` 命名棘轮与"成对切换行"断言判红，译一批要返工一批。
2. **EN-3（spec）放最后**：不是因为要等人——中文基线已由 DOC-103 `verified` 冻结——而是它 4,127 行、且
   英文必须与 glossary 术语逐条一致；放在实践/生态层之后，术语已在长文里被验证过一轮，返工面更小。
3. 建议推进序：`idioms.en.md` + `llm-guide.en.md`（同一读者群、压缩事实）→ EN-5 生态（764 行）→
   EN-6 工具（532 行）→ EN-4 实践（2,431 行）→ EN-3 spec（4,127 行）。
4. EN-5 依赖 DOC-104 已落地的 `package-guide` 口径（`c-boundary` / `leaks`），可直接开始。
5. 每批独立提交，提交信息带批次号（如 `docs(en): EN-4 practice docs`），便于按批验收。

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
