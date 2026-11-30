# selfhost 大单元重构的设计分析（OO / 设计模式视角）

| 项 | 值 |
| --- | --- |
| 委托 | 所有者 2026-11-30：“拆分大的文件，首先必须要遵循 OO 的原则，都站在设计模式的角度考虑问题……要出一个分析报告” |
| 对象 | `selfhost/ct-ast` 的 22 个 >1000 行单元；原梳理见 [大文件评审](../reviews/2026-11-30-selfhost-large-files-review.md)、[评估](../reviews/2026-11-30-selfhost-large-files-review-eval.md) |
| 基线 | `5076e823`（v1.2.0，C20/LANG-36 收口中） |
| 性质 | **设计分析，不是施工单**；结论供 ARCH 裁定、DEV 分批实施 |
| 分工 | 后续执行卡：[SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) |
| 方法 | 读单元结构（trait/impl/状态字段/分派点/全局单例），按 SRP/ISP/DIP/依赖方向评价，给出模式选型与目标结构；不做代码改动 |

## 0 结论先行

1. **“大”不是根因，三个设计味道才是**：① **上帝状态对象**（`struct Lower` 约 40 个字段 + `static g_lower`）；
   ② **上帝接口**（`SymbolOps` 54 方法、`SupportOps` 55、`ModuleOps` 39、`PkgOps` 36）；
   ③ **全局单例 + 隐式依赖**（`g_symbols` / `g_module` / `g_expr` / `g_stmt` / `g_lower` / `g_lexer` /
   `g_support` / `g_mapbuild` 等，跨单元 `g_*` 使用约 130 处）。
2. **已完成的第一轮拆分（SH-94 的 A/B/C/D 片）证明了正确做法**：`ExprCore` 15 个角色 trait、
   `StmtCore` 7 个、`EmitterCore` 9 个——按**调用方角色**切接口，而不是按行数切文件。
   后续必须沿用这个范式，不要再造“按 2000 行一段”的新 trait。
3. **剩余单元要用不同的模式**：`Lower` 先做 **Context Object + 并行数组对象化**；`Pkg` 先解决
   **“trait 被当作命名空间”**（有 vtable 约束，见 §2.4），再按 **Repository / Strategy / Command**
   组合；`Module` / `Symbols` 先定义**窄接口（ISP）+ Facade**；`Driver` 成为**组合根**；
   `TBuilder` / `EmitExpr` 的 kind 分派用**表驱动/访问者**收口，但不引入堆分配的节点对象。
4. **判据**：任何拆分必须先写“变化原因”一句话（SRP），再证明接口有真实调用方边界（ISP），
   最后用“函数体多重集不变 + `--emit-c` 只含搬移”证明行为保持（§6）。

## 1 什么算“设计上更好的拆分”

| # | 判据 | 反例（本仓现状） |
| --- | --- | --- |
| D1 | **单一变化原因**：一个单元只为一种“谁会改它”而改（语法、发射、包管理…） | `Module` 同时管 import 解析、unit 依赖、builtin 槽、cc 命令行、包元数据 |
| D2 | **接口按调用方角色切**（ISP）：每个 trait 对应一类客户（parse-time / emit-time / check-time） | `SymbolOps` 54 方法，所有客户都依赖整张表 |
| D3 | **依赖倒置**：高层（Driver/pipeline）依赖窄接口，不依赖具体全局表 | `ct_parse_report()` / `ct_diag_nsem()` 等全局计数器被多单元直接读写 |
| D4 | **依赖单向**：`frontend` 不被 `backend` 反向依赖；同层按角色分层 | `TypeCheck` 同时持有 `maps` 槽位指针并在解析期被增长（跨阶段共享可变槽） |
| D5 | **可测性**：不做 CLI 也能构造上下文 | 单例 `g_*` 无法并行构造两个编译会话 |
| D6 | **可验证的搬移**：拆分提交能用函数体多重集 + `emit-c` diff 证明“只搬不改” | 多数方案只写“编译通过” |
| D7 | **不为单实现造抽象**（YAGNI） | `PkgOps` 36 方法只有一个实现，且只在本单元使用 |

> **核心区分**：Ct 的 `trait` 有两种用法——**多态接口**（有 vtable、可能多实现）与
> **方法命名空间**（单实现、只为写 `self->method()`）。后者会把 impl 钉死在一个 unit，
> 还让拆分必须先拆接口。判断标准只有一个：**是否存在第二实现或接口值调用**。

## 2 现状诊断（带证据）

### 2.1 总表

| 单元 | 行数 | 接口规模 | kind 分派 | 全局访问 | 设计诊断 |
| --- | ---: | --- | ---: | ---: | --- |
| `backend/lir/Lower.h.ct` | 6,666 | 无 trait，135 个 `static` 自由函数 | switch 9 / case 172 | 5 | **上帝状态 + 全局单例 + 并行数组** |
| `backend/tir/TBuilder.h.ct` | 2,827 | 无 trait | switch 8 / case 180 | 2 | **类型分派集中 + 隐式共享状态** |
| `backend/emit/EmitExpr.h.ct` | 6,303 | `EmitExpr` 11 方法、1 impl | if-kind 37 / strcmp 64 | 0 | **发射与所有权记账混在一个 impl** |
| `backend/emit/Emitter.h.ct` | 1,610 | `EmitOps` 5 方法 | 0 | 1 | 已拆出 9 个角色 trait（好）；本体是**共享状态 + 工具** |
| `frontend/parse/Expr.h.ct` | 6,425 | 15 个角色 trait（SH-94 已拆） | if-kind 54 | 3 | 剩 17 个文法方法承担 6k 行 → **大函数**，非“方法多” |
| `frontend/parse/Parser.h.ct` | 6,166 | `ParseOps` 26 + `ParseDeclOps` 8 | if-kind 8 | 11 | 已有两角色；**token 游标/错误恢复混在 Parser** |
| `frontend/sym/Symbols.h.ct` | 3,954 | `SymbolOps` 54 + `TypeAliasOps` 9 | 0 | 0（但 `g_symbols`） | **上帝接口 + 注册表上帝对象** |
| `frontend/module/Module.h.ct` | 5,139 | `ModuleOps` 39 | if-kind 8 | **58** | **上帝对象 + 隐式依赖** |
| `tool/pkg/Pkg.h.ct` | 5,673 | `PkgOps` 36、1 impl | 0 | 1 | **命名空间式 trait + 过程式大块**（自述不能跨 unit 拆） |
| `frontend/type/TypeCheck.h.ct` | 1,729 | `TypeOps` 17 | if-kind 3 | 0 | **推断与初始化重写两个变化原因** |
| `tool/driver/Driver.h.ct` | 1,585 | `DriverOps` 4（好） | 0 | **29** | **缺组合根**，靠全局访问器接线 |
| `tool/diag/Diag.h.ct` | 1,182 | `DiagStore` 19 | 0 | 0 | 码表（不变）与收集器（可变）混在一起 |
| `frontend/parse/ParseSupport.h.ct` | 1,223 | `SupportOps` 55 | 0 | 0 | **数据以代码形式存在**（std 名/头表） |

> 数值口径：行数用 `wc -l`；kind 分派点用 `grep -cE 'switch[[:space:]]*\(|case N_|k[[:space:]]*==[[:space:]]*N_'`；
> 全局访问用 `grep -cE 'ct_[a-z_]+\(\)'`（不含 `g_*` 直接使用）。

### 2.2 `Lower`：上帝状态 + 并行数组

- `struct Lower`（`backend/lir/Lower.h.ct:293`）约 40 个字段：`m` / `l` / `unit` / `func` / `root` /
  `aborted` / `hard` / `drop_seen` / `stmt_is_last` / `hoist_temps` / `bypass_te` / `expr_depth` …
  再加 **八组固定长度并行数组**：`h_map_te[256]`/`h_map_tmp[256]`、`h_into_ast[64]`/`h_into_tmp[64]`/
  `h_into_cat[64]`、`h_temp[64]`/`h_init[64]`/`h_kind[64]`/`h_type[64]`/`h_cat[64]`/`h_blk[64]`、
  `sb_name[64]`/`sb_block[64]`/`sb_kind[64]`/`sb_prefix[64]`/`sb_own[64]`/`sb_notail[64]`、
  `p_name[64]`/`p_prefix[64]`/`p_kind[64]`、`cv_ci[64]`/`cv_name[64]`。
- `static struct Lower g_lower;`（`:359`）——**单例**，一次进程只能有一个 lowering 会话。
- 结果：`Lower` 同时是“走查器 + 临时量分配器 + 所有权登记表 + 循环/break 栈 + 错误状态机”，
  任何一处新增 lowering 规则都要在 6 个并行数组里同步加字段。

### 2.3 `Symbols` / `Module`：上帝接口与隐式依赖

- `SymbolOps`（`frontend/sym/Symbols.h.ct:524`）**54 个方法**，`TypeAliasOps` 另 9 个；
  `static struct Symbols g_symbols;`（`:3037`），函数/变量/结构/作用域/ADT/闭包六类表放在同一对象里。
  调用方无法只依赖“我要查函数”这一窄能力。
- `ModuleOps`（`frontend/module/Module.h.ct:153`）**39 个方法**；一个单元内混了 import 解析、
  unit 依赖图、builtin 槽位、cc 命令行拼装、包元数据 key、缓存 key。对外通过
  `module_get()`（`:5079`）暴露 `g_module`（`:5071`）。单元内 `ct_*()` 全局访问 **58 次**。

### 2.4 `Pkg`：trait 被当命名空间，反而锁死拆分

`tool/pkg/Pkg.h.ct` 自己的头注释（`:1-12`）说明：

> “The whole trait stays in this unit on purpose -- the emitter makes each impl's vtable `static`,
> and an instance's vptr initialisers can only name vtables its own unit can see, so one struct's
> impls cannot be spread across units.”

即：`struct Pkg { … } use PkgOps;`（`:276`）是**单实现、无多态调用**的“方法命名空间”，
但它带来的 vtable/单 unit 约束使 5,673 行**按设计就不能拆**。这是“用了 trait 却用错语义”的典型：
接口只为组织代码，不为多态。

### 2.5 已经做对的地方（不要回退）

- `ExprCore` 的 15 个角色 trait（`ExprStaticType` / `ExprTypeParse` / `ExprInstantiate` / `ExprClosure` /
  `ExprCallCheck` / …）；`StmtCore` 7 个；`EmitterCore` 9 个（`EmitShell` / `EmitHeader` / `EmitDecl` /
  `EmitExpr` / `EmitInit` / `EmitHoist` / `EmitInvariant` / `EmitterTryOps`）。
  这是 SH-94 按“职责角色”拆分的正确样本：**接口小、角色清晰、调用方按需 import**。
- `Driver` 的 `DriverOps` 只有 4 个方法（`tool/driver/Driver.h.ct:47`），并把“输出 sink 与协作者”
  作为对象状态而不是全局变量——说明“组合根”思路可行，只是还没贯彻。

## 3 模式选型（用哪个、不用哪个）

| 模式 | 解决的设计问题 | 本仓落点 | 不要用在哪 |
| --- | --- | --- | --- |
| **Role Interface（ISP）** | 54/55/39/36 方法的上帝接口 | `Symbols` 按 parse/emit/check 三类客户拆；`Module` 按 import/unit/builtin/cc 拆；`ParseSupport` 拆“表查询”与“支持逻辑” | 不要按行数拆成 5 个“XxxPart1/2/3” |
| **Context Object / Parameter Object** | `Lower` 40 字段、`Emitter` 一串 `*int` 标志指针 | `struct LowerSession { TModule*, LModule*, ErrorSink* }`、`struct EmitConfig { build_mode, line_mode, freestanding, … }` | 不要把 Context 又做成新上帝对象（只放**稳定的共享依赖**） |
| **Replace Parallel Arrays with Object** | `h_*` / `sb_*` / `cv_*` 八组并行数组 | `struct HoistSlot` / `struct OwnLocal` / `struct ClosureBinding` + 一个 `Vec<…>` | 不要用 8 个新数组替换旧数组 |
| **Facade + Composition** | `Pkg` 5,673 行过程式大块；`Module` 5,139 行 | `Pkg` = facade（`get`/`install`/`update`/`verify`）；内部 `PkgGit` / `PkgLock` / `PkgStore` / `PkgInstall` / `PkgMeta` 普通 struct + 窄 trait | 不要把 facade 做成“转发所有方法”的第二上帝对象 |
| **Strategy / Table-Driven** | 类型分派散落、std 表写在代码里、Windows 路径/VCS 差异 | `ParseSupport` 的 std 名/头表；`Diag` 码表；`Pkg` 的 VCS/路径策略（Windows 适配点）；`TypeCheck` 的转换规则表 | 不要为 2 个分支造策略类；表驱动只在“同类条目 >10”时用 |
| **Template Method（C 形态）** | `Pkg install`、`Lower` 的固定阶段序列 | 显式 step 函数数组 + 回调（不靠继承）：`resolve → fetch → verify → place` | 不要把本可直写的 3 步流程抽象成钩子 |
| **Command** | `Driver` 子命令 + 参数 | `CompileCmd` / `BuildCmd` / `CheckCmd` / `ShowCmd` + `Options` 值对象；`main` 只做分派 | 不要为每个 flag 造一个类 |
| **Builder** | `TBuilder` 180 个 case 共享隐式状态 | `BuildContext`（arena/symbols/pools）+ 按 AST 类别的构建器方法；`TBuilder` 只做门面 | 不要把“建造者”理解成链式 API（Ct 无重载） |
| **Visitor（表驱动双分派）** | `TBuilder` / `EmitExpr` 的 kind 分派 | 保留 `switch` 作为**唯一分派点**并集中到 `dispatch` 函数；节点种类增长到需要频繁加 case 时，改“kind → 函数指针表”（无分配、无继承） | 不要为访问者给每个 AST 节点分配对象/造 vtable；编译器的性能与内存布局优先 |
| **Repository / Unit of Work** | `Pkg` 的 store/index/lock | `PkgStore`（包目录）、`PkgIndex`（已有）、`PkgLock`（lock 文本）；各自只管一种持久化 | 不要做通用 ORM 式抽象 |
| **Null Object** | `Diag` 的 quiet/json 模式散布 `if (quiet)` | `DiagStore` 的 no-op 实现或 `quiet` 值对象 | 不要用空对象掩盖错误 |
| **Command + Composite** | `ct build` 的多 unit 编译顺序 | 仅当需要“可重放/可缓存”的命令序列时引入；当前用显式循环即可 | — |

**明确不用**：继承/抽象类（语言没有）、单实现抽象层、为拆文件而造 trait、为“模式齐全”而引入回调。

## 4 按单元的目标设计

### 4.1 `Lower`（最高收益，先做设计评审）

**问题**：God State + Singleton + 并行数组（§2.2）。

**目标结构**（2 个共享 struct + 5 个职责单元）：

| 新单元 | 职责 | 持有状态 |
| --- | --- | --- |
| `LowerSession.h.ct` | 一次 lowering 的上下文：`TModule*` / `LModule*` / 错误与回退标志 / 模式 | 只放稳定依赖与 run 级状态 |
| `LowerTypes.h.ct` | TType→LType 映射 | 类型缓存（如需要） |
| `LowerExpr.h.ct` | 表达式 lowering | 临时量分配器、hoist 表 |
| `LowerStmt.h.ct` | 语句 lowering | break/loop 栈、当前 block |
| `CleanupPlanner.h.ct` | 退出清理集（`exit(scope)` 规则） | 作用域栈 |
| `OwnershipTracker.h.ct` | `sb_*` owning 局部登记（retain/release 决策） | `Vec<OwnLocal>` |

`HoistSlot` / `OwnLocal` / `ClosureBinding` 各自成 struct；`Lower` 只做 facade，持有 session + 上述组件。
`g_lower` 删除，由 `Driver` 构造 session 注入。

**迁移步骤**：① 并行数组对象化（不拆文件，先消除 Data Clumps）→ ② 抽 `LowerSession` 并把 `g_lower`
换成参数 → ③ 按上述 5 个职责搬函数（每次只搬一类）→ ④ 最后按需拆 unit。
**为什么这个顺序**：先做 ① ② 会让后续每次搬移的 diff 变小；反过来先拆文件会把 40 字段的状态对象
复制成 5 份互相引用的“半上帝对象”。

### 4.2 `Symbols` 与 `Module`

**`Symbols`**：保留一个 `Symbols` 状态对象（表太大，拆对象会改所有调用方），但把它**按客户拆成窄接口**：
`TypeLookup`（类型/别名/ADT）、`FnLookup`（函数/方法/签名）、`ScopeOps`（scope 栈）、`StructLookup`、
`TraitLookup`。`impl SymbolOps for Symbols` 的 54 方法按角色分到这些 trait；`Symbols` 只 `use` 它们。
这一步不改变状态布局、不改生成 C 的数据结构，只改接口面（`emit-c` 只可能出现方法符号变化）。

**`Module`**：先做 **Facade 收敛**——把“cc 命令行拼装”抽 `CcCommand`（纯函数，输入 Options、输出
argv），把“builtin 槽位”抽 `BuiltinLayer`（命名槽而非 `builtins[9]` 魔法下标），把“import 解析/unit 图”
抽 `UnitGraph`。`Module` 保留 run 级状态与对外 facade。**先抽纯函数/值对象，再拆 unit**：这三块
是“算法 + 数据”，不需要访问 39 个方法里的绝大多数。

### 4.3 `Pkg`（Windows 前置，先解决“命名空间 trait”）

- 先做一次成本评估：`Pkg` 是否被**接口值**调用？若没有（当前看起来没有），把 `use PkgOps` 降级为
  **普通 struct + 自由函数**，解除“单 unit + 静态 vtable”的锁；这一改动只影响编译器内部生成 C，
  需以 `p88` pin 与 `emit-c` diff 证明无语义变化。
- 然后按 **Repository + Strategy + Command** 组合：`PkgGit`（VCS 适配，Windows 用同一接口的另一种实现）、
  `PkgLock`、`PkgStore`、`PkgIndex`（已有）、`PkgInstall`（step 序列）；`Pkg` 只保留 facade 与 argv 解析。
- 这样 Windows 的路径/进程/编码差异落在 `PkgGit` / `PkgStore` 两个**策略实现**里，而不是继续在
  5,673 行里加 `#ifdef`。

### 4.4 `Emitter` / `EmitExpr`

- 现有 9 个角色 trait 保留；`Emitter` 收敛为“共享状态 + 查询/文本工具”，`EmitOps` 只留入口
  （`emit_program` / `emit_unit` / `fail*`）。
- `EmitExpr` 的两个变化原因要分开：**语法发射**（按 kind 生成 C）与**所有权记账**（retain/release/
  handback 决策）。把后者抽 `OwnershipPlanner`（输入一个表达式节点 + 上下文，输出“需要 retain /
  release / 临时量”决策），`EmitExpr` 只消费决策。这样 LANG-36 这类“守卫/移动”规则改动只碰
  planner，表达式发射不受影响。
- kind 分派保留 `switch`，但集中到 `emit_node` 一个分派点；禁止在新单元里再复制 kind 判断
  （当前 37 处 if-kind 是拆分后遗留的“分派散落”）。

### 4.5 `Parser` / `Expr`

- 抽 **`TokenStream` facade**：`peek` / `peek2` / `next` / `expect` / `mark` / `reset` / `error`，
  统一游标与错误恢复；`Parser` 与所有 `Expr*` 角色只依赖它，不再直接摸 `lex` 下标与
  `ct_parse_report()` 全局计数。这一步把 D3（隐式依赖）变成显式依赖。
- 二元运算符链 `parse_bitor…parse_primary` 改为**优先级表 + 循环**（Precedence Climbing），
  这是 Strategy/Table 的轻量形态；能直接缩短 `Expr.h.ct` 的大函数，而不新增 trait。
- `ExprOps` 剩余的 17 个文法方法按“产生式组”再切（call / closure / primary / statement-expr），
  沿用 SH-94 的角色接口范式；不要按行数切。

### 4.6 `TBuilder`

- 保留 `switch` 但只保留**一个** `tbuild_node` 分派；每个 case 调一个具名构建函数（现在 180 个 case
  与实现混在一起）。
- 抽 `BuildContext`（arena / symbols / 各 pool / 错误出口）；TBuilder 不再通过全局访问器取表
  （当前 2 处，虽少，但是同类隐患）。
- 节点种类继续增长时再改函数指针表；当前不改，避免为“模式”牺牲可读性。

### 4.7 `TypeCheck`

拆三个变化原因：**推断**（类型 → 类型）、**初始化重写**（容器/结构体字面量改写）、**规则表**
（可赋值/可转换/box 规则）。规则表用数据（`struct CoercionRule { from, to, kind }`），推断与重写
各成一个单元；`TypeOps` 只保留 3–5 个入口。`maps` 槽位指针改成 session 里的显式引用，
不再让类型检查持有“会被解析期增长的槽位”。

### 4.8 `Driver`

- 作为**组合根**：唯一负责构造 `Arena` / `Symbols` / `Module` / `TypeCheck` / `Parser` / `Emitter` /
  `Lower` 的地方，并注入到各组件；删除 `*_get()` 单例对其它单元的暴露（先内部化，再逐步移除）。
- 子命令用 **Command**：`CompileCmd` / `BuildCmd` / `CheckCmd` / `ShowCmd` + `struct Options`
  值对象；`main` 只解析 argv → 构造 Options → 选 Command。

### 4.9 低风险四个（TModule / LModule / Diag / ParseSupport）

- `TModule` / `LModule`：0 impl 的纯声明，**先按“类型定义 / kind 枚举 / 内联辅助”切**，是最安全的模板。
- `Diag`：拆 `DiagRegistry`（不可变码表与文本，可生成/校验）与 `DiagStore`（可变收集 + JSON）；
  `DiagStore` 已有 19 方法，按“记录 / 查询 / 序列化”再分即可。
- `ParseSupport`：`SupportOps` 55 方法里大部分是**表查询**；把 std 名/头表移成静态数据表 +
  查询函数，逻辑类（含 1 个 impl）保留。表从代码变成数据，是“以数据消除分支”的最直接收益。

## 5 反模式清单（这样拆一定失败）

1. **把 kind 分派搬到新 unit**：文件变小了，但 `if (k == N_…)` 仍散在 5 个单元 → 改一个节点种类要改 5 处。
2. **用 trait 当文件夹**：每个 2000 行一段造一个 `XxxPart`，单实现 + vtable 约束，最后仍然不能跨 unit 复用。
3. **复制上限 `#define`**：`tools/limits_sync.py` 会红，且形成新的漂移源。
4. **继续增加 `g_*`**：现在约 130 处；每拆一次加一个单例，等于把耦合从文件内搬到文件间。
5. **拆文件同时改行为**：无法用 `emit-c` diff 证明只搬移。
6. **为 1000 行阈值制造碎片**：20 个 300 行单元 + 跨单元调用，认知成本高于 1 个 6k 行单元。

## 6 设计层验收判据（与 SH-126 §4 叠加）

| # | 判据 |
| --- | --- |
| S1 | 每个新 trait **≤ 12 个方法**，且至少有一个真实调用方只依赖它（ISP 证据） |
| S2 | 单实现且无接口值调用的 trait，不得作为拆分手段；能降级为 struct + 自由函数 |
| S3 | 新单元**不新增** `g_*` 单例；全局访问器调用数不增加（逐批统计） |
| S4 | 依赖方向单向、无 import 环；`frontend` 不 import `backend` |
| S5 | 并行数组在拆分前先对象化；拆分后每个状态片段只有一个所有者 |
| S6 | 行为保持：`tools/sh94_slice_audit.py`（或等价函数体多重集）+ `--emit-c` diff 只含搬移 + seed 两轮 + 全门禁 |
| S7 | 每个拆分提交附一句“变化原因”（谁会在什么需求下改这个单元），无此句不合并 |
| S8 | 前后指标：单元行数、最大 trait 方法数、kind 分派点分布、`g_*` 使用数（记录在 SH-126） |

## 7 与 SH-126 的映射

| 批次 | 先做的设计动作 | 再写代码 |
| --- | --- | --- |
| B0（TModule/LModule） | 无（纯声明） | 直接搬 |
| B1（Pkg） | **设计评审 1**：去命名空间 trait + Repository/Strategy/Command 草图 | 拆 5 个组件 + facade |
| B2（Diag/ParseSupport/Driver/TypeCheck） | **设计评审 2**：表驱动（ParseSupport/Diag）、组合根与 Command（Driver）、规则表（TypeCheck） | 按评审拆 |
| B3（Module/Symbols/TBuilder/Stmt） | 窄接口清单（按 parse/emit/check 客户）+ `BuildContext` | 先接口后文件 |
| B4（Expr/Lower/EmitExpr） | `LowerSession`/`OwnershipPlanner`/`TokenStream` 三个设计草案 | 先对象化/上下文，再拆文件 |

> 建议把 **B1 的 Pkg 设计评审** 与 **B4 的 Lower 上下文设计** 提前并行做掉——它们分别决定
> “包管理能否在 Windows 上以策略插拔”和“lowering 的可拆性”，是后续所有批次的地基。

## 8 结论

- **要按设计拆，不是按行数拆**：先去掉三个根因（上帝状态、上帝接口、全局单例），再谈 unit 数量。
- **第一轮拆分已经证明角色接口有效**，但下一步的关键不是继续切方法，而是：
  **`Lower` 的 Context Object + 并行数组对象化**、**`Pkg` 的命名空间 trait 退场 + 组合**、
  **`Module`/`Symbols` 的窄接口 + Facade**、**`Driver` 的组合根**。
- 设计评审先于代码；每批用 S1–S8 判据验收，用 `emit-c` diff 与函数体多重集证明“只搬不改”。
