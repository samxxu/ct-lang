# DOC-102 · tutorial 入门路径与 C 互操作前置（v1.2 大改）

| 项 | 值 |
| --- | --- |
| 模块 | docs（新用户教程） |
| 定性 | 文档重排（入口路径 + 章节顺序） |
| 严重度 | **Medium** |
| 锚点 | `19522642`（2026-11-28）；tutorial 自 `4fb7e4e9` 起未变 |
| 依据 | [样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md) §1、§3 |
| 状态 | verified |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 实现 `54c803db`（tutorial 重排 + I1 + 围栏，504+/374−）；联动 `186be5f9`（`docs/README.md:42` 入口行）、`25f497cb`（入口顺序二次修正为 内存 → `map`/bindings → 核心范式 → `std`）；复核报告 [2026-11-28-doc-102-rev.md](../../docs/reviews/2026-11-28-doc-102-rev.md)（REV，§9 判 `verified`，初审 P2 已由 `25f497cb` 关闭）；门禁末行 `check-docs: OK (3810 relative links in 480 files, 1946 fragment(s) in 860 Markdown files, …)`、`g1: OK`、`g6: OK`（原始行见文末 EDITOR 签收段）；EDITOR 签收 2026-11-28（非作者，只落状态与证据） |
| 拆分决策 | 所有者 2026-11-28 选 **A：不拆分**；在 2502 行内重排 + 26 章 TOC + 入门路径，保持现有锚点 |
| tag 前置 | **是**（所有者 2026-11-28 更新：全部文档大改在 tag 前完成） |
| blocked-by | 无（与 DOC-101 可同批或顺序执行；跨文档锚点需同批修） |

## 现象（已核实）

- `docs/tutorial.md` 2502 行、26 个 `##` 章节；
- 开头 `## 核心范式`（L23）立即声明 **C 互操作边界（B-7）**，正文是 `char *`、`.m.ct`、
  `map trait`、shim；首个代码围栏 L56 是 `#include <stdio.h>` + `char *`；
- `## 0. 安装` 在 L252，`## 1. 第一个程序` 在 L279——比 C 互操作晚 250 行；
- `String` / `Str` 的独立章节在 §22（L2388 起），`String` 作为类型在 §1 已出现；
- ADT / `match` 在 §18（L2111）；接口值下标（I2）在 §6.1（L497）；
- **I1 常量键折叠没有独立小节**，`examples/70_const_key_fold` 无入口；
- 围栏口径（已更正评审中的统计）：```c 代码块 **39**、```ct **40**（评审写的 “c 79” 把 ```ct 也计入，
  不正确）；但“大量 ```c 块里是 Ct 扩展语法”这一点仍需按块抽查后统一。

## 要求

### P0
1. **调整入口顺序**：把 `## 核心范式` 的 C 互操作段移到后面的 C interop 章；开头改为
   安装 → `examples/01_greeter`（Hello World）→ trait/接口值 / `String` 的最小样例。
2. **补 I1 小节**：常量键折叠 `p["x"]` → `p.x`，链接 `examples/70_const_key_fold` 与 spec §4.79；
   I2 的 §6.1 保留。
3. **统一围栏**：纯 Ct 代码用 ```ct；真正的 C 对照/生成 C 用 ```c 并在段首标“C 对照”。
   动手前先按块抽查，列出仍需改的块；不要机械替换。

### P1
4. 加 26 章 TOC 与“入门路径”（安装 → 第一个程序 → trait/接口 → String/Str → ADT/match →
   泛型 → 高级/C 互操作）。
5. **不拆分**（所有者 2026-11-28 选 A）：保持单文件；`docs/planning/docs-ia-scan.md` 的锚点清单
   用于确认重排后全仓 60 个 `tutorial.md#...` 链接零死链，不作为拆分依据。

## 验收

- tutorial 前 100 行内出现安装与第一个纯 Ct 程序；
- I1 有独立小节与 `examples/70` 链接；I2 §6.1 保留；
- Ct 代码块使用 ```ct；C 对照块有明确标注；
- 若拆分：`python3 test/docs/check-docs.py` 零死链，所有原 `tutorial.md#...` 链接有落点；
- `check-docs` + `--selftest` OK。

## 联动（与其他 issue 的耦合，交付时必须一起核）

1. **`docs/README.md` 的 tutorial 入口行**（L42 现写「核心范式（C 互操作起手…）→ 安装 → …」）由本 issue 同批改准。
   这是 DOC-104 签收时留下的联动项（见其文末「后续联动」），当时无主；本 issue 接管，不再另开卡。
2. **`README.md` 里硬编码的 tutorial 章节号**（[README.md](../../README.md)）：L68（tutorial §22）、
   L182（§15/§17/§18/§22/§23）、L666（§11）、L692（§6）。`README.md` 属 DOC-101 的文件，
   **本 issue 不直接改**；但重排一旦改动章节序，这些数字就会失真，而 `check-docs` **不校验章节号**
   （抓不到），必须在 DOC-101 同批或紧接校准。
   若 DOC-101 先落地、本 issue 后重排，则本 issue 交付时须列出需要回填的 README 行号清单，交 DOC-101 或另开跟单。
3. **`0.12_adt_tour` 片段引用**：`docs/tutorial.md` L2247、L2364 直接引用
   `docs/snippets/README/0.12_adt_tour.ct`。DOC-101 的片段收敛会删除该文件，删后这两处 `// source:`
   指向不存在文件，`check-docs` **直接红**。因此：若 DOC-101 同批删片段，则这两处引用由本 issue 同批改
   （改指 `examples/53_match_adt` 或新建的 `0.1_greeter`）；若本 issue 先交付，两处引用暂留、在 DOC-101 同批处理。
4. **交付粒度**：与 [DOC-101](doc-101-readme-first-impression.md) **同一批**交付（章节号 + 片段引用两处硬耦合）；
   确需先后时，先落者不得删 `docs/snippets` 片段。

## 不做

- 不改 `guide-for-c-programmers.md`（C-first 是读者契约，保留 C→Ct 配对与标签）；
- 不改 `memory-guide.md` 的指针层定位（保留顶部“新代码先读 guide”声明）；
- 不改 `idioms.md` / `patterns.md`（已值优先，C 只作对照）；
- 不改 selfhost/test/AGENTS/spec/ADR；不改版本号；不 push、不打 tag。

## 关联

- [样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md)
- [DOC-86](doc-86-readme-v088-rewrite.md)（README 与 tutorial 联动的前一轮）
- [DOC-101](doc-101-readme-first-impression.md)（README 首屏大改）
- [feature-examples-matrix](../../docs/planning/feature-examples-matrix.md)

## 处置（EDITOR 签收，2026-11-28，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-28-doc-102-rev.md](../../docs/reviews/2026-11-28-doc-102-rev.md) §9。
> EDITOR 只落状态与证据，不改正文判据，不改 `tag 前置` / `拆分决策` / `blocked-by` 等范围字段。

| 项 | 落点 |
| --- | --- |
| 实现提交 | `54c803db`：`docs/tutorial.md` 重排（核心范式由头部移到 §9 之后）、补 §1.1 最小样例与 §6.2 I1 常量键折叠、28 个 `c`→`ct` 且 10 个 C 对照块保留标注（504+/374−） |
| 联动提交 | `186be5f9`：`docs/README.md:42` tutorial 入口行同批改准（1+/1−）；`25f497cb`：入口顺序二次修正为「内存 → `map` / bindings → 核心范式（C 互操作）→ `std`」（1+/1−），关闭 REV 初审 P2 |
| 复核报告 | [docs/reviews/2026-11-28-doc-102-rev.md](../../docs/reviews/2026-11-28-doc-102-rev.md)（REV，非作者；§0.1 补核 P2、§9 判 `verified`） |
| 门禁末行 | 见下（本工作树 `issue/doc102edit` 上签收实跑） |
| 签收 | EDITOR（2026-11-28，非作者）：只改 `状态` 与 `处置证据`；结论归 REV |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3810 relative links in 480 files, 1946 fragment(s) in 860 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 12 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ python3 test/docs/check-docs.py --selftest | tail -1
readme-snippet selftest: OK (6 cases)
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (329 issues; open=6 verified=306 rejected=13 deferred=2 superseded=2)
```

**未覆盖 / 后续项（不改判据）**

1. REV §5.2：75 条入站行锚点在重排后语义漂移；`check-docs` 只校行号范围，按 docs-ia-scan 历史口径不阻断，清理需另立跟进项。
2. REV §7 注 6：`0.12_adt_tour` 片段与 DOC-101 同批耦合。当前片段仍存在，tutorial L2247/L2364 两处引用有效；若 DOC-101 删除该片段，本 issue 须同批改指。
3. REV §7 注 1 的台账回填由本签收段完成（状态 + 证据）；联动 4「与 DOC-101 同一批交付」在签收时仍未闭合，DOC-101 台账仍为 `open`。
4. REV §8：未全量编译 105 个围栏、未跑全部硬门禁；本轮签收只复跑 `check-docs`（含 `--selftest`）、`g1`、`g6`，未跑 `g4`/`g9`。
