# DOC-101 · README 首屏与样例代表性（v1.2 大改）

| 项 | 值 |
| --- | --- |
| 模块 | docs（项目首页） |
| 定性 | 文档重写（入口结构 + 样例选择） |
| 严重度 | **High** |
| 锚点 | `19522642`（2026-11-28）；README 自 `22bc8380` 起未变 |
| 依据 | [README 结构评审](../../docs/reviews/2026-11-28-readme-structure-review.md)、[样例代表性评审](../../docs/reviews/2026-11-28-docs-sample-representativeness-review.md) |
| 状态 | open |
| 负责人 | DEV（写作）；EDITOR（编排/签收）；REQ（主张与验收） |
| 处置证据 | 待交付；交付后在此登记提交与门禁末行 |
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
