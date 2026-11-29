# DOC-117 · `Map` 按下标取条目 `entry(i)` 的公开说明

| 项 | 值 |
| --- | --- |
| 模块 | docs（`lib/core/README.md` 中英、`docs/language-spec.md` §4.52.1） |
| 定性 | 文档缺陷（能力已存在，公开面未说明；外部提案因此误判“没有入口”） |
| 严重度 | **P2**（不影响正确性；导致调用方每次 `foreach` 自数或误用 `at(0)`） |
| 依据 | [提案评估](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md) §3；`lib/core/Vec.h.ct:684` 已实现 |
| 状态 | verified |
| 负责人 | DEV（文档）；REV（复核）；EDITOR（签收） |
| 交付窗口 | v1.2.x 文档批次，或与 [LANG-36](../lang/lang-36-owning-aggregate-container-elements.md) 同批（v1.3.0）；不阻塞 v1.2.0 tag |
| 处置证据 | 实现 `e8c3c013`（`docs(DOC-117): Map.entry(i) 公开语义与最小示例`，只改 `docs/language-spec.md`、`lib/core/README.md`、`lib/core/README.en.md`，+15/−0）；复核报告 [2026-11-30-doc-117-rev.md](../../docs/reviews/2026-11-30-doc-117-rev.md)（REV，非作者，`df9c66ce`，判 DOC-117 `verified`，未过项 0，非阻断观察 5 条）；门禁末行 `check-docs` / `--selftest` / `g1` / `g6` 均 OK（原文见 §5.2）；EDITOR 签收 2026-11-30（非作者，只落状态与证据） |
| 关联 | 提案 A 项的编译器阻断见 LANG-36；本条只处理 B 项的文档面 |

## 1 问题

- `Map.entry(int) -> MapEntry<K,V>` 已存在：按**插入序**返回第 i 个条目、越界返回零条目、O(1)
  （`lib/core/Vec.h.ct:684`）。
- spec §4.52.1 的方法速查表已列 `entry(int)`，但**没有一句语义说明**：顺序、复杂度、返回值是
  借用视图、容器变更/释放后失效、越界零条目。
- `lib/core/README.md` 的 §取用契约（`:162-167`）只列 `get` / `at` / `has`；`entry` 仅在
  `foreach` 一句中出现。外部调用方据 README 判断“没有按下标入口”，改用 `forEach` 自数 O(n)，
  或误写 `m.at(0)`（`at` 的形参是**键**，`int` 键时能编译、字符串键时报
  `expected 'struct Str', got 'int'`）。
- 实测：`Map<String,int>` 上 `m.entry(1).value` 输出正确；容器随后被释放时，编译器报
  `a borrowed view is invalidated by a later mutation of its container; copy it with retain() first`。

## 2 要求

1. `lib/core/README.md`（中英）在“取用契约”补 `Map::entry(int)` 一行，写清：
   - 按**插入序**的第 i 个条目，O(1)；
   - 返回 `MapEntry<K,V>` 的**借用视图**（不 retain；`release()` / 修改容器后失效，不得 `release`）；
   - 越界/空 Map 返回零条目（`key` / `value` 均为零值），不 abort；
   - 与 `get(k)` / `at(k)`（按键）的区别；`Vec` 侧对应的是 `get(i)` 值 / `at(i)` 指针。
2. spec §4.52.1 在该表下补 2–3 行同样的语义说明（表已列签名，缺语义）。
3. 中英同步；不改 API、不改源码。

## 3 判据

| # | 判据 |
| --- | --- |
| J1 | `grep -n 'entry' lib/core/README.md` 命中出现在“取用契约”段，且同段含 `O(1)`、插入序、借用/失效、越界零条目四要素（中英各一处） |
| J2 | spec §4.52.1 表后有 `entry` 的语义说明，且与 README 不矛盾 |
| J3 | `python3 test/docs/check-docs.py` + `--selftest` OK；中英链接/锚点不变 |
| J4 | 示例可编译：`Map<String,int> m; m.entry(0).value`（说明块给一行最小示例，用 `printf("%d")` 而非 `%s`） |

## 4 关联

- 提案评估：[2026-11-30-aggregate-containers-proposal-eval.md](../../docs/reviews/2026-11-30-aggregate-containers-proposal-eval.md) §3；
- 编译器侧：[LANG-36](../lang/lang-36-owning-aggregate-container-elements.md)（聚合体元素）；
- 方法表：`docs/language-spec.md` §4.52.1。

## 5 处置（EDITOR 签收，2026-11-30，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-30-doc-117-rev.md](../../docs/reviews/2026-11-30-doc-117-rev.md) §1 / §4：R1–R4、J1–J4 全部通过，未过项 0；非阻断观察 5 条见报告 §3。EDITOR 只落 `状态` 与 `处置证据`、追加本段，不改 §1–§4 的判据与范围，不改源码 / 版本 / payload。

| 项 | 落点 |
| --- | --- |
| 实现 | `e8c3c013`：`docs(DOC-117): Map.entry(i) 公开语义与最小示例`（只改 `docs/language-spec.md`、`lib/core/README.md`、`lib/core/README.en.md`，+15/−0）。中文 [lib/core/README.md](../../lib/core/README.md) L168–172、英文 [lib/core/README.en.md](../../lib/core/README.en.md) L177–182 各有紧接取用契约的独立 `Map::entry(i)` 条目；[language-spec.md](../../docs/language-spec.md) §4.52.1 表后 L2767–2769 补 3 个内容行，表 L2763 原有 `entry(int) -> MapEntry<K,V>` 未改 |
| 复核报告 | [2026-11-30-doc-117-rev.md](../../docs/reviews/2026-11-30-doc-117-rev.md)（REV，非作者，`df9c66ce`）：§1 R1–R4/J1–J4 逐条对照、§2.2–2.4 四要素定位与中英 spec 对照、§2.5 J4 实跑 `1`（rc=0）、§3 非阻断观察 5 条、§5 未覆盖声明 |
| 边界 | 实现提交只改 3 个文档文件；不碰编译器、`lib/core/Vec.h.ct`、版本落点与 snippet；复核与签收均未 push/tag |
| 签收 | EDITOR（2026-11-30，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，本段不替代独立复核 |

### 5.1 entry 四要素与最小示例（签收对照）

| 要素 | 中文 README | 英文 README | spec §4.52.1 |
| --- | --- | --- | --- |
| 按插入序取第 `i` 条 | L168 | L177 | L2767 |
| `O(1)` | L168 | L177 | L2767 |
| 借用视图：不 retain、容器修改或 `release` 后失效、不得 `release` | L168–169 | L177–179 | L2767–2768 |
| 越界或空 Map 返回零条目（`key`/`value` 零值），不 abort | L169–170 | L179–180 | L2768 |

区别与对应也在同一处写清：与按键的 `get(k)` / `at(k)` 不同，`Vec` 侧对应 `get(i)`（值）/ `at(i)`（指针）。最小示例（键为 `Str`，`Map` 用 `= {}` 初始化）：

```ct
Map<String,int> m = {};
Str k = "k";
m.put(k, 1);
printf("%d\n", m.entry(0).value);
```

两处写法是刻意保留：未初始化的 `Map<String,int> m;` 实跑会 segfault（rc=139，报告 §3 第 4 条），`= {}` 才是可运行的最小例；键用 `Str` 而非 `int`，才能复现“`at(0)` 的形参是键、错传位置会编译失败”的边界（issue §1）。

### 5.2 门禁末行（签收实跑）

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (4222 relative links in 510 files, 2137 fragment(s) in 909 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 26 signoff(s), 12 briefing item(s), 34 J-6 row(s), 39 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 98 active file(s), 4 README snippet source(s), 125/125 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s), 640 EN link(s) in 24 English mirror(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
english-mirror selftest: OK (16 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (345 issues; open=1 verified=325 rejected=13 deferred=3 superseded=3)
```
