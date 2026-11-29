# DOC-115 · README §1：ADT/match 重复引用压缩

| 项 | 值 |
| --- | --- |
| 模块 | docs（README §1） |
| 定性 | 可读性/重复引用，不是新语言特性 |
| 严重度 | P3（不影响事实，只影响首段节奏） |
| 依据 | [README 重新评审 2026-11-30](../../docs/reviews/2026-11-30-readme-review.md) §5 |
| 状态 | verified |
| 负责人 | DEV（改写）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.0 tag 前（文档项；不 bump） |
| 处置证据 | 实现 `ca880c95`（`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`，只改 `README.md`，+20/−8）；复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者，DOC-115 判 `verified`，未过项 0）；门禁末行 `check-docs` / `g1` / `g6` 均 OK（原文见文末 §5.2）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |
| 关联 | [DOC-112](doc-112-readme-tagline-definition.md)、[DOC-113](doc-113-readme-c-tax-table.md) |

## 1 认可并落库

当前 §1 有一句：

```text
ADT/`match` 见 §4.73；ADT 见 §18；`kind` 判别改写见 §6。
```

建议压成一句，保留三个不同落点：

```text
ADT / `match` 见 §4.73，教程见 §18，`kind` 判别改写见 §6。
```

要求：

- 只压缩重复的“ADT”，不删任何一个链接；
- 三个落点必须仍可区分：语法/规范、教程、`kind` 改写；
- 不新增子标题，不改变 §1 的表格与首屏。

## 2 不认可/收窄

- 不接受直接删掉这三个链接：读者需要从 §1 跳到规范/教程/实现三处；
- 不接受把三个落点合并成一个笼统链接；
- 不接受为此新增“延伸阅读”小节，增加行数与 TOC 噪音；
- 不接受改链接目标来“凑一句”；先确认目标仍有效。

## 3 验收

- §1 只保留一句三落点；
- 三个链接/节号均存在且可解析；
- `check-docs` 绿；
- `README.md` 行数不增加（最好 -0/+0）；
- 英文版暂不同步；中文定稿后整篇重译。

## 4 不做

- 不改 §1 税表、首屏 B 句；
- 不改 §3/§8；
- 不新增版本、不打 tag、不 push。

## 5 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md) §1.4 / §2.5 / §4：115-1…115-5 全部通过，未过项 0。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§4 的判据与范围，不改源码 / 版本 / payload。

| 项 | 落点 |
| --- | --- |
| 实现 | `ca880c95`：`docs(DOC-112..115): 首屏 B 定义句、C 税表、§1 链接压缩与行数预算`（只改 `README.md`，+20/−8）。旧 1 行（「ADT/`match` 见 §4.73；ADT 见 §18；`kind` 判别改写见 §6」）压为 L31–L32 的句尾一句三落点；三个目标：`§4.73` = [language-spec.md](../../docs/language-spec.md) L3364、`§18` = [tutorial.md](../../docs/tutorial.md) L2263、`§6` = [patterns.md](../../docs/patterns.md) L119；DOC-115 自身净 0 行 |
| 复核报告 | [2026-11-30-doc-112-115-rev.md](../../docs/reviews/2026-11-30-doc-112-115-rev.md)（REV，非作者）：§1.4 判据表、§2.5 新旧句对照与三个目标行号、§3 第 4 条（纯文本 `§` 引用的消歧属后续）、§5 未覆盖声明 |
| 边界 | 提交只改 `README.md`；不碰编译器、`lib/core`、版本落点、snippet、`docs/capabilities.tsv`；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

### 5.1 三个落点是纯文本 `§` 引用（不是 Markdown 链接）

`§4.73 / §18 / §6` 沿用改动前的写法，`check-docs` 只校 Markdown 链接与锚点，不校这三个纯文本引用；本轮已核对三个目标标题存在。只读 README 时「§6」会与 README §6「生态与工具」混淆，消歧（写「patterns §6」或补链接）属后续项，不在本条范围（报告 §3 第 4 条）。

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
