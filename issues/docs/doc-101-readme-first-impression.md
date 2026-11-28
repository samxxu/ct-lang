# DOC-101 · README 首屏与样例代表性（v1.2 大改）

| 项 | 值 |
| --- | --- |
| 模块 | docs（项目首页） |
| 定性 | 文档重写（入口结构 + 样例选择） |
| 严重度 | **High** |
| 锚点 | `19522642`（2026-11-28）；README 自 `22bc8380` 起未变 |
| 依据 | [README 结构评审](../../docs/reviews/2026-11-28-readme-structure-review.md)、[样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md) |
| 状态 | verified |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 实现 `d60bd254`（与 REV 核对的 `f9d57a8f` 同树 `4520b47f`：README 727→259 行、10 节 + TOC、Quick Start L36、片段 10→3、英文镜像重写）；复核报告 [2026-11-28-doc-101-rev.md](../../docs/reviews/2026-11-28-doc-101-rev.md)（REV，非作者，判 `verified`，未过项 0）；门禁末行 `check-docs: OK (3808 relative links in 481 files, 1953 fragment(s) in 861 Markdown files, …)`、`g1: OK (…)`、`g6: OK (329 issues; open=5 verified=307 …)`（原文见文末 EDITOR 签收段）；范围例外：`test/docs/check-docs.py` 两条历史行锚点豁免/合并 + 3 个自检用例与 pin，是 README 缩短的必要门禁修复（见文末「范围例外」）；EDITOR 签收 2026-11-28（非作者，只落状态与证据） |
| 英文决策 | 所有者 2026-11-28 选 **A：完整镜像**（同 10 节、同关键事实，冲突以中文为准）；文件形态、切换行与链接规则按 [DOC-106 §2](doc-106-english-docs-parity.md#2-已定方案所有者-2026-11-28-选-b以下为施工口径) 执行 |
| tag 前置 | **是**（所有者 2026-11-28 选 C：DOC-101 与 DOC-103 阻塞 v1.2.0 tag） |
| blocked-by | 无（不改编译器；与 D1 出包可并行） |

## 现象（已核实）

- `README.md` 727 行；`### 1. 快速开始` 在 L622，前面是 13 个 showcase 子节；
- 前两个主样例是 C 互操作（`char *`、`.m.ct`、shim、`--c-boundary=allow`），第一个纯 Ct 样例到 L82；
- `README.md:175` 的 `String` 示例用 `printf("%s", msg.cstr())`，与 D-030 的零分配 `println()` 方向相反；
- Quick Start 的 L635/639 仍写“本地四级自举 / `gcc selfhost/l0/ctc.c`”，但 `selfhost/l0|l1|l2` 已退役
  （tracked 文件 0；`test/run.sh` 明写 L0 retired）；
- `README.en.md` 仅 103 行，仍写 11 hard gates、默认路径“no type checking”，未覆盖 `print/println`、
  U16、常量键折叠、接口值下标；
- 无 TOC；顶层只有 `#`/`###`；`0.9` 断号；Ct 扩展代码使用 ```c 围栏（L43/73/87/123）；
- `examples/70_const_key_fold`、`examples/71_iface_subscript` 在 README 中无入口；矩阵第 26 行仍写
  `README —`。

## 要求

### P0（本 issue 的验收门槛）
1. **前三个 showcase 必须是纯 Ct**：`examples/01_greeter`（trait + String + 工厂）、
   `examples/53_match_adt`（ADT + 穷尽 `match`）、泛型/约束最小片段；
   三个块不得出现 `char *`、`->`、`malloc`、`.m.ct`、shim、`--c-boundary`。
2. **Quick Start 进前 60 行**：安装（当前唯一路径）→ `ct -v`（`ct v1.2.0`）→ Hello World 源码与期望输出
   → tutorial/examples 入口。
3. **删除失效的 L0/四级自举叙述**；C 互操作整体移到高级节，保留 §0.13 的对照表与
   `docs/snippets/README/0.13_c_boundary.ct`（文件名不可改，已在 `test/c-boundary-allow.tsv`）。
4. **`String` 示例改用 `msg.println()`**；`cstr()` 只出现在 C 互操作节。
5. **英文 README 完整镜像**：同 10 节结构、同事实（8 道硬门禁、默认 `--check-level=error`、
   新特性覆盖），不再保留过期短版。

### P1
6. 顶层改 `##` + TOC；新结构按评审建议（What is Ct / Quick start / What you get / Showcase /
   Documentation map / Ecosystem & tooling / C interoperability / Compatibility & status /
   Build, test, contribute / License）。
7. 片段收敛：`docs/snippets/README/` 现有 10 个 `.ct`，**保留** `0.7_generics`、`0.13_c_boundary`，
   **新建** `0.1_greeter`（共 3 个）；**删除 8 个**：`0.3_shapes`、`0.5_greet`、`0.6_driver_rollback`、
   `0.8_optional_index`、`0.9_match_adt`、`0.10_feature_tour`、`0.11_map_binding`、`0.12_adt_tour`
   （各连同 `.expected.out`）。同步三处口径：`docs/planning/feature-examples-matrix.md` 的
   “10 个 `.ct` / 12 sources” 计数、`README.md` 的块引用、`test/c-boundary-allow.tsv` 的 `0.11` 行。
8. 保留全部 `<!-- cap:... -->` 能力标记与“8 道硬门禁”事实；补 Requirements/Status/Ecosystem/
   Tooling/Examples/Docs map/Contributing 段。

### P2
9. Ct 代码统一 ```ct，C 对照才用 ```c 并标注；压缩 Phase 号；补 Contributing/Security 入口。

## 验收

- `python3 test/docs/check-docs.py` + `--selftest` OK；
- `bash selfhost/check-warnings.sh` 0 失败（片段改动后必须重跑）；
- `python3 tools/check-feature-matrix.py` OK（片段/矩阵口径同步）；
- README ≤ 260 行；Quick Start 起点 ≤ 60 行；前三个 showcase 满足 P0-1 的“纯 Ct”；
- 每个 ```c/```ct 块有 `// source:` 或 `// shape:`；`docs/snippets` 块与片段逐字节一致且有 `.expected.out`；
- 英文 README 与中文在门禁数、默认检查、新特性三处一致。

## 不做

- 不改 `selfhost/**`、`test/**`、`bootstrap/**`、`AGENTS.md`、`docs/spec/**`、ADR、issue 状态；
- `test/c-boundary-allow.tsv` **只允许删除 `0.11_map_binding.ct` 那一行**（片段删除的同步项），不得新增或改其它行；
- 不改 `docs/tutorial.md`（DOC-102 的文件，见下「联动」）；不改版本号；不 push、不打 tag。

## 联动（与 DOC-102 同一批次交付，不可拆开）

`README.md` 的英文镜像与首屏、tutorial 的章节序、片段集合三者互相引用，拆开交付会在中间态出现**门禁抓不到的失真**：

| 耦合 | 事实 | 处置 |
| --- | --- | --- |
| tutorial 章节号 | `README.md` L68（§22）、L182（§15/§17/§18/§22/§23）、L666（§11）、L692（§6）硬编码章节号 | 随 DOC-102 重排后回填；`check-docs` **不校验章节号** |
| `0.12_adt_tour` 片段引用 | `docs/tutorial.md` L2247、L2364 直接引用 `docs/snippets/README/0.12_adt_tour.ct` | 删该片段后引用会**红**（`// source:` 指向不存在的文件）；由 DOC-102 同批改引或删除 |
| 片段计数 | `docs/planning/feature-examples-matrix.md` L14 写“10 个 `.ct`”，L72 写“12 sources” | 本 issue 同批改；`check-feature-matrix.py` 只管行完整性，不管计数文字 |
| C 边界 allow 行 | `test/c-boundary-allow.tsv` L4 登记 `0.11_map_binding.ct` | 本 issue 删除该行（已在上方「不做」显式授权） |

**结论**：DOC-101 与 [DOC-102](doc-102-tutorial-entry-structure.md) 由同一 DEV 同批交付；若确需先后，DOC-101 先落地时**不得删片段**，片段收敛留到与 DOC-102 同批。

## 关联

- [README 结构评审](../../docs/reviews/2026-11-28-readme-structure-review.md)
- [样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md)
- [DOC-86](doc-86-readme-v088-rewrite.md)（上一轮 README 大改，本 issue 取代其已过期范围）
- [feature-examples-matrix](../../docs/planning/feature-examples-matrix.md)、[tutorial](../../docs/tutorial.md)

## 处置（EDITOR 签收，2026-11-28，非作者）

> 状态 `verified` 依 REV 复核报告 [2026-11-28-doc-101-rev.md](../../docs/reviews/2026-11-28-doc-101-rev.md) §0/§8（结论 `verified`，未过项 0）。
> EDITOR 只落状态与处置证据，不改正文判据，不改 `tag 前置` / `英文决策` / `blocked-by` 等范围字段。
> 本 issue 的「不做」与实现路径存在一处冲突，已作为**范围例外**登记在下文，不改变验收结论。

| 项 | 落点 |
| --- | --- |
| 实现提交 | `d60bd254`：`docs(readme): DOC-101 重写首屏、样例集合与英文镜像（v1.2）`（26 文件，504+/1101−）。README 727→259 行、顶层 `##` + TOC、10 节、Quick Start L36、删除 L0/四级自举叙述；前三个 showcase 改纯 Ct（`0.1_greeter`、`examples/53_match_adt`、`0.7_generics`），C 互操作后置 §7 并保留 0.13 对照；片段 10→3；`README.en.md` 重写为 10 节完整镜像（260 行）；`test/c-boundary-allow.tsv` 只删 `0.11` 行 |
| 同树等价提交 | `f9d57a8f`：REV 报告核对的是该提交（REV 工作树 `issue/doc101rev`），其树 `4520b47f` 与 `d60bd254` 逐字相同（`git rev-parse d60bd254^{tree} f9d57a8f^{tree}` 同值），仅提交元数据不同 |
| 复核报告 | [docs/reviews/2026-11-28-doc-101-rev.md](../../docs/reviews/2026-11-28-doc-101-rev.md)（REV，非作者；§0.1 15 条判据全过、未过项 0，§6 记 5 条非阻断观察，§7 未覆盖声明） |
| 门禁末行 | 见下（本工作树 `issue/doc101edit` 上签收实跑） |
| 签收 | EDITOR（2026-11-28，非作者）：只改 `状态` 与 `处置证据`，并追加本段；结论归 REV，复核证据不可由签收替代 |

**门禁末行（签收实跑）**

```console
$ python3 test/docs/check-docs.py | grep '^check-docs:'
check-docs: OK (3808 relative links in 481 files, 1953 fragment(s) in 861 Markdown files, v1.2.0, 8 hard gates, 73 phase status, 8 适用版本 header(s), 2 superseded link(s), 23 signoff(s), 12 briefing item(s), 34 J-6 row(s), 35 stability row(s), 3 compat marker(s), 20 capability row(s), 0 bare CT + 0 bare ct in 97 active file(s), 4 README snippet source(s), 46/46 outline entr(ies), 3 spec line anchor(s) in 3 ledger entr(ies), 47 diagnostic code(s))
$ bash tools/check.sh g1 | tail -1
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
$ bash tools/check.sh g6 | tail -1
g6: OK (329 issues; open=5 verified=307 rejected=13 deferred=2 superseded=2)
```

### 范围例外（登记）：`test/docs/check-docs.py`

本 issue「不做」写「不改 `test/**`」，唯一授权是删 `test/c-boundary-allow.tsv` 的 `0.11` 行；实现提交另行改了 `test/docs/check-docs.py`。REV §6-O1 判定其**不构成功能/验收未过项**，但需在签收时登记。EDITOR 登记如下：

- **性质**：README 由 727 行缩到 259 行后，`docs/review/builtin-layer-vs-std-package-name-check.md` 的 `../../README.md#L468` 与 `issues/docs/doc42-readme-ast-errors-assertion.md` 的 `../../README.md#L266` 必然越界，不处理则 `check-docs` 红。改动是**让门禁重新变绿的唯一最小修复**，不是放宽。
- **两条历史行锚点**：`FRAGMENT_EXEMPT` 中同一文件的重复 key 合并（`README#L468` 原被同名 Emitter 条目覆盖，豁免从未生效）；doc42 补 `README#L266` 历史豁免（按 DOC-89 保留原行号，不改历史记录）。
- **3 个自检用例与 pin**：`anchor_selftest` 新增「未豁免 README 行锚点仍红」（负例，证明豁免之外仍会红）、「豁免 README 行锚点不报」（正例）、「README 历史豁免 pin」（把 `(source, target)` 两对钉死，删 pin 即失败）；`fragment_issues` 增加可选 `exempt`/`root` 参数以承载这些用例。
- **边界**：只动 `test/docs/check-docs.py` 的豁免表与自检，不改行号校验口径；`test/c-boundary-allow.tsv` 只删 `0.11` 行，未新增或改其它行。除上述两文件外，实现提交未触碰 `test/**`。

### 未覆盖 / 后续项（不改判据）

1. REV §6-O2（低）：英文镜像三处轻微不齐——§6 命令列表漏 `ct update`；`What you get` 6 行对中文 7 行；`ct_atomic_*` / 方法级 `pub` 被压缩为 `atomic T`。不触及验收要求的三处一致（8 gates / 默认 `error` / v1.2 特性），建议后续英文轮次补齐。
2. REV §6-O3（低）：tutorial L2244–2247 改指 `examples/67_adt_patterns` 后句内重复，且把 example 称为“片段”，语义不错、可读性略降。
3. REV §6-O4（口径）：README 727→259 后历史 `README.md#L*` 锚点大面积越界；`check-docs` 按 DOC-89 只管“行号 ≤ 文件长度”，本轮只补 issue 直接暴露的两条 pin，未逐条重写历史锚点语义。
4. REV §6-O5（低）：矩阵 4 行（`?.`、`foreach`、自定义下标、函子）的 README 单元指向 §3，但 §3 未逐项点名；属指针精度问题，留待后续文档轮次。
5. REV §7：未跑完整 `selfhost/check-all.sh`（8 道硬门禁），未联网核验外部链接，英文镜像未逐句审译，`ct -v` 安装态未验证，GitHub/VS Code 实际渲染未验证。
6. 联动：DOC-102 已由 REV 复核并置 `verified`（签收 `a4640f46`）；本 issue 与 DOC-102 的同批联动项（README 章节号、`0.12` 片段引用、片段计数）已闭合——新 README 不再硬编码 tutorial 章节号，tutorial 两处已改指 `examples/67_adt_patterns`，矩阵计数同步为 3 个 `.ct`。
