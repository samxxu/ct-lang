# selfhost 重构统一施工方案（REF-1）

- 席位：ARCH（统一方案作者；预算定式与批次边界送 EDITOR 签收）
- 性质：**施工前**的统一文档，不是判决书复述；分歧在此收成决定。
- 基线：`6761f225f`（判据与证据口径）；证据集 [verify.json](../../battle/selfhost-refactor-1/verify.json)。
- 依据：[battle/selfhost-refactor-1 判决书](../../battle/selfhost-refactor-1/verdict.md)、
  [模块切分](../design/2026-12-04-selfhost-module-map.md)、
  [模块颗粒度](../design/2026-12-04-selfhost-module-granularity.md)、
  [代码评审](../reviews/2026-12-04-selfhost-oo-review.md)、
  [D-038](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-038.md)、[v1-PH-3 卡](../phases/v1-PH-3/card.md)、
  [AGENTS §0.7](../../AGENTS.md)。

## 0 一页结论

- **目标**：14 个一级模块落位；108 个类型节点建成；叶子服务对外面不透明；预算收敛到
  800 行/单元、250 行/函数、12 字段/行为类型、12 方法/类型；四类直读棘轮归零。
- **终点**：判决 §3.1 的「重构完成」只能在 §2 全部命令绿后使用；此前一律只写「交付」。
- **预算定式**：采用 **`108 × 800`**。名义容量为 108 个类型单元、每单元 ≤800 行；
  因 `108 × 800 = 86,400` 比代码行 86,422 少 22 行，机器判据放宽为 **单元 108–109、
  单单元 ≤800、代码行 ≤86,422**；`600` 只作 stretch，不写进 P0 硬门禁。
- **路线**：先收口 `v1.3.1`（含卡面对账）→ P0 → P1 → P2 → P3 → P4 → P5；G2 在 G1 之后
  逐子模块增量，不占主线。
- **先决条件**：预算 ADR 签收、J-1 命令集可跑、J-4 迁移面重钉、卡面账实对齐；四者完成前
  任何层不得命名「交付」。
- **已实测基数**：代码行 86,422、总行 97,876、单元 95；import 1,250、namespace 108、
  工具路径 35；四类直读 8,749（`self->lex->` 1,977 / `->arena->nodes[` 3,876 /
  `->sup->` 2,261 / `->sym->` 635）。J-3/J-5/J-6/J-7 仍未验，本方案不把它们写成已验证。

## 1 意见统一表

| 争点 | REQ | ARCH | 统一结论 | 依据（判决锚点） |
| --- | --- | --- | --- | --- |
| B-1 完成定义 | 全量 DoD；中间态只叫里程碑 | 分层交付，G1 可单独宣告完成 | **全量 DoD 是唯一终点，分层只是里程碑；`G1` 只能写「G1 交付」，J-1 命令集齐备前连「交付」也不得写** | §0.1、§1、§3.1 |
| B-2 模块数 | G1 14 先落，G2 31 做满 | 只做 G1 14 | **G1 14 先落；G2 31 只是候选上限，逐子模块过 co-change <0.4 与数据可分才增** | §0.2、§1 |
| B-3 预算闭合 | 先解方程：145 单元 / 砍 25% / 800 | 先钉 1000/400，不承诺 600 | **`108 × 800` 定式；600 为 stretch，ADR 前不作硬门禁** | §0.3、§1、§2 |
| B-4 不透明化 | 只做叶子 | 连链宿主一起 | **只做 `Lexer`/`Arena`/`Symbols` 对外面；宿主列为非目标，等 J-5/J-6 另立** | §0.4、§1 |
| B-5 语义抽出 | P2 单开、串行 | 与模块迁移合批 | **只把 grammar + semantics 合批；J-7 三件套齐备才合入，禁止扩散到 emit/LIR** | §0.5、§1 |
| B-6 验收证据 | 逐字节 + 诊断逐字 + 双实例 + 全量门禁 | 符号/黄金哈希为主，逐字节只 P0/P1 | **逐字节只作 P0/P1 内部安全网；诊断逐字 + 双实例是硬判据；对外按 D-038 不承诺逐字节** | §0.6、§1 |

**双方各让了什么**：REQ 让出「600 硬门禁」与「108 单元 + 600」，不再把 31 写成承诺；
ARCH 让出「G1 可宣告完成」「P2 完全串行」「宿主不透明进本方案」，接受全量 DoD 为唯一终点。

## 2 完成定义（DoD）

### 2.1 结构

- 一级目录恰为 14 个模块名；根只留 `main.ct`；旧 `frontend/`、`backend/`、`runtime/`、`tool/` 不再作为模块目录存在。
- 每个模块一份 `module.toml`，含 `owns` / `types` / `exports` / `deps` 四段。
- 命令：`test "$(find selfhost/ct-ast -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')" = 14`；`test "$(find selfhost/ct-ast -maxdepth 1 -type f -name '*.ct' | wc -l | tr -d ' ')" = 1`；`python3 tools/module_check.py --check --recursive`。

### 2.2 类型

- 108 个类型节点 = 14 个主类型 + 94 个附属类型（设计级估算）；清单落 `selfhost/types.tsv`，每行标 `kind=value|session|host|row`。
- **D-050（2026-12-06）**：108 不是 `types.tsv` 行数门禁（它是 D-040 D1 的 `.ct` 单元容量口径与设计估算）；E5-7 判真实清单 + 无空壳 + 行为类型 ≤12/12，总数只记录。真实拆分允许增行。
- 每个 value/session/host 类型必须能在无单例、无 CLI 下构造两个实例，并附一条不变量断言。
- 命令：`python3 tools/module_check.py --types`；`python3 tools/module_check.py --two-instance`
  （**W6/G1 目标；命令尚未实现**；W2 的双实例由 `test/ref1/w2_*.ct` 覆盖，见 [J-1 spec §2.3](ref1-j1-spec.md) 的 W2 注）。

### 2.3 规模

- 单元 108–109；单单元 ≤800 行；函数 ≤250 行；行为类型字段 ≤12；方法 ≤12；代码行 ≤86,422（不得靠增量代码突破 800 的容量）。
- 命令：`find selfhost/ct-ast -name '*.ct' -exec wc -l {} + | awk '$2!="total" && $1>800 {print; bad=1} END{exit bad}'`；`find selfhost/ct-ast -name '*.ct' | wc -l`（108–109）；`find selfhost/ct-ast -name '*.ct' -exec cat {} + | grep -vE '^\s*$' | grep -vE '^\s*(//|/\*|\*)' | wc -l`（≤86,422）；`python3 tools/fn_size.py --check --all --max 250`；`python3 tools/module_check.py --limits --fields 12 --methods 12`。
- 行/记录类型（`kind=row`）按格式审批，不受 12 字段限制；行为类型不受豁免。

### 2.4 接口

- 每个模块对外入口 ≤3（facade 方法或窄 `pub` 函数族）；主类型 facade 方法 ≤10。
- 叶子服务 `Lexer`/`Arena`/`Symbols` 字段可见性为 0；生成头中不出现字段定义。
- 不加 supertrait（[language-spec.md:1890](../language-spec.md)）；不新增 Visitor。
- 命令：`python3 tools/module_check.py --exports --max 3`；`python3 tools/module_check.py --opaque --leaves Lexer,Arena,Symbols`。

### 2.5 门禁

- 全量门禁：`sh selfhost/check-all.sh`、`sh selfhost/check-seed.sh` 连续两轮一致、`python3 test/docs/check-docs.py`。
- 直读棘轮：`python3 tools/direct_read_check.py --check --expect 0`（终局）；中间批次按 §5 阈值只减不增。
- 「重构完成」只在以上全部绿、且 §3 的 14 模块与 §2.2 的 108 节点同时成立时使用。

## 3 目标结构

| # | 模块 | 职责（独占的设计决定） | 主类型 | 目标单元数 | 归属批次 |
| --- | --- | --- | --- | ---: | --- |
| 1 | `source` | 位置与文本表示：行/列/offset/切片 | `SourceFile` | 4 | P1 |
| 2 | `lex` | 源文本如何切成 token；游标与回退 | `Lexer` | 4 | P1 |
| 3 | `ast` | 树如何存：节点记录、kind 视图、节点引用 | `Arena` | 5 | P1 |
| 4 | `grammar` | token 如何变成 AST；调用形与类型拼写的识别 | `Parser` | 16 | P2（边界）→ P3（调用形） |
| 5 | `symbols` | 名字、作用域、类型/结构/trait 表的事实 | `Symbols` | 10 | P3 |
| 6 | `semantics` | 什么样的程序合法：类型、转换、装箱、所有权 | `TypeChecker` | 7 | P2 |
| 7 | `tir` | 带类型的影子 IR 如何建 | `TModule` | 10 | P3 |
| 8 | `lir` | C 形状的 IR 如何降级；清理规划 | `LModule` | 9 | P4 |
| 9 | `emit` | C 文本长什么样；header/body/match 分写 | `Emitter` | 8 | P4 |
| 10 | `program` | 单元、import、map 绑定、调用图 | `Program` | 8 | P0 |
| 11 | `build` | 一次构建如何编排：缓存、cc、内置层 | `Module` | 8 | P5 |
| 12 | `diag` | 诊断码、消息、格式、计数 | `Diag` | 5 | P3 |
| 13 | `pkg` | 包索引/锁/安装规则 | `Pkg` | 8 | P5 |
| 14 | `cli` | 命令与选项 | `Driver` | 6 | P5 |
| **合计** | — | — | — | **108** | — |

> 目标单元数是类型节点口径，允许 ±1 的合并/拆分；任何偏离必须同时更新 `types.tsv` 的
> `kind` 与 `module` 两列，并由 `module_check --types` 复算。
> **G1 与批次**：`G1 交付 = 14 个一级模块目录全部落位 + 每个模块有 module.toml + 无反向 import + 旧目录消失`，判定点在 **P5 末**；P0/P1/P3/P4 只判各自的「P0 交付」「P1 交付」等，不得提前叫 G1；G2 只在 G1 交付后逐个子模块评估，不并行。
> 这是对判决 §3.1 G1 触发条件的一处澄清（判决把「P0/P1 用例」与「14 目录」并列），随方案送 EDITOR 追加签收。

### 3.1 错位/新建类型迁移（10 组）

| # | 类型（现字段） | 今天在 | 迁往 | 理由 |
| --- | --- | --- | --- | --- |
| 1 | `Unit`（30） | `frontend/module` | `program` | emit/parse 只读它；放 build 造成反向依赖 |
| 2 | `MapTable`（20）/`MapBind`（15）/`Call`（3） | `frontend/module` | `program` | map 绑定与调用图是程序模型，不是构建编排 |
| 3 | `Memory`（15） | `backend/mem` | `semantics` | 它是所有权分析，不是内存胶水 |
| 4 | `OwnershipPlanner`（4） | `backend/emit` | `semantics` | 同一决定应与 LIR 的 `lw_sb_*` 共用一个分析器 |
| 5 | `lw_pw_*` 打印器 | `backend/lir` | `emit` | LIR→C 是发射，不是降级 |
| 6 | `SourceFile`/`Span`/`Pos`/`LineIndex`（新建） | 无 | `source` | 位置是 198 组裸 `(int line,int col)` |
| 7 | `TokenStream`（新建） | 无 | `lex` | peek/next/expect/mark/reset 是独立会话 |
| 8 | `NodeRef`（新建） | 无 | `ast` | 节点索引 + kind 视图，替代直接读 `nodes[]` |
| 9 | `OutConv`（7）/`ArgTemp`（5） | `runtime/arena` | `grammar` | 转换/临时量是 parser 的改写概念 |
| 10 | `PatCtx`/`PatGroup`/`PatBind` | `frontend/parse` | `grammar` | 归 `PatternTable`，不做 `Stmt` 的散字段 |

## 4 分批方案

### P0 程序模型与门禁基础设施

- **范围**：抽出 `program`；把 J-1/J-4 从「判据」变成可跑命令。
- **关键迁移**：`Unit`/`MapTable`/`MapBind`/`Call` 移出 `frontend/module`，统一落顶层 `program/`；`Boundary`（`ModuleBoundary`）**留 `build/`**（[D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)：它 import emit/grammar/semantics/build，属构建工具面，迁 `program/` 会造四条反边）（若脚本先写 `frontend/program/`，必须在同一批平移，不得留中间路径）；`emit` 删除对 `frontend::module` 的 import；新建 `module.toml`；`module_check` 递归化；`unit-name-lint.sh` 递归化；`fn_size.py` 前缀扩展；新增 `direct_read_check.py` 与 J-4 迁移面清单。
- **验收命令**：`grep -rn 'import frontend::module' selfhost/ct-ast/backend/emit | wc -l`（=0）；`python3 tools/layering_check.py`；`python3 tools/module_check.py --check --recursive`；`sh selfhost/unit-name-lint.sh selfhost/ct-ast`；`python3 tools/fn_size.py --check --all --max 250`；`sh selfhost/check-ast.sh`。
- **回滚边界**：一模块一提交；`git revert <sha>`；W1 的 seed 重钉按 [D-042](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-042.md) 与源提交同批回滚；用户语料生成 C 应逐字节不变，变化即 P0 缺陷（编译器自身 seed 随 namespace/路径变化，见 D-042）。
- **签收席位**：DEV 实现、VERIFY 红证、EDITOR 范围与证据；ARCH 提供 `module.toml` 规格。
- **前置证据**：预算 ADR 已签；J-4 清单已重钉；卡面账实已对齐；J-1 脚本规格已定。

### P1 基础类型与叶子入口（`source`/`lex`/`ast`）

- **范围**：`SourceFile`/`Span`/`Pos`/`LineIndex`、`TokenStream`、`NodeRef`；`Lexer`/`Arena` 对外面不透明。
- **关键迁移**：198 组位置参数换 `Span`；`lex->` 直读改 `TokenStream`；`nodes[` 改 `NodeRef`；叶子字段私有化，对外方法数 ≤6（`Lexer`）/≤5（`Arena`）。
- **验收命令**：新类型双实例单测；`python3 tools/direct_read_check.py --check --max 8400`；`sh test/goldens/check-emit-goldens.sh`；`sh selfhost/check-all.sh`；J-5 的生成 C diff + 调用开销探针 + 回滚路径三件齐备。
- **回滚边界**：一类型一提交；叶子不透明单独提交；`git revert` 恢复字段可见性；生成 C 变化时先回滚而不是重钉 seed。
- **签收席位**：DEV、VERIFY（含 J-5 探针复跑）、EDITOR；ARCH 锁 API 清单。
- **前置证据**：P0 交付；J-5 三件套对 `Lexer`/`Arena` 须已通过；J-1 直读脚本可跑。

### P2 语义边界（`grammar` + `semantics`）

- **范围**：`chk_*` 与 `Memory` 从 parse 拔出；`semantics` 成为独立检查遍；`OwnershipPlanner` 迁入并供 emit/LIR 共用；仅这两个家族。
- **关键迁移**：61 处 `chk_*`、591 处 `mem->` 改走 `semantics` 入口；`grammar` 只保留 token→AST 与识别；`parse→type/mem` 计数归零；禁止 `semantics` import emit/LIR。
- **验收命令**：J-7 三件套——诊断逐字（`ct check` 跑 `test/errors/` 全量，按 `path:line:col: code: text` 排序后与基线 diff）、`--types` 用例（`sh test/ast/c2p_limits.sh`）、生成 C 对照（`sh test/goldens/check-emit-goldens.sh`）；`grep -rn 'import backend::emit\|import backend::lir' selfhost/ct-ast/semantics | wc -l`（=0）；`python3 tools/direct_read_check.py --check --max 7000`。
- **回滚边界**：semantics 抽出与 grammar 边界各一提交；`git revert` 单批回退；golden 差异逐条签收，不得整批重钉。
- **签收席位**：DEV、VERIFY（J-7 三组命令）、EDITOR（范围）；ARCH 定边界。
- **前置证据**：P1 交付；J-7 三件套在基线跑通并留输出；J-8 的红灯窗口与恢复判据已写。

### P3 符号/影子 IR/诊断与调用形（`symbols`/`tir`/`diag`）

- **范围**：`Scope` 与各表从 60 字段宿主拆出；`Symbols` 对外面不透明；`TBuilder`/`TModule` 入口收窄；`diag` 会话化；`CallSite`/`TypeSpelling`/`PrecedenceChain` 在 `grammar` 内落位（不改变模块归属）。
- **关键迁移**：`Symbols` 字段私有，对外 ≤10 方法；`g_symbols` 单例退场；`TBuilder` 的 8 个 `switch`/180 case 逐步迁 `match`；`Diag` 错误态进会话。
- **验收命令**：`python3 tools/module_check.py --opaque --leaves Symbols`；`python3 tools/direct_read_check.py --check --max 5500`；`sh test/ast/sh120_split.sh`；`sh selfhost/check-all.sh`；`sh selfhost/check-seed.sh` 两轮。
- **回滚边界**：一子模块一提交；`git revert`；seed 仅在 golden 差异签收后重钉。
- **签收席位**：DEV、VERIFY、EDITOR；ARCH 确认 `Scope` 边界。
- **前置证据**：P2 交付；J-5 对 `Symbols` 补齐；J-3 在该家族内须已复算（G2 前置，不阻塞 G1）。

### P4 发射与 LIR（`emit`/`lir`）

- **范围**：`lw_pw_*` 打印器归 `emit`；`g_lir_out` 退场；`Emitter` 分 header/body/match；`OwnershipAnalyzer` 由 emit 与 LIR 双消费。
- **关键迁移**：388 处 `g_lir_out` 归零；`EmitExpr`/`EmitDecl` 按 writer 拆；`CleanupPlanner` 只保留降级职责；删除 `lw_sb_*` 与 `OwnershipPlanner` 的重复决策。
- **验收命令**：`grep -rn 'g_lir_out' selfhost/ct-ast | wc -l`（=0）；`sh test/goldens/check-emit-goldens.sh`；`sh test/ir/run.sh`；`python3 tools/direct_read_check.py --check --max 3000`；`find selfhost/ct-ast -name '*.ct' -exec wc -l {} + | awk '$2!="total" && $1>3200 {print; bad=1} END{exit bad}'`。
- **回滚边界**：打印器归位与 writer 拆分分开提交；`git revert` 恢复 LIR 打印；golden 差异逐条签收，seed 发版时统一重钉。
- **签收席位**：DEV、VERIFY、EDITOR；ARCH 确认所有权决策只有一个 owner。
- **前置证据**：P3 交付；J-7 在 P2 后持续绿；P4 的 `--ir` 对拍基线在案。

### P5 构建/CLI/包与收口（`build`/`cli`/`pkg`）

- **范围**：`Options`/`Command` 类型；`Module` 只做编排；`pkg` 维持已成熟拆分；执行终局预算与 DoD 复跑。
- **关键迁移**：`run` 868 行拆成 `Command` + 子命令；`build` 只依赖 `program`/`semantics`/`emit`/`lir`；`pkg` 不加新子模块，除非单个子模块过 co-change <0.4。
- **验收命令**：§2 全部门禁；`sh selfhost/check-all.sh`；`sh selfhost/check-seed.sh` 两轮；`python3 tools/module_check.py --check --recursive`；`python3 tools/direct_read_check.py --check --expect 0`。
- **回滚边界**：子命令一提交；`git revert`；终局预算只许下调，不得因收口放宽阈值。
- **签收席位**：DEV、VERIFY、EDITOR；REQ/REVIEW 签收终局命名。
- **前置证据**：P4 交付；J-10 每批回滚清单已归档；J-11 发布窗口矩阵无冲突。

## 5 预算棘轮

| 阶段 | 单单元上限 | >800 行单元 | 函数上限 | 行为类型字段 | 方法上限 | 四类直读 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 当前（基线） | 7,106 | 34 | 910 | 73 | 97 | 8,749 |
| P0 | 7,106 | 34 | 910 | 73 | 97 | ≤8,749 |
| P1 | 7,106 | 34 | 910 | 73 | 97 | ≤8,400 |
| P2 | 6,600 | ≤30 | 660 | 60 | 87 | ≤7,000 |
| P3 | 4,900 | ≤20 | 500 | 40 | 60 | ≤5,500 |
| P4 | 3,200 | ≤10 | 400 | 20 | 30 | ≤3,000 |
| 终局 | **800** | **0** | **250** | **12** | **12** | **0** |

- 每阶段先出红再转绿；阈值只减不增。任何一次上调必须由 EDITOR 在批次证据上签收。
- `600` 是终局之后的 stretch，不进入 P0–P5 的硬门禁；`108 × 600` 已被 J-2 证伪。

## 6 不透明化

| 叶子 | 现字段 | 对外面（方法上限） | 批次 | 前置证据 |
| --- | ---: | --- | --- | --- |
| `Lexer` | 17 | `init`/`next`/`peek`/`mark`/`reset`/`span`（6） | P1 | J-5 |
| `Arena` | 9 | `new`/`get`/`child`/`len`/`text`（5） | P1 | J-5 |
| `Symbols` | 60 | 作用域、查找、类型/结构/trait/函数表各一入口（≤10） | P3 | J-5 |

- **J-5 三件**：① 生成 C diff（`sh test/goldens/check-emit-goldens.sh`，差异逐条签收）；
  ② 调用开销探针（同一夹具调用 `lex_next`/`arena_get` 一千万次，ns/op 增幅 ≤3%，超出须书面例外）；
  ③ 回滚路径（每叶子单独提交，`git revert <sha>` 即恢复字段可见性；seed 不随叶子重钉）。
- **为什么宿主不在本方案**：四类直读合计 8,749，叶子只占 1,977（22.6%），宿主占 77.4%；
  J-6 的 15 个角色切片未验，判决 §0.4 只批叶子。任何宿主不透明化必须另立 battle，先交
  J-6 的逐切片编译结果与失败项清单。

## 7 语义抽出

| 关注点 | `grammar` | `semantics` |
| --- | --- | --- |
| 知识 | token→AST；调用形/类型拼写的**识别** | 程序合法性：类型、转换、装箱、所有权 |
| 数据 | AST 只读；不写类型/所有权状态 | 拥有类型与所有权判定；输出诊断 |
| 依赖 | source/lex/ast/sym/diag/program | ast/sym/grammar（只读 AST） |
| 禁止 | 直接调 `Memory`/`chk_*` 改状态 | import `emit`/`lir`；反向依赖调用方 |

- **J-7 三件套（合入前必须同时绿）**：
  1. 诊断逐字：`ct check` 跑 `test/errors/` 全量，按 `path:line:col: code: text` 排序后与基线 diff；
  2. `--types` 用例：`sh test/ast/c2p_limits.sh`，新增 `--types` 正负例必须同批；
  3. 生成 C 对照：`sh test/goldens/check-emit-goldens.sh` 与 `--emit-c` 语料 diff。
- **禁止扩散**：P2 只动 `grammar`/`semantics`；`emit`/`LIR` 的所有权消费者在 P4 接入，
  不得在 P2 顺手改 `em_*`/`lw_*`。命令：
  `git diff --name-only <P2-base>..<P2-head> | grep -E 'backend/(emit|lir)/'` 必须为空。

## 8 迁移机制

- **import/namespace**：按 1,250 条 import、108 条 namespace 逐模块重写；一模块一提交，
  提交内只做移动 + 改路径 + 改工具表，不夹行为改动。
- **工具路径**：35 条 `selfhost/ct-ast` 引用分属 `fn_size.py`、`layering_check.py`、
  `unit_layout_check.py`、`lower_layout_check.py`、`limits_sync.py`、`sh94_slice_audit.py`、
  `check-ast.sh`、`test/probes/p88_*`（证据脚本/清单）、`dogfood_baseline.json` 等；每模块提交必须同步路径表，
  以 `grep -rn 'selfhost/ct-ast' tools/*.py tools/*.sh | wc -l` 守住不回退。
- **seed 重钉**：只在发版重钉；P0/P1 以生成 C 不变为前提；任何 golden 差异必须有逐条清单
  与 REV 签收，`sh selfhost/check-seed.sh` 两轮一致。
- **goldens/P85**：`sh test/goldens/check-emit-goldens.sh`、P85 语料哈希只在对应批次
  明确改动产物时更新，更新文件与代码同批提交。
- **门禁计数**：新增 `module_check` 会使 `check-all.sh` 的 hard gate 数变化；
  必须同步 `README.md`、`docs/README.md`、`docs/glossary.md`、`issues/README.md` 的 marker、
  `.github/workflows/ci.yml` 与 `Makefile`，最后跑 `python3 test/docs/check-docs.py`。

## 9 与发布的关系

- **先收口 `v1.3.1`**：S8–S12 代码已落地；剩余是 E3-9…E3-15 的验证、签收与发布；卡面 `:9`/`:124` 仍写「未开工/待开工」，先对账。
- **不并行**：重构批次不与 `v1.3.1` 发布窗口并行改同一批生成物；冲突矩阵由 REQ 起草、
  RELEASE 侧确认（J-11）。
- **工作代号**：统一用 `REF-1`；phase 卡编号由 REQ 分配，本方案不占版本位。
- **版本**：不随每批 bump；P0–P5 是主线内的重构批，发版仍由 phase 卡收口。

## 10 证据缺口与前置

| 判据 | 缺什么 | 谁补 | 哪批前 | 不满足时禁止什么 |
| --- | --- | --- | --- | --- |
| J-1 | 递归 `module_check`、直读脚本、`fn_size` 前缀扩展 | ARCH 规格、DEV 实现、VERIFY 复跑 | 任何层命名「交付」前 | 禁止写「交付」「完成」 |
| J-3 | 7 家族 co-change 矩阵 + 子模块入口数 | VERIFY 复算、REQ 修正口径 | G2 首个子模块前 | 禁止把 31 写成承诺 |
| J-4 | 1,250/108/35 与材料 1,243/94/16 的差异清单 | VERIFY 出清单、REQ/ARCH 更正 | P0 第一笔提交前 | 禁止搬目录 |
| J-5 | 生成 C diff + 调用开销探针 + 回滚 | DEV 提、VERIFY 复跑 | 叶子不透明化合入前 | 禁止宣称「不透明化完成」 |
| J-6 | 15 个角色切片在宿主不透明下逐项编译 | VERIFY（需编译环境） | 任何宿主不透明化前 | 禁止动链宿主 |
| J-7 | 345 诊断逐字、`--types`、生成 C 三组命令 | VERIFY 跑基线、DEV 提供入口 | P2 合入前 | 禁止合入 P2 |
| J-8 | 红灯窗口、责任人、恢复判据 | ARCH 起草、EDITOR 签收 | 任一迁移批前 | 禁止开工该批 |
| J-9 | 可发布/不可发布清单 + 卡面对账 | 判决 §3 为初版、REQ 落卡 | G1 交付宣告前 | 禁止命名「交付」 |
| J-10 | 每批回滚命令或提交边界 | DEV 提、VERIFY 验 | 每批合入前 | 禁止合入 |
| J-11 | 重构 × 发布窗口提交矩阵 | REQ 起草、DEV 确认 | 与发布并行前 | 禁止并行 |
| J-12 | 逐批签收表 | REQ 起草、EDITOR 签收 | 第一批开工前 | 禁止开工 |

## 11 风险与回滚

| 风险 | 触发信号 | 缓解 | 回滚 |
| --- | --- | --- | --- |
| 1,250 条 import 重写引入隐藏反向依赖 | `module_check` 报未声明 import | 一模块一提交；先 P0 走通 | `git revert` 单模块提交 |
| 生成 C 在 P2/P4 变化 | golden diff 非空 | 逐条清单 + REV 签收；不整批重钉 | 回滚该批，恢复旧产物 |
| `Expr` 单写者窗口冲突 | 并行分支改同一文件 | 排期隔离；P2 期间冻结该文件的其他改动 | 丢弃分支，按提交边界重做 |
| P2 行为回归 | J-7 诊断/`--types`/C 对照任一红 | 三件套齐全再合；禁止扩散 emit/LIR | 整批 revert，保留证据 |
| G2 过度切分 | co-change ≥0.4 或数据不可分 | 子模块级门禁，不增则并回 | 删除子目录，回父模块 |
| 门禁计数漂移 | `check-docs` 报 hard gate 数不一致 | 同步 6 处计数文件 | 回滚该门禁提交 |

## 12 命名与禁词

- 唯一合法状态词：`P0 交付`、`P1 交付`、`G1 交付`、`G2-<family> 交付`、`重构完成`。
- 「交付」= 该层判据齐备且可复跑；「完成」= §2 全量绿。二者不得互换。
- 叶子不透明化只能写「叶子不透明化已落地（宿主未做）」；31 只能写「候选上限（待 co-change 复算）」；
  600 只能写「stretch，ADR 后另议」。
- 其余禁词、可发布清单与 §3.1 状态表以判决 §3 为准，本文不复制全文。

## 13 非目标

- 不做链宿主不透明化；不把「叶子完成」写成「不透明化完成」。
- 不以 G3（一类型一模块）为目标；不为每个函数建类型。
- 不加 supertrait、不引入 Visitor、不把 IR 行类型化。
- 不在 ADR 前把 600 写成硬门禁；不把 `108 × 600` 当默认口径。
- 不在 J-3 前承诺 31 个子模块；不把 P2 扩散到 emit/LIR。
- 不把 `--emit-c` 逐字节写成对外契约（D-038 边界）。
- 不做大爆炸重写；不按行数硬切文件。

## 14 待签收决策

| # | 决策 | 取值 | 签收 | 未签收时的执行口径 |
| --- | --- | --- | --- | --- |
| D1 | 预算定式 | `108 × 800`（单元 108–109，代码行 ≤86,422） | EDITOR | 按当前最大值做棘轮下调，不启用 600 硬门禁 |
| D2 | 一级模块数与 G1 判定点 | G1 = 14，判定点 P5 末；G2 31 仅为候选上限 | EDITOR | 只落 14，不建 G2 子目录 |
| D3 | 不透明化范围 | 仅 `Lexer`/`Arena`/`Symbols` 对外面 | EDITOR | 先不动任何宿主；叶子按 J-5 单独合入 |
| D4 | P2 合批范围 | 仅 `grammar` + `semantics` | EDITOR | P2 不合入，其余批次照常 |

> 本方案的四项决策随方案送 EDITOR 签收；签收前按上表「未签收口径」执行，不用未决状态
> 阻塞 P0。ADR 技术设计与选型归 ARCH，签收归 EDITOR（[AGENTS §0.7](../../AGENTS.md)）。
