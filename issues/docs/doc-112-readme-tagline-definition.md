# DOC-112 · README 首屏：B 口号 + 定义句

| 项 | 值 |
| --- | --- |
| 模块 | docs（README 中英首屏） |
| 定性 | 文案/入口优化，不是新语言特性 |
| 严重度 | P2（README 已合格；提升第一印象，不阻塞功能） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §1.1、§1.5、§1.6；battle `readme-tagline-1` |
| 状态 | verified |
| 负责人 | DEV（改写）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前（文档项；不 bump） |
| 处置证据 | 实现 `ca880c95`（`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`，只改 `README.md`，+20/−8）；复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者，DOC-112 判 `verified`，未过项 0）；门禁末行 `check-docs` / `g1` / `g6` 均 OK（原文见文末 §5.2）；英文项延期到 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |
| 关联 | [DOC-101](doc-101-readme-first-impression.md)（已验证的结构改造）；[DOC-110](doc-110-readme-lang33-fact-sync.md)（当前事实基线） |

## 1 认可并落库

只处理**首屏两行**：

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

接受条件：

1. B 口号与定义句**必须相邻**，不得拆开；
2. 定义句必须同时写 **`.ct` 源文件**与**普通 C**，并保留 C ABI/渐进接入；
3. 中文侧保留英文品牌句原文；**英文版延期**：中文定稿后整篇重译，不在本条验收；
4. 首屏两行内不出现 `source-to-source`、vtable、`_self`、`--check-level`、C 超集声明；
5. 不删除 `README.md:242` 附近的“不再自称 C 超集”与 `ct-compat` 说明（CB-4）；
6. README 总行数不超过 300；`check-docs` 绿。

## 2 不认可/收窄

- **不接受**“B 可以单独作为首屏一行”：B 必须与定义句成对，禁止 About/单行幻灯片单独使用（CB-3）；
- **不接受**“中英逐字等长/直译”：英文只需语义等价，不硬译中文语序；
- **不接受**为了首屏删除 §8 的 C 超集承诺：承诺保留，只把细节移出首屏；
- **不接受**把 §1 的 C 痛点表塞进首屏：首屏只放钩子+定义，痛点表是下一条（§1）；
- **不接受**把口号当作新语言标准或“替代 C”的暗示；B 的 `modern` 修饰 `way`，不修饰 C。

## 3 验收

- `README.md` 顶部：`# Ct — C with Traits 编译器` 之后、`## 目录` 之前，出现 B + 定义句；
- 首屏无实现摘要词；
- `README.en.md` 暂不同步；中文定稿后整篇重译；
- `ct-compat` 行仍在；
- `wc -l README.md` ≤ 300；
- `python3 test/docs/check-docs.py` OK。

## 4 不做

- 不改 §1 痛点表（下一条）；
- 不改 Hello/§3/§8 已修事实；
- 不新增版本、不打 tag、不 push。

## 5 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md) §1.1 / §2.2 / §4：112-1…112-7 全部通过，未过项 0。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§4 的判据与范围，不改源码 / 版本 / payload。

| 项 | 落点 |
| --- | --- |
| 实现 | `ca880c95`：`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`（只改 `README.md`，+20/−8）。B 在 L6、定义句 L8–L9，`## 目录` 在 L13；`ct-compat` L11 未动；§8「不再自称 C 超集」整段逐字不变，行号因整提交 +12 行从 242 移到 254 |
| 复核报告 | [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者）：§1.1 判据表、§2.2 首屏禁词探针（`NONE`）与 CB-4 逐字 diff（`IDENTICAL`）、§1.5 与 DOC-101 / DOC-110 对账（F-1…F-4）、§3 七条非阻断观察、§5 未覆盖声明 |
| 边界 | 提交只改 `README.md`；不碰编译器、`lib/core`、版本落点、snippet、`docs/capabilities.tsv`；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

### 5.1 英文延期（由 DOC-116 承接）

本条只验收中文侧首屏。`README.en.md:9-14` 仍是旧的 `source-to-source` 首屏，与中文新首屏不一致属已批准延期（§1 第 3 条），不是本轮缺陷；全篇英文重译由 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`，中文定稿后最后一步）统一承接。`check-docs` 的 EN 断言只校结构与链接，绿色不作为英文语义同步的证据（报告 §3 第 5 条）。

### 5.2 门禁末行（签收实跑）

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4204 relative links in 508 files, 2134 fragment(s) in 905 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 640 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (343 issues; verified=324 rejected=13 deferred=3 superseded=3)
```
