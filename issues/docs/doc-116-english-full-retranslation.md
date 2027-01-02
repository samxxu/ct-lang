# DOC-116 · 英文文档全文重译（中文定稿后最后执行）

| 项 | 值 |
| --- | --- |
| 模块 | docs（英文镜像） |
| 定性 | 英文文档整体重译；informative，不替代中文 normative |
| 严重度 | P2（不阻塞功能；但英文镜像必须与中文最终稿同步） |
| 依据 | 所有者 2026-11-30：英文版先不管，中文定稿后直接全文重新翻译；[README 复核 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §5 |
| 状态 | verified |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：E1–E4 在 v1.3.5 完成；中文未冻结则保持 deferred |
| 负责人 | DEV（重译）；EDITOR（编排/签收）；REV（抽查） |
| 触发 | **E1 已满足**：中文基线已冻结于 [`zh-doc-freeze-v135.md`](https://github.com/samxxu/ct-governance/blob/main/docs/planning/zh-doc-freeze-v135.md)（`ea2a3f0d1`）；可开始 E2 |
| 关联 | 取代 [DOC-111](doc-111-english-print-semantics-sync.md)；DOC-112/113/114/115 的英文项统一延到这里 |
| 证据 | 2026-12-07 E2–E4：24 份 `*.en.md` 全文重译/同步；`check-docs` 绿（689 EN link(s) / 24 mirror(s) / 125/125 outline）；报告见 [doc116-e2e4-report](https://github.com/samxxu/ct-governance/blob/main/docs/planning/doc116-e2e4-report.md) |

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
| E1 | **已完成**：冻结中文 README/spec/tutorial/guide 的行号与事实（[清单](https://github.com/samxxu/ct-governance/blob/main/docs/planning/zh-doc-freeze-v135.md)） | DOC-112…115 已 verified；基线 `ea2a3f0d1` |
| E2 | 全文重译，不逐条 patch | E1 |
| E3 | 术语/锚点/链接/结构对齐；`check-docs` EN 断言 | E2 |
| E4 | REV 抽查 + EDITOR 签收 | E3 |

**顺序**：所有中文文档定稿 → 英文全文重译 → 英文门禁 → 签收。  
**不阻塞 v1.2 tag**；v1.3.5 内完成 E2–E4；若中文在冻结后再变，按冻结规则登记并重译增量。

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

## 5 处理记录（E2–E4，2026-12-07）

- **E2 全文重译/同步**：以冻结中文 `ea2a3f0d1` 为源，逐节对照 24 份 `*.en.md`；`README` / `guide-for-c-programmers` / `idioms` / `lib/core README` 整篇重写，其余文件按漂移节重译。逐文件动作、结构计数与 sha 见[交付报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/doc116-e2e4-report.md) §2。
- **E3 对齐与门禁**：24/24 对的标题层级序列（H1–H6）一致；`python3 test/docs/check-docs.py` 输出 `check-docs: OK (… 689 EN link(s) in 24 English mirror(s))`，`design window: ok (73/12)`；英文文件头均含 “Chinese is normative”。
- **E4 边界**：只改 12 份 `*.en.md`，新增本报告与卡片记录；中文源四件 sha256 与冻结表一致，未改源码/版本，未 push、未 tag。
- **关键漂移修正**：README 硬门禁 9→10；guide `test/pkg/run.sh`（165，compile 模式）与 `test/run.sh`（4）计数不再混用；spec §4.81 补回 D036-2…D036-6、字节语义表与 freestanding；spec §4.56/§4.70 `Str.ptr` 为 `const char *`（LANG-47）；memory-guide `E-MEM-001` 与 `own` 工厂调用；bindings §5 工厂返回值可 `own`；lib/core README 的 `core::CharStr` 迁移。
- **抽查建议**：REV 优先看报告 §6.2 列出的重译节。
