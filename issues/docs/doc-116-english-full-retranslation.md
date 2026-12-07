# DOC-116 · 英文文档全文重译（中文定稿后最后执行）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像） |
| 定性 | 英文文档整体重译；informative，不替代中文 normative |
| 严重度 | P2（不阻塞功能；但英文镜像必须与中文最终稿同步） |
| 依据 | 所有者 2026-11-30：英文版先不管，中文定稿后直接全文重新翻译；[README 复核 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §5 |
| 状态 | deferred |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：E1–E4 在 v1.3.5 完成；中文未冻结则保持 deferred |
| 负责人 | DEV（重译）；EDITOR（编排/签收）；REV（抽查） |
| 触发 | 中文 README / language-spec / tutorial / guide 最终稿冻结后；作为文档收尾最后一步 |
| 关联 | 取代 [DOC-111](doc-111-english-print-semantics-sync.md)；DOC-112/113/114/115 的英文项统一延到这里 |

## 1 范围

中文最终稿确定后，整篇重译，不再逐条追英文差异：

- `README.en.md`
- `docs/language-spec.en.md`
- `docs/tutorial.en.md`
- `guide-for-c-programmers.en.md` 及其附录
- 其余 `*.en.md` 镜像（按 DOC-106 §2 的配对规则）

## 2 排期

| 阶段 | 内容 | 前置 |
| --- | --- | --- |
| E1 | 冻结中文 README/spec/tutorial/guide 的行号与事实 | DOC-112…115 与中文文档批次全部收口 |
| E2 | 全文重译，不逐条 patch | E1 |
| E3 | 术语/锚点/链接/结构对齐；`check-docs` EN 断言 | E2 |
| E4 | REV 抽查 + EDITOR 签收 | E3 |

**顺序**：所有中文文档定稿 → 英文全文重译 → 英文门禁 → 签收。  
**不阻塞 v1.2 tag**；若 tag 前未完成，随 `v1.2.x` 文档批次，不把英文旧镜像当已同步。

## 3 判据

- 每份 `*.en.md` 与对应中文文件结构对齐；
- 关键事实一致：`print`/`println` 变参语义、`core::CharStr`、std 0.20/0.21 链、版本/门禁数字；
- 不复制中文语序，不逐字硬译；
- `python3 test/docs/check-docs.py` 的 EN 配对/链接/outline 断言绿；
- 英文文件头仍标 “Chinese is normative”。

## 4 不做

- 不在中文未定稿时逐条修英文；
- 不把英文镜像当 normative；
- 不改中文事实来迁就英文句式；
- 不新增版本、不打 tag、不 push。
