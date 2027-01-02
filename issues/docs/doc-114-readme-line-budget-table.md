# DOC-114 · README 行数与 §3 长表格压缩

| 项 | 值 |
| --- | --- |
| 模块 | docs（README） |
| 定性 | 可读性/行数预算，不是新语言特性 |
| 严重度 | P2（276→DOC-112/113 后仍需 ≤500；长表可读性一般） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §5、§7 |
| 状态 | verified |
| 负责人 | DEV（排版）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前，DOC-112/113 之后 |
| 处置证据 | 实现 `ca880c95`（`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`，只改 `README.md`，+20/−8）；复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者，DOC-114 判 `verified`，未过项 0）；门禁末行 `check-docs` / `g1` / `g6` 均 OK（原文见文末 §5.4）；英文项延期到 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |
| 关联 | [DOC-112](doc-112-readme-tagline-definition.md)、[DOC-113](doc-113-readme-c-tax-table.md) |

## 1 认可并落库

1. **硬上限**：`README.md` 最终 ≤500 行（2026-12-05 所有者修订；G4 默认 300 的项目级偏离）；不按 180–240 的旧建议硬压。
2. **先做 DOC-112/113，再看行数**：若仍 ≤500，§3 长表压缩只是可选可读性项；若 >500，必须压 §3。
3. **§3 只拆“单行过长”的能力格**，不改能力事实、不删 `<!-- cap:* -->` 锚点。
4. 允许把长表格格拆成多行 Markdown（单元格内 `<br>` 或拆行），不新增章节、不改变 TOC。

## 2 不认可/收窄

- 不接受为了 180–240 行目标删能力、删样例入口或拆成第二份文档；
- 不接受在压缩时删除 `<!-- cap:* -->` 注释；`check-docs` 的能力→节号断言依赖它们；
- 不接受把 §3 压缩变成新“能力索引”重写；只做可读性排版；
- 不接受把长表问题算作 P1/tag 阻塞；只有超过 500 行才是硬问题。

## 3 验收

- `wc -l README.md` ≤500；
- §3 的每行仍可读，能力事实不丢；
- `<!-- cap:* -->` 锚点数量与内容不变；
- `check-docs` 绿；
- 不改首屏、§1 税表、Hello/§3/§8 的事实。

## 4 英文

英文版不在本条验收。所有者 2026-11-30：中文定稿后整篇重新翻译，不逐条同步。

## 5 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md) §1.3 / §2.4 / §4：114-1…114-4 全部通过，未过项 0。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§4 的判据与范围，不改源码 / 版本 / payload。

| 项 | 落点 |
| --- | --- |
| 实现 | `ca880c95`：`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`（只改 `README.md`，+20/−8）。`wc -l README.md` = 288（提交前 276），≤300 硬上限；§3 未压缩，与 `ca880c95^` 的 md5 相同（`6290f0…`）；7 个带标记行 / 20 个 `cap:` 标记与 `docs/capabilities.tsv` 的 20 行一一对应，提交前后集合不变 |
| 复核报告 | [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者）：§1.3 判据表、§2.4 行数与 cap 标记集合（`CAP SET IDENTICAL`）、§1.5 对账、§3 七条非阻断观察、§5 未覆盖声明 |
| 边界 | 提交只改 `README.md`；不碰编译器、`lib/core`、版本落点、snippet、`docs/capabilities.tsv`；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

### 5.1 +12 行的归属（DOC-114 未压 §3）

整提交 delta 为 `276 → 288`，**+12 行全部来自 DOC-112 的首屏定义句重排与 DOC-113 的 5 行税表**；DOC-115 自身净 0 行（旧 1 行改为句尾同段文字）。四个 issue 落在同一提交 `ca880c95`，无法按 issue 机械拆分 delta（报告 §3 第 1 条）。288 ≤ 300，按 §1 第 2 条 §3 压缩只是可选项，故未压；这一判断不改变 §3 的任何能力事实或 `cap:*` 锚点。

### 5.2 行数判据的门禁边界

本仓 `tools/check.sh g4` 不含 `g4-size` 实现，≤300 是人工 `wc -l` 判据，`g4` 绿**不覆盖**行数，也不是本条的机械证据（报告 §3 第 2 条；[docs-ia-scan.md:22](https://github.com/samxxu/ct-governance/blob/main/docs/planning/docs-ia-scan.md#L22)）。本条按 `wc -l` 判 288 ≤ 300，另按 md5 判 §3 未改、按集合判 `cap:*` 未变。

### 5.3 英文延期（由 DOC-116 承接）

英文版不在本条验收（§4）。`README.en.md` 未随本条改动；全篇英文重译由 [DOC-116](doc-116-english-full-retranslation.md)（`deferred`，中文定稿后最后一步）统一承接。`check-docs` 的 EN 断言只校结构与链接，绿色不作为英文语义同步的证据。

### 5.4 门禁末行（签收实跑）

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

## 5.5 行数上限修订（2026-12-05，所有者）

- 当前 `README.md` **365 行**、`README.en.md` **400 行**，已超过旧 300 上限；
- 所有者 2026-12-05 指示：README 上限改为 **500 行**；
- 已在 `AGENTS.md` 0.3 登记 `deviation: readme-size-500`（G4 默认 300 的项目级偏离）；
- 本条验收改为 ≤500；其他文档仍按 G4 的 300；
- §5 的 `288 ≤ 300` 是 2026-11-30 的历史证据，不回写。
