# selfhost/ct-ast 模块切分：细胞式分解（2026-12-04）

> 中文 · 性质：**设计分析，不实施**；基线 `HEAD = e6b634a3`（v1.3.0 + 立项文档提交）。
> 口径：模块 = **一个设计决定 + 它的数据 + 它的类型**；判据见 §1。行数=现有单元 `wc -l`，依赖=单元 `import` 行数（§8 声明局限）。

## 0 结论

1. **目标 14 个一级模块、14 个主类型、约 108 个类型节点（含子类型）**：约 89 个今天已存在，约 19 个需新建/改名，其中 10 个需换模块。今天真正满足四条判据的只有 **5 个**：`lex`、`ast`、`diag`、`pkg`、`cache`；`symbols`、`tir` 接近；`grammar`、`emit`、`build`、`cli` 是「功能整体」，不是模块。
2. **现状的 18 个目录不是 18 个模块。** `frontend/parse` 35,410 行 / 34 单元 / 依赖 9 个模块，是一个功能整体；`backend/emit` 17,920 行 / 15 单元 / 6 个依赖，同样。目录是按**阶段**切的，模块要按**设计决定**切。
3. **四处「功能仍是一体」的融合**（这是「切了也没意义」的根源）：① 文法 + 语义检查 + 所有权记账（`parse → type` 18 处调用、`parse → Memory` 68 处）；② 降级 + 打印（`Lower.h.ct` 里 `g_lir_out` 388 处，LIR→C 打印是发射，不是降级）；③ 构建编排 + 程序模型（`Unit`/`MapTable` 在 build 里，竟被 emit/parse 反向依赖）；④ 发射 + 所有权决策（`OwnershipPlanner` 在 emit，LIR 又有 `lw_sb_*` 一份）。
4. **切分顺序**：先拆两个无争议细胞（`program` 程序模型、`source/span`），再拆被文法吃掉的 `semantics`，然后才是文法/发射内部。先搬文件只会把融合关系藏进更小的文件里。

## 1 什么算一个模块（判据）

| # | 判据 | 反例（本仓） |
| --- | --- | --- |
| M1 | **一个设计决定**：模块内部怎么改，不会波及别的模块 | `frontend/parse` 同时决定文法、实参类型检查、AutoDrop 记账、调用解析 |
| M2 | **拥有数据**：只有它写自己的状态 | `Module` 56 字段，`Unit`/`MapTable` 却被 emit/parse 读 |
| M3 | **单向依赖**：不反向 import 消费者 | `backend/emit → frontend/module` 19 行 + `MapTable`/`Unit` 37 个 import，读的全是数据，不是编排 |
| M4 | **可独测**：不经 CLI、不依赖单例就能构造两个实例 | `g_symbols`/`g_expr`/`g_emit`/`g_lir_*` 一批文件级单例 |

**15 个角色 trait 切片不是模块**：`ExprTypes`/`ExprSubscript`/… 共享一个 70 字段的 `Expr` 和同一个生命周期，改一个字段仍要动所有切片——它们是「同一台机器的零件清单」，不是「细胞」。

## 2 现状：目录 ≠ 模块

| 目录 | 单元 | 行 | 出边模块数 | 性质 |
| --- | ---: | ---: | ---: | --- |
| `frontend/parse` | 34 | 35,410 | 9 | 一个功能整体（文法+检查+所有权+调用解析） |
| `backend/emit` | 15 | 17,920 | 6 | 一个功能整体（C 文本 + 所有权决策 + 初始化器） |
| `backend/lir` | 8 | 9,844 | 4 | 降级 + 打印混在一起 |
| `frontend/module` | 8 | 9,856 | 5 | 编排（`Module`）与模型（`Unit`/`MapTable`）混住 |
| `tool/pkg` | 8 | 5,875 | 2 | **模块**（独立） |
| `frontend/sym` | 3 | 5,733 | 3 | 近似模块（一个状态对象 + 87 入口） |
| `backend/tir` | 4 | 4,794 | 4 | 近似模块（影子读取） |
| `frontend/type` | 3 | 1,813 | 4 | 语义，但被 parser 当子程序调 |
| `tool/driver` | 2 | 1,731 | 3 | 命令，但没有 Options/Command 类型 |
| `tool/diag` | 2 | 1,399 | 2 | **模块** |
| 其余 8 个 | 各 1 | 3,500 | ≤2 | `lex`/`ast`/`cache` 是**模块**；`mem`/`verify` 应并入别的细胞 |

模块级 import 的头部（行数）：`parse→sym 54`、`parse→lex 31`、`parse→arena 30`、`parse→diag 28`、`parse→type 27`、`parse→mem 26`、`parse→module 17`、`emit→sym 22`、`emit→module 19`、`emit→parse 12`。**`parse` 是引力中心，`emit` 是第二中心**——两个中心都不是模块，是阶段。

## 3 目标模块图（14 个一级模块）

| # | 模块 | 设计决定（它独占的知识） | 主类型 | 允许依赖 | 现状 |
| --- | --- | --- | --- | --- | --- |
| 1 | `source` | 位置与文本怎么表示（行/列/offset/切片） | `SourceFile` | — | **缺**：位置是 `(int line,int col)` 198 处 |
| 2 | `lex` | 源文本怎么切成 token | `Lexer` | source | 有（483 行，0 import） |
| 3 | `ast` | 树怎么存（一节点一记录、kind 视图） | `Arena` | source（位置）、text（字符串） | 有（360 行，现仅依赖 `Intern`） |
| 4 | `grammar` | token 怎么变成 AST（含调用形/类型拼写的**识别**） | `Parser` | source/lex/ast/sym/diag/program | 有但融合语义（35,410 行） |
| 5 | `symbols` | 名字、作用域、类型/结构/trait 表的事实 | `Symbols` | source | 近似（5,733 行） |
| 6 | `semantics` | 什么样的程序合法：类型、转换、装箱、所有权 | `TypeChecker` | ast/sym/grammar（只读 AST） | **寄生**：`type` 1,816 行 + `Memory` 551 + parse 内 `chk_*` |
| 7 | `tir` | 带类型的影子 IR 怎么建 | `TModule` | ast/sym/semantics | 近似（4,794 行） |
| 8 | `lir` | C 形状的 IR 怎么降级 | `LModule` | tir/semantics | 有但混打印（9,844 行） |
| 9 | `emit` | C 文本长什么样 | `Emitter` | lir/ast/sym/program | 有但吃所有权（17,920 行） |
| 10 | `program` | 单元、import、map 绑定、调用图 | `Program`/`Unit` | source | **寄生在 build**：`Unit`30/`MapTable`20 字段 |
| 11 | `build` | 一次构建怎么编排（缓存、cc、内置层） | `Module`/`BuildRun` | program/semantics/emit/lir | 有（9,596 行） |
| 12 | `diag` | 诊断码、消息、格式、计数 | `Diag` | source | 有（1,399 行） |
| 13 | `pkg` | 包索引/锁/安装的规则 | `Pkg` | diag/sh | 有（5,875 行） |
| 14 | `cli` | 命令与选项 | `Driver` | build/pkg/diag | 有，但 `run` 837 行 |

## 4 类型树（模块 → 主类型 → 附属类型）

> `[有]` = 今天已存在；`[新]` = 要新建/改名；`[错位]` = 今天在别的模块里。

**1 source**：`SourceFile`[新] → `Span`[新]（line/col/offset）、`Pos`[新]、`LineIndex`[新]（offset↔行列）。只有值、没有可变状态。

**2 lex**：`Lexer`[有,17 字段] → `Token`[新]（kind+span+文本切片）、`TokenKind`[新,现为 `T_*` 宏]、`TokenStream`[新]（peek/next/expect/mark/reset）、`TokView`[有,2]。

**3 ast**：`Arena`[有,9] → `Node`[有,16]（kind+a/b/c/d/aux/text…）、`NodeKind`[有,84 变体]、`NodeRef`[新]（索引+kind 视图）、`NodeText`[有=Intern]。`OutConv`[有,7]/`ArgTemp`[有,5] **[错位]**，是 parser 的改写概念，应去 grammar。

**4 grammar**：`Parser`[有,43] 为主，下分四个子角色：
- `ExprParser`[有=Expr,70 字段] → `PrecedenceChain`[新]（表+循环）、`PrefixForms`[有=pp_*]、`PostfixForms`[有=pf_*]、`CallSite`[新]、`TypeSpelling`[新]、`Conversion`[有=bind_conv/strview]；
- `StmtParser`[有=Stmt,53] → `StmtForms`[有]、`PatternTable`[有=PatCtx/PatGroup/PatBind]、`DeferStack`[有=StmtDeferOps]；
- `DeclParser`[有=ParseOps/ParseDeclOps] → `TraitGrammar`[有]、`ImplGrammar`[有]、`EnumGrammar`[有]；
- `MapBuild`[有,8] → `MapTable` 的写入口（读侧属 program）。

**5 symbols**：`Symbols`[有,60] → `Scope`[新]（push/pop/遮蔽）、`VarTable`[有=Var,31]、`FnTable`[有=Fn,16]、`TypeTable`[有]、`StructTable`[有=StructDef21/Tmpl21/Inst14/Impl12]、`TraitTable`[有=Trait19/MethodSig10]、`AdtTable`[有=Adt15]、`ClosureTable`[有=Closure12]、`AliasTable`[有=TypeAlias8]。

**6 semantics**：`TypeChecker`[有=TypeCheck,6] → `TypeInfer`[有,1]、`InitRewrite`[有,1]、`CoercionRules`[新]（表）、`BoxingRules`[有=maybe_box]、`OwnershipAnalyzer`[有=Memory,15] **[错位]**（`backend/mem`）、`OwnDecision`[有=emit 的 OwnershipPlanner,4] **[错位]**。

**7 tir**：`TModule`[有,53] → `TBuilder`[有,14]、`TExpr`[有=ct_texpr,18]、`TStmt`[有=ct_tstmt,15]、`TType`[有=ct_ttype,10]、`TVar`[有,16]、`TStruct`[有,13]、`TScope`[有,9]、`TUnit`[有,11]、`TVerifier`[有=Verifier]。

**8 lir**：`LModule`[有,48] → `LowerSession`[有,36]、`LExpr`[有,12]、`LStmt`[有,42]、`LBlock`[有,23]、`LFunc`[有,18]、`LTemp`[有,7]、`CleanupPlanner`[有]、`LirPrinter`[有=`lw_pw_*`] **[错位]**（打印属 emit）。

**9 emit**：`Emitter`[有,73] → `HeaderWriter`[新]、`BodyWriter`[新]、`ShellWriter`[有=EmitShell]、`EmitBuf`[有,3]、`MatchWriter`[有=EmitExpr match 段]、`StrRetain`[有,11]、`InitWriter`[有=Init]。

**10 program**：`Program`[新]/`Unit`[有,30] → `UnitTable`[新]、`ImportTable`[新=Module 的 rels]、`MapTable`[有,20]、`MapBind`[有,15]、`CallGraph`[有=Call,3]。`Boundary`[有=ModuleBoundary] **留 `build/`**（[D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)：它 import emit/grammar/semantics/build，不是程序模型；`program/` 不含 Boundary）。

**11 build**：`Module`[有,56]/`BuildRun`[有,19] → `Stage`[有=br_*]、`UnitGraph`[有,2]、`BuiltinLayer`[有,3]、`CcCommand`[有=CcOptions,12]、`Cache`[有,1]、`AmalgamWriter`[有=RuntimeAmalgam]。

**12 diag**：`Diag`[有,11] → `Diagnostic`[新=`Warn` 改名,9]、`CodeRegistry`[有=DiagRegistry,1]、`JsonWriter`[新]、`ErrorState`[有=errmsg/errfile/errline]。

**13 pkg**：`Pkg`[有,20] → `PkgIndex`[有]、`PkgLock`[有]、`PkgStore`[有]、`PkgInstall`[有]、`PkgMeta`[有]、`PkgGit`[有]、`Sha256`[有,4]。

**14 cli**：`Driver`[有,8] → `Options`[新]、`CompileCmd`[新]、`BuildCmd`[新]、`CheckCmd`[新]、`GetCmd`[新]、`SourceScan`[有,1]。

**计数**：14 个主类型 + 约 94 个附属类型 = **约 108 个类型节点**；今天已存在约 89 个，需新建/改名约 19 个，其中需换模块（错位）约 10 个。

## 5 独立性评分（M2/M3/M4；M1 见 §3）

| 模块 | A 拥有数据 | B 单向 | C 可独测 | 结论 |
| --- | --- | --- | --- | --- |
| `lex` | ✓ | ✓（0 import） | △（`g_lexer` 单例） | **真模块**（去掉单例即满分） |
| `ast` | ✓ | ✓（仅 `Intern`） | △（`g_arena`） | **真模块** |
| `cache` | ✓ | ✓ | ✓ | **真模块** |
| `pkg` | ✓ | ✓ | △（argv 驱动） | **真模块** |
| `diag` | ✓ | ✓ | ✗（全局计数/错误态） | **模块**，需会话化 |
| `symbols` | ✓ | ✓ | ✗（`g_symbols` + 87 入口） | 近似模块 |
| `tir` | ✓ | ✓ | ✗（`g_tmodule`） | 近似模块 |
| `lir` | △（打印器读写全局流） | ✓ | ✗（`g_lir_out`/`g_lir_config`） | 一半 |
| `emit` | △（73 字段 + 所有权） | ✓ | ✗ | 一半 |
| `program` | ✗（`Unit`/`MapTable` 在 build） | ✗（emit→build） | ✗ | **未成立** |
| `grammar` | ✗（写 sym/mem 状态） | ✗（9 个依赖含语义） | ✗ | **未成立** |
| `semantics` | — | — | — | **不存在**（寄生） |
| `build` | ✗（56 字段管全部） | ✗（被 emit 依赖） | ✗ | 编排正确、模型错误 |
| `cli` | ✗（选项在 `run` 里） | ✓（顶层） | ✗ | 未成立 |

## 6 错位类型（换模块比新建更省）

| 类型 | 今天在 | 应该去 | 理由 |
| --- | --- | --- | --- |
| `Unit`(30)/`MapTable`(20)/`MapBind`(15)/`Call`(3) | `frontend/module` | `program` | emit/parse 只读它们；放 build 造成 `emit→build` 反边 |
| `Memory`(15) | `backend/mem` | `semantics` | 它是所有权分析，不是「内存胶水」；parse 68 处直接调它 |
| `OwnershipPlanner`(4) | `backend/emit` | `semantics` | 同一决定在 LIR 又有 `lw_sb_*`；应由两个消费者共用 |
| `OutConv`(7)/`ArgTemp`(5) | `runtime/arena` | `grammar` | 转换/临时量是 parser 的改写概念，不是节点存储 |
| `lw_pw_*` 打印器 | `backend/lir` | `emit` | LIR→C 是发射；留下 `g_lir_out` 会把 lir 和 emit 焊死 |
| `PatCtx`/`PatGroup`/`PatBind` | `frontend/parse` | `grammar` 子角色 | 位置对，但应归 `PatternTable`，不是 `Stmt` 的字段 |

## 7 切分顺序（每步一个细胞）

| 步 | 动作 | 阻断/风险 | 验收 |
| --- | --- | --- | --- |
| P0 | 抽 `program`（Unit/MapTable/Call 移出 build；Boundary 留 build，见 D-041） | 低；纯搬 + emit 改 import | `layering` 与 import 环；emit 不再 import build |
| P1 | 建 `source`（Span/Pos）+ `TokenStream` + `NodeRef` | 中；198 处位置参数、2,754 处 `lex->` | 新类型单测；表示边界棘轮下调 |
| P2 | 抽 `semantics`：`chk_*` 与 `Memory` 从 parse 拔成一遍检查 | 高；行为等价需 345 诊断逐字 + `--types` 用例 | 生成 C 逐字节；`parse→type/mem` 计数归零 |
| P3 | 给 grammar 补 `CallSite`/`TypeSpelling`/`PrecedenceChain` | 高；`aux` 协议退场 | 5 组调用形用例 + `match` 穷尽 |
| P4 | emit 分 writer、LIR 打印器归位、`OwnershipAnalyzer` 双消费 | 中；`g_lir_out` 388 处 | 输出逐字节；`--ir` 对拍 |
| P5 | `cli` 的 Options/Command | 低；`run` 837 行 | 子命令用例 |

## 8 未覆盖声明

1. 未做 `/tmp` 原型；§4 的「新/错位」是设计判断，不是编译验证。
2. 行数与类型数按现有单元归属统计；`main.ct`(179) 未单列。
3. 依赖计数是 `import` 行数，不区分「类型」与「函数」依赖；字段直读用单独口径（§5.2 表）。
4. 「可独测」按能否在没有 CLI/单例时构造两个实例判断，未实际写测试。
5. 未评估 `lib/std`、`test/`、`examples/` 的模块化。

## 9 三个决策问题

### 9.1 主类型做 facade：可行，但要限定「只做接线」

**可行。** Ct 里已有胚胎：`Parser.h.ct:6062 ct_parse_bind` 就是接线函数；`Pkg.h.ct` 自述为 composition root；`Module` 是 build 的 facade + 编排。facade 类型持有子角色的指针，方法体只做「转给谁 + 顺序 + 错误翻译」。

四条限制（否则 facade 又会变成上帝）：

1. **不拥有领域状态**：状态放进 Session/Context 值对象（`ParseSession`、`LowerSession`、`BuildRun`），facade 只持指针；一旦 facade 开始攒字段，它就是了下一个 `Expr`（70 字段）。
2. **方法数 = 用例数（≤10）**，不是子类型方法的并集。子类型的方法由调用方直接依赖窄接口，不经 facade 转发；否则重演 `SymbolOps` 87 方法。
3. **每个子角色可独立构造**，facade 只是装配；否则只是给上帝对象换名字。
4. **facade 是唯一 import 子模块的单元**（组合根）；子模块不得反向 import facade。

Ct 代价：方法必须挂 trait（+8 字节 vptr、一次 vtable init）；一次 facade 调用 = 1 次间接 + 子角色 1 次间接（子角色若用 `pub` 自由函数则是一次直接调用）。只对四个顶层用例做 facade：`Parser`、`Module`、`Emitter`、`Driver`；**不要**给每个子类型再造 facade。

### 9.2 目录 = 模块：可行，成本在 import/namespace 与工具路径表

目标树（与 §3 的 14 个模块一一对应）：

```
selfhost/ct-ast/
  source/ lex/ ast/ grammar/ symbols/ semantics/
  tir/ lir/ emit/ program/ build/ diag/ pkg/ cli/
  main.ct
```

规则：目录名 = 模块名；每个类型一个单元 `Type.h.ct`；根只留 `main.ct`（程序入口）。单元命名从「单元 = 主类型」升级为「单元 = 类型，目录 = 模块」。

成本（实测）：

- **1,243 条 `import` 行、94 条 `namespace`** 要重写（机械，但一次动全树）；`check_ns_dir` 校验目录与 namespace 一致（`Module.h.ct:3927`）；
- **16 个工具/基线/用例硬编码了模块路径**（`fn_size.py`、`unit_layout_check.py`、`lower_layout_check.py`、`layering_check.py`、`limits_sync.py`、`sh94_slice_audit.py`、`check-ast.sh`、`p88_*.sh`、`dogfood_baseline.json` 等），必须同步改路径表；
- 生成的 C 单元名与 `#include` 变（D-017 第 2 层允许；第 1 层测试语料不受影响），seed 在发版时重钉。

迁移方式：**一个模块一个提交**（移动目录 + 改 import/namespace + 改工具路径表），不要一次性全搬；顺序建议 `program`（P0）→ `source/lex/ast` → `grammar`（改动面最大，1,243 条 import 的多数指向它）→ 其余。判据：`check-ast` import 环 0、`layering` 不变、goldens 25/25、seed 两轮逐字节。

### 9.3 supertrait：不必要，先不加

事实：Ct 明确不做 supertrait（`docs/language-spec.md:1890`、`:2933`；`modern-oo-gap.md` T2 报 `unexpected token`，估算 M / 300–700 行）。它解决的是三件事：多实现者间的 `B → A` 上转、泛型约束 `T: A + B` 的组合、默认方法调用 super 默认体。

本仓三个前提都不成立：45 个 trait 全是单实现者，没有多态消费者（无上转需求）；没有针对编译器类型的泛型约束代码（无组合需求）；trait 没有默认方法体（无 super 调用需求）。而且 `trait Grammar: Symbols, Types, Diag` 会把三个角色重新焊成一个实现者，vtable 继承/布局、`impl` 唯一性与错误面都变复杂——与本轮「细胞独立、窄接口、组合优先」相反：持有三个窄入口指针的组合已经能表达同样的能力，且零 ABI 成本。

**触发条件**（满足其一才另立卡，按 M 估算，不在本轮做）：① 出现 ≥2 个实现者且需要把 `B` 当 `A` 用；② 泛型代码需要对多能力做约束且组合数 ≥3 导致签名爆炸；③ 引入默认方法体并需要 super 调用。

supertrait 也解决不了本轮的核心问题——宿主的 70 字段与共享生命周期；那要靠 Session/角色对象 + 不透明类型（评审 §5.4）。

> 颗粒度（G1/G2/G3）、切分顺序与子目录形态见 [模块颗粒度与上限](2026-12-04-selfhost-module-granularity.md)。
