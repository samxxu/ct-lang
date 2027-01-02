# selfhost/ct-ast 代码评审报告（2026-12-04，交付主张方评估）

> 中文
>
> **性质：只读评审。** 本轮未改源码、未改 `bootstrap/`、不提交；只产出本报告与两份设计附件。
> **基线：** `HEAD = 6761f225f`（评审起点 `e6b634a3`；期间并行会话推进了 3 个提交 LANG-53 S4/S5，+466 行。本报告数字按 6761f225f 重算，结论不变）。
> **范围：** `selfhost/ct-ast/**/*.ct`（95 个单元、97,876 行）；不含 `lib/`、`test/`、`examples/`。
> **配套附件：** [模块切分：细胞式分解](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-12-04-selfhost-module-map.md)（14 模块 / 类型树）、[模块颗粒度与上限](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-12-04-selfhost-module-granularity.md)（G1/G2/G3、子目录、supertrait）。
> **口径：** churn 取 `git log --since=2026-09-01`（861 次触碰 `selfhost/ct-ast` 的提交）；类型/字段/直读为文本扫描；行数 `wc -l`；代码行去注释/空行。局限见 §8。

## 0 判决

> 评分为「相对本报告 §1 标准」的判断，不是行业基线。

| 维度 | 评分 | 一句话 |
| --- | --- | --- |
| 模块化 | **2/5** | 18 个目录是「阶段」，不是模块；`frontend/parse` 35,410 行 / 依赖 9 个模块 |
| 类型设计 | **1/5** | 210 个 `struct` 只有 15 个带行为，195 个是数据袋；领域概念全是裸 `int`/`const char *` |
| 封装 | **1/5** | 语言支持不透明类型，本仓 **0/210** 使用；跨类型直读 9,855 次 |
| 规模 | **2/5** | 29 个单元 >1000 行（占代码行 74.2%），18 个函数 >400 行 |
| 语言自用 | **2/5** | `match` 28 处、`Vec<T>` 45 处；`own`/`defer`/`?`/`map trait`/`into` 几乎为 0 |
| 门禁 | **3/5** | 已有 fn_size / layering / limits / p88 / layout 棘轮，但覆盖窄、目录命名无门禁 |

**五条结论**

1. **问题不是文件大，是类型少。** 文件大是「一个阶段对象 + 一堆读它字段的函数」的必然结果；先切文件只会把融合关系藏进更小的文件（`Expr` 从 6,425 涨回 7,106 就是先例）。
2. **「类型之间互动」目前不存在。** 只有 15 个类型有行为（45 个 `use`），且其中 6 个是 43–73 字段的阶段机器；`self->lex->` 2,754 次、`->arena->nodes[` 4,178 次、`->sup->` 2,261 次、`->sym->` 662 次——这是「封装只存在于命名上」的度量。
3. **四处「功能仍是一体」**，是切分无效的根源：文法+语义+所有权（`parse→type` 18 处、`parse→Memory` 68 处）、降级+打印（`g_lir_out` 388 处）、编排+程序模型（`Unit`/`MapTable` 被 emit/parse 反向依赖）、发射+所有权决策（`OwnershipPlanner` 与 LIR `lw_sb_*` 两份）。
4. **语言特性自用不足**：编译器实现了 ADT/`match`、不透明类型、`own`/`Drop`/`defer`/`?`/`map trait`/`into`，自己的代码里只用了 `match` 与 `Vec<T>`；唯一用 `Result<T>`/`?` 的单元是 `runtime/text/Intern.h.ct`。这直接削弱「自家代码是最佳样例」的说服力。
5. **路线**：先模块边界 → 用例合同 → 数据归属 → 角色类型 → facade（最后），按 P0–P5 分片；每片以「生成 C 逐字节 + 门禁 + 两实例单测」验收。**不按行数切文件，不给宿主再加 trait，不加 supertrait。**

**动机**：编译器是这门语言的第一个用户——它的类型分解、模块边界与特性用法，就是用户唯一能照抄的样例。自家代码做不到的，文档写再多也只是承诺。

## 1 评审标准（原则 → 判据）

| 原则 | 判据 | 本仓现状 |
| --- | --- | --- |
| 模块 = 一个设计决定 | 内部怎么改不波及别人；数据只有它写；不反向 import 消费者 | 4/14 模块成立（`lex`/`ast`/`diag`/`pkg`） |
| 主类型 = facade | 不拥有领域状态；方法数 = 用例数（≤10）；唯一 importer | 0 个纯 facade |
| 类型成立四条 | 有它才能违反的不变量；表示私有；两实例可独测；加特性只改一处 | **0 个全过**（`Diag` 2/4、`Lexer` 1/4、其余更低） |
| 规模预算 | 单元 ≤600 行；函数 ≤150 行；trait ≤12 方法；行为类型 ≤12 字段 | 39/98/12/36 个超标 |
| 切分只按边界 | 机械抽取 / 接口重构 / 行为重构分开；没有类型边界的搬家不做 | — |

**与既有设计的关系**：SH-126 蓝图（上下文 + 值对象 + 角色入口）的 B0–B4 已落地（`Lower` 拆 5 单元、`Symbols` 窄入口、`EmitExpr` 收窄、`build_main` 32 行）；本报告是**执行后复核**，新增的是「类型/模块视角」与「语言自用」两条度量，不推翻既有设计。

**预算不是拍脑袋**：当前文件行数中位数 487、函数行数中位数约 40，取「已经做得好的那一半」作上限。超标数量：文件 >600 行 39 个（>1000 29 个，>3000 7 个）；函数 >150 行 98 个（>400 18 个）；trait >12 方法 12 个（>20 7 个）；struct >12 字段 36 个（>40 9 个）。

### 1.1 评审方法（可复算）

1. **读法**：29 个 >1000 行单元的头注释与导出面全读，其余按目录抽样；对 `Expr.h.ct` 的 110 个函数逐个建调用图（`name(` 边），对 18 个 >400 行函数做形态抽样。
2. **统计**：`find selfhost/ct-ast -name '*.ct' -exec wc -l {} +`；函数/trait/字段/直读用去注释后的文本扫描；`git log --since=2026-09-01 --name-only` 做 churn 与 co-change。
3. **门禁**：`fn_size`、`layering_check`、`p85_inventory cycles`、`limits_sync`、`check-docs` 实跑（全绿）；其余未跑（§8）。
4. **只读**：不编译、不改源码；所有判断都能由上文命令或 `file:line` 复核。

## 2 事实基线

### 2.1 规模

| 指标 | 数值 |
| --- | --- |
| 单元 / 行 | 95 / 97,876（中位数 487） |
| >1000 / >2000 / >3000 | 29 / 12 / 7（合计占代码行 74.2%） |
| 函数 / >100 行 / >200 / >400 | 2,236 / 164 / 58 / 18 |
| trait / 方法数 >12 | 45 / 12（`SymbolOps` 87、`SupportOps` 69、`ModuleOps` 58） |
| 最大单元 | `Expr.h.ct` 7,106；`Module.h.ct` 6,511；`Parser.h.ct` 6,231；`EmitExpr.h.ct` 6,016 |
| 最大函数 | `lw_expr_body` 910、`Driver::run` 868、`em_expr_mcall` 663、`parse_decl_node` 660 |

### 2.2 类型盘点

| 类别 | 数量 | 证据 |
| --- | ---: | --- |
| 全部 `struct` | 210 | 95 个单元 |
| 带行为（有 `} use`） | **15** | 45 个 use 条目；6 个 43–73 字段 |
| 纯数据（0 `impl`） | **195** | `TModule`53、`LModule`48、`ct_lstmt`42、`Var`31、`Unit`30；SH-126 新 6 类亦然 |
| 不透明类型（混用字段可见性） | **0** | 语言支持（spec §4.11.2），本仓未用 |
| 领域概念以裸值表示 | — | 303 `const char *type…`；876 `int n/e…`；198 `(int line, int col)` |

### 2.3 跨类型直读（封装的反证）

| 直读 | 次数 | 热点 |
| --- | ---: | --- |
| `self->lex->` | 2,754 | Parser 558 / Expr 268 / Stmt 254 |
| `->arena->nodes[` | 4,178 | EmitExpr 813 / Expr 750 / Parser 392 |
| `->sup->` / `->sym->` | 2,261 / 662 | 全树 |

### 2.4 变更频率（谁在改、和谁一起改）

`frontend/parse` 1,196 次触碰（窗口内 861 次触碰 ct-ast 的提交）、`backend/emit` 546；文件头部：`Expr` 275、`Parser` 192、`Stmt` 182、`Emitter.h` 200、`Module` 163、`Symbols` 128。co-change（占较忙一方）：`Expr×Parser` 0.59、`Symbols×Parser` 0.69、`Module×Driver` 0.71、`EmitExpr×EmitDecl` 0.69、`TBuilder×Lower` 0.68；`Pkg×Install` ≈0。**结论：切分只对 co-change <0.4 的边界有意义。**

### 2.5 语言特性自用

| 特性 | 本仓使用 | 说明 |
| --- | ---: | --- |
| `match`（含 ADT 视图） | 28 处 | 5 个发射器判别器约 420 臂；`TBuilder` 仍是 8 个 `switch`/180 case/8 default |
| `Vec<T>` | 45 | 集中在 TIR/LIR 行 |
| `Result<T>` / `?` | 10 / 1 | 只在 `runtime/text/Intern.h.ct` |
| `own` / `use Drop` / `defer` / `errdefer` | 0 / 0 / 0 / 1 | 编译器全部手工清理 |
| `map trait` / `into {` | 0 / 0 | 只作为语法被实现 |
| 不透明类型 | 0 | 见 2.2 |

## 3 逐模块评估（14 个一级模块）

「当前最大单元」是切分前该模块最大文件；目标一律 ≤600 行。

| 模块 | 现况行 | 当前最大单元 | 目标类型数 | 现状 | 优先级 |
| --- | ---: | ---: | ---: | --- | --- |
| `source` | 0 | — | 3 | **缺**（位置是 198 组 int 对） | P1 |
| `lex` | 482 | 482 | 3 | 已独立（0 import），缺 `TokenStream` | P2 |
| `ast` | 604 | 359 | 4 | 已独立，缺 `NodeRef` | P2 |
| `grammar` | 35,410 | 7,106 | 6 | 功能整体：文法+检查+所有权+调用解析 | P0 |
| `symbols` | 5,733 | 4,841 | 5 | 近似模块；60 字段对象 + 87 入口 | P1 |
| `semantics` | 2,363 | 1,206 | 5 | **寄生**：`type` + `Memory`，被 parse 直调 | P1 |
| `tir` | 5,798 | 2,827 | 3 | 近似模块；`TBuilder` 未迁 match | P2 |
| `lir` | 9,844 | 3,096 | 3 | 降级+打印混住（`g_lir_out` 388） | P1 |
| `emit` | 17,920 | 6,016 | 6 | 功能整体；所有权决策在此 | P0 |
| `program` | 535 | 384 | 5 | **寄生在 build**（`Unit`/`MapTable`） | P0 |
| `build` | 9,596 | 6,511 | 4 | 编排正确、模型错误；被 emit 反向依赖 | P1 |
| `diag` | 1,397 | 1,275 | 3 | 码表与收集器混住 | P3 |
| `pkg` | 5,867 | 1,627 | 6 | **最成熟**：已拆 7 单元，co-change≈0 | P3 |
| `cli` | 1,909 | 1,311 | 4 | `run` 868 行，无 Options/Command | P2 |

## 4 关键发现

严重度：P1 阻断目标架构；P2 明确债务；P3 维护性。

| # | 问题 | 证据 | 处置 |
| --- | --- | --- | --- |
| F1 | 类型双峰：15 带行为 / 195 数据袋，中间层为空 | §2.2；`TModule`/`LModule` 0 impl | P1：角色类型 + 行记录分层 |
| F2 | 封装机制闲置：0/210 不透明，字段全部跨单元可见 | spec §4.11.2；`Lexer.h.ct:66`、`Arena.h.ct:207` | P1：叶子服务不透明 |
| F3 | 交互是读字段：9,855 次直读 | §2.3 | P1：入口补齐 + 表示边界棘轮 |
| F4 | 上帝对象：9 个 ≥40 字段 | `Expr`70、`Emitter`73、`Symbols`60、`Module`56 | P1：Session + 角色拆分 |
| F5 | 文法融合语义/所有权：parse 直调 type 18、Memory 68 | `ExprStaticType`/`ExprTypes`/`ParseSupport` | P1：semantics 独立成遍 |
| F6 | 双发射路径：`sb_*` 与 `lw_sb_*` 两份所有权决策 | `EmitExpr.h.ct:1481`、`LowerSession.h.ct:402`、`CleanupPlanner.h.ct:320` | P1：一个分析器两个消费者（保留 `test/ir` 对拍） |
| F7 | `aux` 隐式协议：同一数值多义（`%=` vs map 配方） | `Expr.h.ct:4445` vs `EmitExpr.h.ct:1560/2029` | P2：`CallSite` 类型取代 |
| F8 | 类型拼写知识散在 5 个单元 | `ExprStaticType`/`ExprTypes`/`ExprInstantiate`/`TypeInfer`/`SymbolsTypeText` | P2：`TypeSpelling` |
| F9 | 判别式未统一：`TBuilder` 180 case/8 default；打印器 72 case | `TBuilder.h.ct:660…2518`、`Lower.h.ct:1495/2355` | P2：迁 `match` + 门禁扩展 |
| F10 | 单例/无组合根：29 单元、74 个文件级状态符号 | SH-128 §4；`Driver.h.ct:418` | P2：Session + `cli` 组合根 |
| F11 | 巨函数 + 棘轮窄：18 个 >400 行，`fn_size` 只钉 5 个函数 | `tools/fn_size.py:43,60` | P2：预算按前缀扩展 |
| F12 | 文件规模：29 个 >1000 行（74.2% 代码） | §2.1 | P2（症状，随 F1–F6 下降） |
| F13 | 语言自用缺口：`own`/`defer`/`?`/`map`/`into` 近乎 0 | §2.5 | P2：新代码起用 + 样例化 |
| F14 | 搬家遗留：97 行孤儿注释；compile/LIR 注释矛盾 | `Stmt.h.ct:2632–2728`；`Lower.h.ct:363` vs `Driver.h.ct:1165` | P3 |
| F15 | 目录/命名门禁缺失：`unit-name-lint` 不递归 | `check-ast.sh:318` | P3：`module_check` + `module.toml` |

## 5 目标设计（摘要）

- **14 个一级模块**，`G2` 可切上限 **36** 个设计决定，建议落地 **31**；约 **108 个类型节点**（14 主 + 94 附）。详见模块图。
- **主类型 = facade**：不拥有领域状态（状态进 `ParseSession`/`BuildRun` 等）、方法数 = 用例数（≤10）、唯一 importer、子角色可独立构造。只对 `Parser`/`Module`/`Emitter`/`Driver` 四个顶层做。
- **顺序倒过来**：模块边界 → 用例合同 → 数据归属 → 角色类型 → facade（最后）。先写 facade 只会把旧上帝对象的方法换个名字转发。
- **目录 = 模块**：`source/ lex/ ast/ grammar/ symbols/ semantics/ tir/ lir/ emit/ program/ build/ diag/ pkg/ cli/`；G2 用子目录，规则是「家族根放 session + facade，子目录只放角色」；`module.toml` + `module_check` 做机械判据。
- **supertrait 不加**：45 个 trait 全单实现、无多态消费者、无默认方法体；组合（持窄入口指针）已能表达。触发条件见模块图 §9.3。
- **规模预算入闸**：单元 ≤600、函数 ≤150、trait ≤12、行为类型 ≤12 字段，按棘轮从当前最大值逐步下调。

### 5.1 请主张方裁定的四件事

1. **G2 落地规模**：只落 14 个一级模块，还是一次做到 31 个？后者要付 1,243 条 import 与 16 个工具路径表的代价。
2. **不透明化范围**：只把叶子服务（`Lexer`/`Arena`/`Symbols`）改不透明，还是连链宿主一起？后者会让 15 个角色 trait 的跨单元切片全部失效——本报告不建议。
3. **P2（语义抽出）的时机**：它改 `parse`/`type`/`Memory`，正是 churn 最高的地方；与 v1-PH-3 stage 2 并行还是排在其后，需要排期决策。
4. **规模预算是否即刻入闸**：立刻按 600/150/12/12 执行会红 39 个文件、98 个函数；建议棘轮从当前最大值逐片下调，而不是一次到位。

## 6 实施路线（每片独立可回滚）

| 批次 | 规模 | 内容 | 验收 | 依赖 |
| --- | --- | --- | --- | --- |
| **P0** 程序模型 | S | `Unit`/`MapTable`/`MapBind`/`Call`/`Boundary` 移出 build → `program`；emit/parse 改 import | emit 不再 import build；layering/cycles 绿；生成 C 与测试语料逐字节 | 无（最小、先行验证目录/门禁形态） |
| **P1** 基础类型 | M | `source`（`Span`/`Pos`）+ `TokenStream` + `NodeRef` | 新类型两实例单测；`lex->`/`nodes[` 计数棘轮下调；`--ir` 对拍 | P0 |
| **P2** 语义独立 | L | `chk_*` 与 `Memory` 从 parse 拔出 → `semantics`；`OwnershipAnalyzer` 供 emit/LIR 共用 | 345 条诊断逐字；`parse→type/mem` 计数归零；`--types` 用例 | P1 |
| **P3** 调用形与类型拼写 | L | `CallSite`、`TypeSpelling`、`PrecedenceChain`（表+循环）；`aux` 4..12 退场 | 5 组调用形用例；生成 C 逐字节；`match` 穷尽 | P2 |
| **P4** 发射与 LIR | M | emit 分 writer；LIR 打印器归位；`OwnershipPlanner` 双消费 | `g_lir_out` 归零；输出逐字节；`test/ir` G 段 | P3 |
| **P5** CLI 与收尾 | M/L | `Options`/`Command`；判别式统一（`TBuilder`/打印器）；大函数抽取；搬迁 | 全量 `check-all`；seed 两轮；预算达标 | P4 |

**完成判据（DoD）**：14 个模块目录 + 无 >600 行单元 + 无 >150 行函数 + 叶子服务全部不透明 + 直读棘轮归零 + `check-all`/seed 全绿；新代码开始使用 `own`/`defer`/`?`（F13）。

## 7 风险与非目标

**风险**：① 1,243 条 import / 94 条 namespace 重写 + 16 个工具路径表，必须一模块一提交；② semantics 抽出是行为重构，等价性靠「生成 C 逐字节 + 345 诊断逐字 + `--types` 用例」；③ churn 275 的 `Expr` 需单写者窗口；④ seed 只在发版重钉，中途 gate 13 会红（预期）。

**非目标**：不做大爆炸重写；不按 1000 行切文件；不给宿主再加 trait；不加 supertrait；不引入 Visitor；不把 IR 行类型化；不以「一个类型一个模块」（G3）为目标。

## 8 未覆盖声明

1. 未跑 `check-all`/`check-ast`/`check-seed`/goldens；本报告不主张「门禁全绿」，也不主张任何提议已可编译。
2. 类型/字段/直读为文本扫描（含少量注释/字符串误计，量级可信）；复杂度是关键词计数，非严格圈复杂度。
3. churn 窗口 2026-09-01..HEAD（861 次提交），未用 `--follow`，拆分子单元历史偏低。
4. 未做 `/tmp` 等价原型；P1–P4 的「消失多少代码」是估算，不是实测。
5. 未评估 `lib/std`、`test/`、`examples/`；未做运行期/性能测量（vptr 与不透明化的调用开销未测）。
6. 只改本报告与两份附件；`selfhost/**`、`bootstrap/**` 一字未改。工作树中的 `2026-12-04-selfhost-structure-review.md` 是他人并行产物，未读取、未修改。
