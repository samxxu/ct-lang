# DOC-107 · 英文文档后续批次（EN-3 … EN-6，不阻塞 v1.2.0）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像 · 参考/实践/生态/工具） |
| 定性 | 文档新增（并行英文镜像） |
| 严重度 | **Medium** |
| 锚点 | `f67acc02`（2026-11-28） |
| 依据 | 所有者 2026-11-28 裁定方案 B：tag 前只做到入门层，其余排 tag 后 |
| 状态 | open |
| 负责人 | DEV（译写）；EDITOR（编排/签收）；REV（抽查）；ARCH（术语） |
| 处置证据 | 待交付 |
| tag 前置 | **否**（`v1.2.0` 后按批次开工；不进 §13 硬阻塞） |
| blocked-by | [DOC-106](doc-106-english-docs-parity.md) 的 EN-0 基础设施与门禁；布局/链接/权威口径全部沿用 DOC-106 §2 |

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

1. **EN-4 中的 `idioms.en.md` 先做**：它是给编码助手的压缩事实，与 `llm-guide.en.md` 是同一读者群（EN-6），先译可让英文读者在长文之前拿到选型速查；
2. **EN-3（spec）必须最后**：4,127 行、且 §4.79/§4.80 仍在按 DOC-103 修订中，中文定稿后再译，避免两遍；
3. EN-5 依赖 DOC-104 已落地的 `package-guide` 口径（`c-boundary` / `leaks`），可直接开始；
4. 每批独立提交，提交信息带批次号（如 `docs(en): EN-4 practice docs`），便于按批验收。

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
