# selfhost 结构评审：大文件、大方法体、大 trait 与 OO/设计模式

| 项 | 值 |
| --- | --- |
| 基线 | `e6b634a31`（`v1.3.0-5-ge6b634a31`，工作树干净） |
| 日期 | 2026-12-04 |
| 席位 | REVIEW（只读；不改源码、脚本、issue 卡；未提交） |
| 范围 | `selfhost/**/*.ct` 与 `*.h.ct` 共 95 个文件、97,410 行；必要时参考 `lib/core` 与 [language-spec](../language-spec.md) |
| 方法 | `wc -l`、`tools/fn_size.py`、trait/impl 与分派点静态计数、抽查函数体骨架 |
| 结论 | 架构方向正确（分片、门面、模板方法已有先例），但**尺寸门禁只覆盖 5 个函数**，当前仍有 106 个函数超过 120 行，最大的 `lw_expr_body` 达 909 行且不在门禁内；三个 57–70 方法的 trait 混合了多个职责 |

> 标记约定：**[事实]** 为本报告实跑或逐行核对所得；**[推断]** 为基于当前代码结构对风险、收益或拆分边界的判断，未通过构建验证。
> 本报告不给出工期估算；拆分难度只按依赖面与回归面分档。

## 0. 结论速览

| 编号 | 级别 | 发现 | 证据 |
| --- | --- | --- | --- |
| F-01 | P1 | 尺寸门禁是“点名式”棘轮，只锁 5 个函数与 5 组前缀；101 个 >120 行函数不在门禁内，树内最大函数 909 行反而无约束 | [fn_size.py](../../tools/fn_size.py#L43-L61)、§2.2 |
| F-02 | P1 | `Driver::run` 835 行，把子命令分派、运行期初始化、单文件编译、输出收尾串成一个函数；`Module::build_main` 的 32 行阶段法是现成正例 | [Driver.h.ct](../../selfhost/ct-ast/tool/driver/Driver.h.ct#L420-L1254)、[Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4373-L4404) |
| F-03 | P1 | `lw_expr_body` 909 行、305 个决策点，是 `TExprKind` 的巨型 `match`；可按 kind 切片，模式与发射器的 `em_*` 完全一致 | [LowerExpr.h.ct](../../selfhost/ct-ast/backend/lir/LowerExpr.h.ct#L528-L1436) |
| F-04 | P1 | `Lower.h.ct` 仍留 `lw_pw_expr`（647）/`lw_pw_stmt`（541），与已拆出的 `LowerExpr`/`LowerStmt` 单元职责重叠 | [Lower.h.ct](../../selfhost/ct-ast/backend/lir/Lower.h.ct#L1488-L2134) |
| F-05 | P1 | `SymbolOps` 70、`SupportOps` 66、`ModuleOps` 57 个方法，均混合 4–6 类职责；`MAX_METHODS=64` 现在只是初始容量，不再构成硬顶 | §4.1、§4.3 |
| F-06 | P1 | `parse_decl_node` 563 + `parse_expr_stmt_node` 405 行，声明文法仍压在语句单元；拆分时必须保留 LANG-45 的结构化聚合通道 | [Stmt.h.ct](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L2729-L3291) |
| F-07 | P2 | `em_expr_mcall` 用 `aux == 4..12` 的魔术数分派 6 种方法调用形态；可抽 `em_mcall_*` 切片并给码位命名 | [EmitExpr.h.ct](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct#L1946-L2605) |
| F-08 | P2 | 类型拼写前缀剥离散落 220 处（`"struct "` 161 处、`"union "` 59 处），没有单一入口 | §5.3 |
| F-09 | P2 | `"release"` / `"drop"` / `"set_ok"` 等所有权方法名以字符串协议散落在 parser/lower/emit 至少 6 个单元 | §5.3 |
| F-10 | P2 | `Parser.h.ct` 6,231 行里 `parse_func` 494、`parse_trait` 434、`parse_enum_def` 436、`parse_impl` 429、`parse_impl_inst` 500 行，可按声明种类分单元 | §3.2 |
| F-11 | P2 | `Pkg` 的索引刷新/校验/迁移是长阶段函数（450/208/230 行），与 `br_*` 阶段法不同构 | §3.2 |
| F-12 | P2 | `TBuilder` 的 `tb_stmt` 293、`tb_type_of` 214、`tb_expr` 244 行仍以 kind 分支为主，可沿用“单一判别 + 切片” | §3.2 |
| F-13 | P2 | `OwnershipPlanner` 的 `sb_assign` 147、`sb_decl` 168 行把所有权状态判断与发射混在一起 | §3.2 |
| F-14 | P2 | `EmitDecl::emit_impls` 520 行同时处理 impl/vtable/Drop/实例壳，且是 LANG-51 的主要落点 | §4.4 |
| F-15 | P3 | `Emitter.h.ct` 1,622 行是共享基座，不建议按行数拆；`RuntimeAmalgam` 2,268 行是单一职责的拼装器 | §2.1 |
| F-16 | P3 | 45 个 trait 全部“一 trait 一 impl”，vtable 仍产生 413 处间接调用；去虚化是语言层议题，不在本次结构重构内 | §4.4 |

## 1. 口径与量化基线

### 1.1 判定标准

- **大文件**：`wc -l` > 1,000 行；只评审“是否值得拆”，不按行数强切。
- **大方法体**：先按仓库门禁 `tools/fn_size.py` 的口径（签名行到闭括号，含）；该门禁只对 [TRACKED](../../tools/fn_size.py#L43-L56) 的 5 个函数和 `pf_/lw_stmt_/ps_/pp_/br_` 前缀生效，**没有全局 120 行阈值**。因此本报告另以 120 行做体检线，并单列决策点密度。
- **大 trait**：按方法数降序；同时看方法名的职责聚类，不只看数字。
- **分级**：P1 = 已阻塞可维护性或门禁失效；P2 = 明确的重复/耦合，收益确定但需排队；P3 = 记录在案，不建议动。

### 1.2 规模基线

```console
$ find selfhost -name '*.ct' | xargs wc -l | tail -1
   97410 total
$ find selfhost -name '*.ct' | xargs wc -l | awk '$1>1000 && $2!="total"{n++;s+=$1} END{print n, s}'
29 72144
```

| 指标 | 数值 | 占比 |
| --- | ---: | ---: |
| 文件数 | 95 | — |
| 总行数 | 97,410 | 100% |
| >1,000 行文件 | 29 | 72,144 行（74.1%） |
| >2,000 行文件 | 12 | — |
| 前 20 大文件 | 20 | 61,681 行（63.3%） |
| 前端 / 后端 / tool / runtime / main | 49 / 29 / 14 / 2 / 1 个文件 | 52,981 / 34,003 / 9,644 / 604 / 178 行 |

### 1.3 门禁现状（实跑）

```console
$ python3 tools/fn_size.py --check
fn_size: lw_one_stmt 96/500 lines
fn_size: build_main 32/150 lines
fn_size: parse_postfix 136/400 lines
fn_size: parse_primary 31/150 lines
fn_size: parse_stmt 128/150 lines
fn_size: 14 pf_* helpers, all within 400 lines
fn_size: 17 lw_stmt_* helpers, all within 500 lines
fn_size: 17 ps_* helpers, all within 400 lines
fn_size: 19 pp_* helpers, all within 400 lines
fn_size: 14 br_* helpers, all within 400 lines
```

**结论 [事实]**：门禁全绿，但它只对 5 个点名函数负责。`lw_expr_body`（909）、`run`（835）、`em_expr_mcall`（660）、`lw_pw_expr`（647）、`parse_type`（612）都不在 `TRACKED` 里，`lw_expr_*` / `em_mcall_*` 也不在任何前缀规则里。

## 2. 大文件

### 2.1 前 20 大文件与拆分判断

“拆分边界”是建议，不代表已设计完成；难度按当前 `impl`/trait 约束评估。

| # | 文件 | 行数 | 职责 | 判断 | 建议边界 |
| ---: | --- | ---: | --- | --- | --- |
| 1 | [Expr.h.ct](../../selfhost/ct-ast/frontend/parse/Expr.h.ct) | 7,106 | 表达式优先级链、调用/后缀、模板展开、绑定重写、类型文法宿主 | **拆（P2）** | `ExprPrec`（二元/一元链）、`ExprCall`（`pp_call`/`pf_call_*`）、`ExprPostfix`（`parse_postfix`/下标/optional）、`ExprTemplate`、`ExprBind`；先拆 `ExprOps`（19 方法） |
| 2 | [Module.h.ct](../../selfhost/ct-ast/frontend/module/Module.h.ct) | 6,416 | 单元加载、import、builtin 层、LANG-51 布局 owner、`br_*` 构建阶段、cc 命令行与输出 | **拆（P1）** | `ModuleLoad`、`ModuleBuiltin`、`ModuleLayout`（LANG-51）、`ModuleBuild`（`br_*`）、`ModuleOutput`、`ModuleDiag` |
| 3 | [Parser.h.ct](../../selfhost/ct-ast/frontend/parse/Parser.h.ct) | 6,231 | 顶层声明、函数/记录/枚举/typedef/字段/trait/impl、import/namespace | **拆（P1）** | `ParseFunc`、`ParseRecord`（record/enum/field）、`ParseImpl`（trait/impl/impl_inst）、`ParseTU`（top_decl/import/namespace） |
| 4 | [EmitExpr.h.ct](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct) | 6,000 | 表达式/语句 kind 判别与切片、retain/release、slice、match、格式与临时 | **拆（P1）** | `EmitBodyDispatch`、`EmitCall`（含 `em_expr_mcall`）、`EmitAggregate`（init/aggregate）、`EmitControl`（match/try/opt）、`EmitSlice`、`EmitFormat` |
| 5 | [Symbols.h.ct](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct) | 4,841 | 变量/作用域、函数、类型、struct/trait、ADT、布局 owner、入口门面 | **拆（P1）** | `SymbolVars`（var/scope/closure）、`SymbolFuncs`、`SymbolTypes`、`SymbolStructs`（struct/trait/ADT）、`SymbolLayout`（LANG-51） |
| 6 | [Stmt.h.ct](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct) | 3,788 | 块/控制流、声明、表达式语句、聚合初始化、delete/own 扫描 | **拆（P1）** | `StmtDecl`（`parse_decl_node`/聚合）、`StmtFlow`（`ps_return`/`parse_block`/`parse_expr_stmt_node`）、`StmtCore` 保留宿主与 `parse_stmt` |
| 7 | [Lower.h.ct](../../selfhost/ct-ast/backend/lir/Lower.h.ct) | 3,096 | 降低会话、函数入口、`lw_pw_expr`/`lw_pw_stmt`、cleanup | **拆（P1）** | 把 `lw_pw_expr` 迁入 `LowerExpr`、`lw_pw_stmt` 迁入 `LowerStmt`；`Lower` 只留 session/函数/cleanup |
| 8 | [TBuilder.h.ct](../../selfhost/ct-ast/backend/tir/TBuilder.h.ct) | 2,827 | AST→TIR、表达式/语句/类型/子节点 | **拆（P2）** | `TBuildExpr`、`TBuildStmt`、`TBuildType`、`TBuildChildren` |
| 9 | [StmtMatch.h.ct](../../selfhost/ct-ast/frontend/parse/StmtMatch.h.ct) | 2,269 | match 语句/表达式、模式原子、绑定提交 | **拆（P2）** | `MatchPattern`（`pat_parse_*`）、`MatchParse`（`parse_match*`）、`MatchBind` |
| 10 | [RuntimeAmalgam.h.ct](../../selfhost/ct-ast/frontend/module/RuntimeAmalgam.h.ct) | 2,268 | 把逐单元 C 拼成 `--emit-c` 产物 | **不拆（P3）** | 单一职责；只可抽“文件清单/片段拼接”纯函数 |
| 11 | [EmitShell.h.ct](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct) | 2,221 | unit 体/头、实例与 ADT glue、布局校验 | **拆（P2）** | `ShellUnitBody`、`ShellHeader`、`ShellGlue`、`ShellLayoutCheck`；LANG-51 区段单独成单元 |
| 12 | [EmitDecl.h.ct](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct) | 2,162 | 全局/trait/vtable/impl/Drop/实例壳/声明切片 | **拆（P2）** | `DeclTraits`（vtable）、`DeclImpls`（`emit_impls`）、`DeclGlobals`、`DeclMaps`、`DeclInstanceShell` |
| 13 | [OwnershipPlanner.h.ct](../../selfhost/ct-ast/backend/emit/OwnershipPlanner.h.ct) | 1,900 | 所有权状态、赋值/声明/返回判定 | **拆（P2）** | `OwnState`、`OwnAssign`、`OwnDecl`、`OwnRelease` |
| 14 | [LowerStmt.h.ct](../../selfhost/ct-ast/backend/lir/LowerStmt.h.ct) | 1,668 | 语句派发、块、per-kind 切片、hoist | **缓拆（P3）** | 已按 SH-126 拆过；只把 `lw_stmt_decl`/`lw_stmt_ret` 再切片 |
| 15 | [PkgInstall.h.ct](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct) | 1,627 | 安装主流程、拉取、记录、迁移 | **拆（P2）** | `PkgInstallMain`、`PkgFetch`、`PkgRecord`、`PkgMigrate` |
| 16 | [Emitter.h.ct](../../selfhost/ct-ast/backend/emit/Emitter.h.ct) | 1,622 | 发射器入口与绑定、共享状态 | **不拆（P3）** | 共享基座；拆散会增加跨单元状态传递 |
| 17 | [ParseSupport.h.ct](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct) | 1,584 | 游标原语、符号/类型/内存门面、错误恢复 | **拆（P1/P2）** | `CursorOps`、`SymbolFacade`、`TypeFacade`、`MemFacade`；优先做“自由函数入口”而非继续加 vptr |
| 18 | [LowerExpr.h.ct](../../selfhost/ct-ast/backend/lir/LowerExpr.h.ct) | 1,482 | 表达式降低、实参/闭包、hoist 扫描 | **拆（P1）** | 把 909 行 `lw_expr_body` 按 `TK_*` 切片，文件本身可保留为派发 + 切片集合 |
| 19 | [ExprTypeParse.h.ct](../../selfhost/ct-ast/frontend/parse/ExprTypeParse.h.ct) | 1,294 | 类型拼写读取、泛型、函数指针 | **拆（P2）** | `TypeAtom`、`TypeGeneric`、`TypeFunctor`；`parse_type` 612 行先按阶段早退 |
| 20 | [Driver.h.ct](../../selfhost/ct-ast/tool/driver/Driver.h.ct) | 1,279 | 编译模式 CLI 与单文件流水线 | **拆（P1）** | `DriverCompile`、`DriverCheck`、`DriverOutput`；`run` 按阶段拆，参照 `build_main` |

### 2.2 为什么最大的文件不是最该先拆的

`Expr.h.ct` / `Parser.h.ct` / `Symbols.h.ct` 都在“一个 struct + 一个大 trait impl”里，拆文件必然先拆 trait。相反，`Module.h.ct` 的 `br_*` 已经是 14 个方法（含辅助），**只差把阶段方法搬到独立单元**；`Driver.h.ct` 的 `run` 则已有 `build_main` 这个 32 行正例可抄。因此建议顺序是：

1. **先拆已具备阶段边界、但还在宿主文件里的**：`Module` 的 `br_*`、`Driver::run`、`Lower` 的 `lw_pw_*`；
2. **再拆“按 kind 切片”已有先例的**：`LowerExpr`、`EmitExpr`、`TBuilder`；
3. **最后拆需要新设计 trait 边界的**：`Symbols`、`SupportOps`、`ModuleOps`、`StmtOps`、`ExprOps`。

### 2.3 与 2026-11-30 大文件评审的对照

上一轮评审的基线是 `97c8ce70`（[2026-11-30-selfhost-large-files-review](2026-11-30-selfhost-large-files-review.md)）。对照当前 `wc -l`：

| 文件 | 2026-11-30 | 当前 | 变化 |
| --- | ---: | ---: | --- |
| `Lower.h.ct` | 6,666 | 3,096 | **-3,570**（SH-126/127 拆分生效） |
| `Pkg`（整体） | 5,673 | 拆为 `Pkg` 1,226 + `PkgInstall` 1,627 + `PkgMeta` 875 + `PkgLock`/`PkgStore` | **已拆** |
| `EmitExpr.h.ct` | 6,303 | 6,000 | -303 |
| `Parser.h.ct` | 6,166 | 6,231 | +65 |
| `Expr.h.ct` | 6,425 | 7,106 | **+681** |
| `Module.h.ct` | 5,139 | 6,416 | **+1,277** |
| `Symbols.h.ct` | 3,954 | 4,841 | **+887** |

**判断 [推断]**：`Lower` 与 `Pkg` 的拆分已兑现；但 `Expr`/`Module`/`Symbols` 在同一窗口继续增长，说明“拆完就稳定”的假设不成立——如果没有 F-01 的尺寸棘轮扩展，新增代码会继续堆回少数宿主文件。

## 3. 大方法体

### 3.1 全量体检结果

**[事实]** 以 `tools/fn_size.py` 的 `scan`/`measure` 逻辑统计（单行签名、签名行到闭括号），`selfhost/ct-ast` 共测得 1,794 个函数：

| 阈值 | 函数数 |
| --- | ---: |
| > 120 行 | **106** |
| > 200 行 | 47 |
| > 300 行 | 23 |

决策点按 `if/for/while/switch/case/&&/||` 计。**长度与复杂度并不一致**：

- `emit_node` 154 行但只有 3 个决策点——纯 84 臂 `match` 派发，属于“长但简单”；
- `check_call` 161 行、131 个决策点（0.81/行）——短而密，才是真正的高复杂度；
- `pp_name_value` 223 行、139 个决策点、最大嵌套 10 层；
- `lw_expr_body` 909 行、305 个决策点、最大嵌套 9 层，是“又长又密”的唯一双高项。

### 3.2 超过 120 行且最值得先处理的方法（按行数）

| 行数 | 决策 | 文件:行 | 函数 | 可提取的子步骤 |
| ---: | ---: | --- | --- | --- |
| 909 | 305 | [LowerExpr.h.ct:528-1436](../../selfhost/ct-ast/backend/lir/LowerExpr.h.ct#L528-L1436) | `lw_expr_body` | 入口的 into/hoist 早退已分离；主体是 `match (TExprKind)`，按 `TK_*` 抽 `lw_expr_*` 切片，派发只保留 kind 读取 |
| 835 | 200 | [Driver.h.ct:420-1254](../../selfhost/ct-ast/tool/driver/Driver.h.ct#L420-L1254) | `run` | ① 选项预扫描 3 轮；② `build` 分派；③ `compile`/`check` 分派；④ 运行期初始化（层加载、输入读取、别名扫描）；⑤ 发射与收尾。按 ①–⑤ 抽 `drv_*`，与 `build_main` 同构 |
| 660 | 238 | [EmitExpr.h.ct:1946-2605](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct#L1946-L2605) | `em_expr_mcall` | `aux == 5` 静态 map、`aux == 12` 绑定点转换、`aux == 6` 内置层、`aux == 7/8` 类型参数、`aux == 9/10` 实例固有方法、`aux == 11` 静态固有方法、其余 trait 派发；每类抽 `em_mcall_*` |
| 647 | 240 | [Lower.h.ct:1488-2134](../../selfhost/ct-ast/backend/lir/Lower.h.ct#L1488-L2134) | `lw_pw_expr` | 已是 `switch (e->kind)` 的 30+ 个 `LE_*` 分支；按 kind 抽切片并整体迁入 `LowerExpr` |
| 612 | 218 | [ExprTypeParse.h.ct:439-1050](../../selfhost/ct-ast/frontend/parse/ExprTypeParse.h.ct#L439-L1050) | `parse_type` | ① 前置 `decl_prefix` 早退；② functor `=>` 特判；③ 主 `for (;;)` 读类型原子/限定名/泛型；④ 函数指针声明符；⑤ 收尾校验。按 ①–⑤ 抽 `pt_*` |
| 563 | 165 | [Stmt.h.ct:2729-3291](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L2729-L3291) | `parse_decl_node` | ① 属性/类型/切片括号；② `for (;;)` 多声明符；③ 初始化器（含 LANG-45 结构化聚合）；④ 尾随属性与登记。**LANG-45 的 `parse_struct_agg_init` 通道必须保持单入口** |
| 541 | 172 | [Lower.h.ct:2349-2889](../../selfhost/ct-ast/backend/lir/Lower.h.ct#L2349-L2889) | `lw_pw_stmt` | 按 `LS_*` 语句 kind 切片，迁入 `LowerStmt` |
| 520 | 156 | [EmitDecl.h.ct:600-1119](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L600-L1119) | `emit_impls` | ① trait impl 槽体；② 固有/ADT 方法；③ 默认槽填充；④ Drop/实例壳 glue。LANG-51 区段单独成 `emit_instance_shell` |
| 500 | 170 | [Parser.h.ct:5482-5981](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L5482-L5981) | `parse_impl_inst` | ① 模板名/`<参数>`；② `use` 列表；③ 节点登记；④ `while` 方法体；⑤ `}` 与 Drop 检查 |
| 494 | 133 | [Parser.h.ct:2247-2740](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L2247-L2740) | `parse_func` | ① 返回类型/切片返回；② 函数名与 SEC-22 检查；③ 泛型参数；④ 形参；⑤ 属性/原型/函数体 |
| 481 | 159 | [StmtMatch.h.ct:924-1404](../../selfhost/ct-ast/frontend/parse/StmtMatch.h.ct#L924-L1404) | `pat_parse_atom` | 按模式形态：`_`、字面量、`Opt<T>.Some`、路径/`.成员`、`{…}`、binder；每种一个 `pat_atom_*` |
| 450 | 98 | [Pkg.h.ct:425-874](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct#L425-L874) | `pkg_index_refresh` | ① 扫描已有索引；② 计算新增/删除；③ 写回；④ 摘要校验；按阶段抽 `idx_*` |
| 448 | 117 | [Module.h.ct:3239-3686](../../selfhost/ct-ast/frontend/module/Module.h.ct#L3239-L3686) | `load_unit` | ① 路径/头类型；② 读文件；③ import 扫描；④ 单元闭包登记；⑤ 失败回滚 |
| 436 | 141 | [Parser.h.ct:3729-4164](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L3729-L4164) | `parse_enum_def` | ① 标签/可见性；② 成员循环；③ payload 形态；④ 登记与尾部检查 |
| 434 | 136 | [Parser.h.ct:4427-4860](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L4427-L4860) | `parse_trait` | ① trait 头/泛型；② 方法签名循环；③ 默认体（若有）；④ 槽登记 |
| 429 | 124 | [Parser.h.ct:4863-5291](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L4863-L5291) | `parse_impl` | ① 目标类型；② `use` 列表；③ 方法循环；④ Drop 检查 |
| 405 | 164 | [Stmt.h.ct:3348-3752](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L3348-L3752) | `parse_expr_stmt_node` | 表达式语句、赋值、调用、后缀链、raw 初始化各自早退；先抽“语句形态分类” |
| 375 | 112 | [StmtMatch.h.ct:1894-2268](../../selfhost/ct-ast/frontend/parse/StmtMatch.h.ct#L1894-L2268) | `parse_match_expr` | ① 表达式 match 头；② 臂/守卫；③ `yield` 帧；④ 结果临时 |
| 371 | 38 | [TypeInfer.h.ct:423-793](../../selfhost/ct-ast/frontend/type/TypeInfer.h.ct#L423-L793) | `tc_maybe_box` | 决策密度低、长度高：主要是多段“接口类型/结构体查找/装箱节点”流水线；按 ① 接口名解析、② 结构体与 `use` 校验、③ 装箱节点构造 抽函数 |
| 367 | 82 | [Module.h.ct:4406-4772](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4406-L4772) | `br_options` | 参数解析可抽 `br_opt_*`（输出、cc、缓存、库模式、include） |
| 361 | 134 | [MapBuild.h.ct:765-1125](../../selfhost/ct-ast/frontend/parse/MapBuild.h.ct#L765-L1125) | `parse` | ① `binding`/`trait` 头；② host 形态（instance/namespace/type）；③ 配方循环；④ 槽完整性校验 |
| 310 | 53 | [Diag.h.ct:656-965](../../selfhost/ct-ast/tool/diag/Diag.h.ct#L656-L965) | `emit` | 文本通道、JSON 通道、leak/cycle 升级三分；抽 `diag_emit_text` / `diag_emit_json` |
| 302 | 89 | [StmtMatch.h.ct:1541-1842](../../selfhost/ct-ast/frontend/parse/StmtMatch.h.ct#L1541-L1842) | `parse_match` | 语句 match 头、臂循环、绑定提交；与 `parse_match_expr` 共享臂解析后可合并 |
| 296 | 113 | [LowerStmt.h.ct:491-786](../../selfhost/ct-ast/backend/lir/LowerStmt.h.ct#L491-L786) | `lw_stmt_decl` | 声明 kind、初始化器、cleanup 登记三分 |
| 295 | 121 | [Parser.h.ct:1041-1335](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L1041-L1335) | `top_decl` | 按顶层声明种类分派，已有 `struct_def_ahead`/`type_alias_ahead` 可复用 |
| 293 | 101 | [TBuilder.h.ct:1825-2117](../../selfhost/ct-ast/backend/tir/TBuilder.h.ct#L1825-L2117) | `tb_stmt` | 按语句 kind 切片，与 `tb_expr` 同构 |
| 286 | 86 | [Expr.h.ct:4408-4693](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L4408-L4693) | `pp_qual` | `A::B::method` 的限定名分段；抽 `pp_qual_seg` |
| 271 | 79 | [StmtLoop.h.ct:412-682](../../selfhost/ct-ast/frontend/parse/StmtLoop.h.ct#L412-L682) | `parse_foreach` | 头/源/绑定/体四段 |
| 263 | 89 | [Expr.h.ct:2069-2331](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L2069-L2331) | `template_expand` | 模板段扫描、替换、拼接三段 |
| 257 | 140 | [Lexer.h.ct:216-472](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L216-L472) | `next` | 扫描器主循环；可抽“数字/字符/字符串/标识符/运算符”五个 `scan_*`，**不建议**引入显式状态机对象 |

完整 106 行清单见附录 A；上表覆盖前 30 名。其余函数的归并建议：

- **Parser 声明族**（`parse_typedef` 204、`parse_params` 180、`parse_impl_inherent` 176、`parse_record_def` 240、`parse_field_def` 141、`skip_import` 136）：统一按“头/体/尾”三段抽，`Parser` 拆单元时一并处理。
- **Pkg 族**（`pkg_index_verify` 208、`pkg_migrate` 230、`pkgo_install` 224、`pkgo_install_main` 197、`pkgo_get` 150、`pkg_verify_lock` 124、`pkg_update_v2` 122）：按“读索引 → 解析依赖 → 拉取/校验 → 写回”阶段抽，阶段名与 `br_*` 对齐。
- **Emit 族**（`emit_impls` 520、`write_map` 203、`em_node_ret` 197、`emit_program` 196、`em_node_func` 125、`em_expr_call` 133、`em_expr_try` 131、`map_subst_arg` 140、`header_layout_check` 122）：按 `em_*` 现有切片约定继续切。
- **Ownership 族**（`sb_rewrite_init` 181、`sb_decl` 168、`sb_assign` 147）：按“状态判定 / hoist / 发射”三段抽。
- **类型族**（`tc_expr_ctype` 131、`tc_rewrite_init_text` 159、`parse_array_dims` 160、`tok_is_type_name` 135、`parse_inst_type` 194）：按“读拼写 / 归一化 / 判定”抽。

### 3.3 高复杂度优先于高长度

按决策密度排序（>120 行）：

| 行数 | 决策 | 密度 | 文件:行 | 函数 | 判断 |
| ---: | ---: | ---: | --- | --- | --- |
| 161 | 131 | 0.81 | [MapBuild.h.ct:402-562](../../selfhost/ct-ast/frontend/parse/MapBuild.h.ct#L402-L562) | `check_call` | **最高优先级**：短函数里塞了配方匹配/参数替换/诊断三类逻辑 |
| 223 | 139 | 0.62 | [Expr.h.ct:5111-5333](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L5111-L5333) | `pp_name_value` | 嵌套 10 层，先抽早退 |
| 182 | 112 | 0.62 | [MapBuild.h.ct:185-366](../../selfhost/ct-ast/frontend/parse/MapBuild.h.ct#L185-L366) | `check_static_call` | 与 `check_call` 同族，可合并 |
| 155 | 90 | 0.58 | [ExprTypes.h.ct:320-474](../../selfhost/ct-ast/frontend/parse/ExprTypes.h.ct#L320-L474) | `chk_brace_init` | 聚合初始化类型检查，按字段形态拆 |
| 257 | 140 | 0.54 | [Lexer.h.ct:216-472](../../selfhost/ct-ast/frontend/lex/Lexer.h.ct#L216-L472) | `next` | 字符分支密，但内聚；只抽字面量扫描 |
| 195 | 101 | 0.52 | [Parser.h.ct:1625-1819](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L1625-L1819) | `tmpl_raw_scan` | 模板原文扫描，抽“跳过嵌套” |
| 197 | 99 | 0.50 | [PkgInstall.h.ct:1201-1397](../../selfhost/ct-ast/tool/pkg/PkgInstall.h.ct#L1201-L1397) | `pkgo_install_main` | 安装主流程，阶段化 |

**判断**：`MapBuild::check_call` / `check_static_call` 是最值得先处理的高复杂度函数——它们短到不会触发任何尺寸门禁，但每行分支密度最高。

## 4. 大 trait

### 4.1 方法数排名

**[事实]** `selfhost/ct-ast` 共 45 个 trait、551 个 trait 方法、45 个 `impl ... for ...`；**每个 trait 恰好一个 impl**。前 12 名：

| 方法数 | trait | 声明位置 | 唯一 impl |
| ---: | --- | --- | --- |
| 70 | `SymbolOps` | [Symbols.h.ct:541](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L541) | [Symbols.h.ct:1366](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L1366) |
| 66 | `SupportOps` | [ParseSupport.h.ct:52](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L52) | [ParseSupport.h.ct:320](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L320) |
| 57 | `ModuleOps` | [Module.h.ct:193](../../selfhost/ct-ast/frontend/module/Module.h.ct#L193) | [Module.h.ct:2738](../../selfhost/ct-ast/frontend/module/Module.h.ct#L2738) |
| 28 | `DiagStore` | [Diag.h.ct:64](../../selfhost/ct-ast/tool/diag/Diag.h.ct#L64) | [Diag.h.ct:209](../../selfhost/ct-ast/tool/diag/Diag.h.ct#L209) |
| 26 | `ParseOps` | [Parser.h.ct:123](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L123) | [Parser.h.ct:1980](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L1980) |
| 25 | `StmtOps` | [StmtCore.h.ct:21](../../selfhost/ct-ast/frontend/parse/StmtCore.h.ct#L21) | [Stmt.h.ct:1270](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L1270) |
| 19 | `ExprOps` | [ExprCore.h.ct:23](../../selfhost/ct-ast/frontend/parse/ExprCore.h.ct#L23) | [Expr.h.ct:2063](../../selfhost/ct-ast/frontend/parse/Expr.h.ct#L2063) |
| 18 | `EmitExpr` | [EmitterCore.h.ct:173](../../selfhost/ct-ast/backend/emit/EmitterCore.h.ct#L173) | [EmitExpr.h.ct:336](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct#L336) |
| 17 | `ExprStaticType` | [ExprCore.h.ct:76](../../selfhost/ct-ast/frontend/parse/ExprCore.h.ct#L76) | [ExprStaticType.h.ct:465](../../selfhost/ct-ast/frontend/parse/ExprStaticType.h.ct#L465) |
| 15 | `MemoryOps` | [Memory.h.ct:33](../../selfhost/ct-ast/backend/mem/Memory.h.ct#L33) | [Memory.h.ct:96](../../selfhost/ct-ast/backend/mem/Memory.h.ct#L96) |
| 15 | `EmitDecl` | [EmitterCore.h.ct:133](../../selfhost/ct-ast/backend/emit/EmitterCore.h.ct#L133) | [EmitDecl.h.ct:177](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct#L177) |
| 13 | `StmtDeferOps` | [StmtCore.h.ct:161](../../selfhost/ct-ast/frontend/parse/StmtCore.h.ct#L161) | [StmtDefer.h.ct:100](../../selfhost/ct-ast/frontend/parse/StmtDefer.h.ct#L100) |

前 7 个 trait 合计 291 个方法，占全部 trait 方法的 **52.8%**。

### 4.2 单一职责判断

**`SymbolOps`（70）** —— 至少 5 类职责 [事实]：

1. 变量表与作用域栈（`declare_var`/`var_type`/`find_var`/`push_scope`/`pop_scope`）；
2. 函数表与参数列（`find_func`/`fn_*`/`ensure_fn_*`）；
3. 类型注册表与 typedef 目标（`add_type`/`type_target_*`/`find_type`）；
4. struct/trait/ADT 行（`add_struct`/`find_trait`/`ensure_trait_*`）；
5. 方法注解与入口门面（`add_meth_ann`/`meth_variadic` + `sym_*` 自由函数）。

**`SupportOps`（66）** —— 是一个“门面拼盘” [事实]：游标（`lex_next`/`accept`/`expect`）、诊断（`fail*`/`report`）、符号转发（`declare_var`/`add_func`/`add_type`）、类型层（`expr_type`/`is_iface_type`）、内存检查（`mark_owned`/`leak_*`）、恢复（`skip_body`）。它被调用 **2,281** 次（`sup->`），是树内最热的门面。

**`ModuleOps`（57）** —— 至少 6 类职责 [事实]：单元加载/import、builtin 层、LANG-51 布局 owner、`br_*` 构建阶段、cc 命令行、输出写入。它同时是“构建编排”和“导入解析”两件事，SRP 违反最明显。

### 4.3 默认实现与耦合

**[事实]** 扫描 `selfhost/ct-ast` 与 `lib/core` 的全部 trait 块（注释/字符串已剔除，按花括号配对；匹配 `    <ret> <name>(...) {` 或独占 `    {`）：**默认方法体数量为 0**。`lib/core` 的 3 个 trait（`Drop`、`Handback`、`CharStr`）也没有默认体。

因此本次评审**没有发现“默认实现调用同一 trait 未实现方法”的耦合**：

- language-spec §4.39 的默认方法机制存在，但只服务用户代码；编译器内 `trait_default` 状态仅用于展开用户 trait 默认体（[Symbols.h.ct:1183](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L1183)）；
- 默认体互相派发成环由 `trait_default_edges` 检测（[Parser.h.ct:597](../../selfhost/ct-ast/frontend/parse/Parser.h.ct#L597-L613)），不是本仓的 trait 结构问题；
- 最接近“默认实现”的是 `map trait` 配方（[CharStr.m.ct](../../lib/core/CharStr.m.ct)），但每条配方都是 1:1 直映射到 C 函数，配方之间互不调用，不存在默认体依赖。

**唯一需要留意的耦合 [推断]**：`Module.h.ct:1587` 的“全默认 trait 由 `use` 自动填充槽位”路径，与 `emit_impls` 的默认槽填充共享 `ct_trait_slot_text`/`ct_trait_impl_slot_text`。如果拆 `ModuleOps`/`EmitDecl`，这两处必须保持同一槽位顺序源。

### 4.4 拆分边界与 vtable / 实例壳影响

`MAX_METHODS` 现在是**初始容量**，不是硬上限：[Limits.h.ct:70](../../selfhost/ct-ast/frontend/sym/Limits.h.ct#L70) 定义 64，[Symbols.h.ct:2573-2590](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L2573-L2590) 的 `ensure_trait_capacity` 按倍增扩到 `CAP_LIMIT`。所以拆 trait 的动机是 **SRP 与 vtable 体积**，不是“64 方法撞顶”。

拆分边界建议：

| 现 trait | 建议拆分 | 边界依据 |
| --- | --- | --- |
| `SymbolOps` | `SymbolVars`（var/scope/closure）、`SymbolFuncs`、`SymbolTypes`、`SymbolStructs`（struct/trait/ADT）、`SymbolLayout`（LANG-51） | 现有 `sym_type_*` / `sym_fn_*` / `sym_scope_*` / `sym_adt_*` 四组入口已经按同一职责切好，可直接升格为 trait |
| `SupportOps` | `CursorOps`、`DiagFacade`、`SymbolFacade`、`TypeFacade`、`MemFacade` | 66 个方法里绝大多数是纯转发；先做自由函数入口（`sup_*`）比新增 vptr 更稳 |
| `ModuleOps` | `ModuleLoad`（read/import/scan/closure）、`ModuleBuiltin`、`ModuleLayout`（LANG-51）、`ModuleBuild`（`br_*`）、`ModuleOutput`、`ModuleDiag` | `br_*` 已是 14 个阶段方法；LANG-51 的 `assign_layout_owners`/`struct_header_form` 自成一族 |
| `ParseOps` | `ParseFunc`、`ParseRecord`、`ParseImpl`、`ParseTU` | 26 个方法已能按声明种类清晰分组 |
| `StmtOps` | `StmtDecl`、`StmtFlow`（保留 `parse_stmt` 派发） | 25 个方法中 `ps_*` 已是按语句形态切片，声明与流控制可分 |

**对 vtable 与实例壳的实际影响 [事实]**：

- 每个 `use Trait` 会在 struct 末尾追加一个 vptr 字段（language-spec §4.2）；生成 C 中已有对应实参：`struct Emitter` 的 `. __backend_emit_emitexpr_vptr = &...`（[bootstrap Emitter.c:403](../../bootstrap/ct-ast/Emitter.c#L403)），以及 `extern const struct ..._vtbl ...`（[bootstrap EmitExpr.h:251](../../bootstrap/ct-ast/EmitExpr.h#L251)）。
- vtable 初始化项按 impl 书写顺序排列，顺序即语义（language-spec §4.3）。拆 trait 会改变：trait 的槽位集合、vtable 类型名、impl 静态函数名、struct 的 vptr 字段数。
- 生成 C 的方法调用走 vptr 间接调用；`EmitExpr.c` 单文件就有 **413** 处 `__..._vptr->`。拆一个 70 方法 trait 为 5 个 trait，会把 1 个 vptr 变成 5 个，间接调用点不减少，struct 体积增加 4 个指针。
- **实例壳发射**：`EmitDecl.h.ct:1961` 的 “Pre-emit every instance shell the ADT's payload names by value” 与 `EmitShell.h.ct:2124` 的头文件实例壳是 LANG-51 的核心。拆 `EmitDecl`/`EmitShell`/`Symbols` 时，必须把“布局 owner 判定（Symbols/Module）→ 实例壳预发射（EmitDecl）→ 头文件完整布局（EmitShell）”这条链保持在同一批次、同一槽位顺序源，否则会重现 LANG-51 的 `field has incomplete type`。

**与 LANG-45/48/51 的交叉点 [事实]**：

- **LANG-45**（聚合初始化内方法调用）：[Stmt.h.ct:147](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L147) 的结构化通道 lookahead、[Stmt.h.ct:3056](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L3056) 的扁平位置列表、`parse_struct_agg_init`（[Stmt.h.ct:257](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct#L257-L398)）都在 `parse_decl_node` 的拆分范围内。拆 `parse_decl_node` 时，LANG-45 的“结构化聚合”必须保留单一入口，不能把 `{…}` 初始化器拆到两个单元后各判一次。
- **LANG-48**（ADT 构造实参字面量绑定）：落点在 `ExprAdtCtor`（[ExprAdtCtor.h.ct:96-245](../../selfhost/ct-ast/frontend/parse/ExprAdtCtor.h.ct#L96-L245)）与绑定点转换；如果拆 `Expr`/`TypeInfer`，payload 的 `lit_coerce` + `binding_convert` 顺序不能变。
- **LANG-51**（导出头泛型布局）：`Symbols` 的布局 owner（[Symbols.h.ct:829](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L829)、[Symbols.h.ct:3681](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L3681)）、`Module` 的实例布局 owner（[Module.h.ct:697](../../selfhost/ct-ast/frontend/module/Module.h.ct#L697-L851)）、`EmitDecl` 的实例壳预发射、`EmitShell` 的头文件写入是同一机制的四个落点；拆其中任一单元都要跑 LANG-51 的导出头夹具与 `check-seed` 两轮。

**拆分代价 [推断]**：新增 trait 会改变生成 C 的符号与布局，即使语义不变，也需要重生成 seed、更新 goldens，并跑 `check-ast` 的自举不动点。纯重构提交不应同时改行为。

## 5. OO 与设计模式现状

### 5.1 已经成立、应保留的模式

| 模式 | 位置 | 评价 |
| --- | --- | --- |
| 穷尽标签分派（静态 visitor 的替代） | `emit_node`/`emit_expr`/`emit_field`/`emit_inline` 对 `NodeKind` 的 `match`（[EmitExpr.h.ct:450-809](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct#L450-L809)） | **保留**。判别式只读一次，未知 kind 显式失败，新增 kind 是可见空洞；§4.74/§4.75 已把它写成内部约束 |
| 判别 + 切片 | `em_expr_*`/`em_node_*`/`em_decl_*` 自由函数（233 处调用） | **保留并推广**。用自由函数而非 trait 方法，避开了 vtable 与 MAX_METHODS 噪声 |
| 模板方法 | `Module::build_main` 的 `br_options → prepare → load_builtin → load_inputs → lib → cache → emit → finish`（[Module.h.ct:4373-4404](../../selfhost/ct-ast/frontend/module/Module.h.ct#L4373-L4404)） | **保留**。32 行的阶段序列是 `Driver::run` 的现成正例 |
| 策略 / 回调缝 | `st_hook`（[ExprCore.h.ct:612](../../selfhost/ct-ast/frontend/parse/ExprCore.h.ct#L612)）、`LowerSession` 的 `cb_expr`/`cb_block_stmt`/`cb_match_arm`（[LowerSession.h.ct:148](../../selfhost/ct-ast/backend/lir/LowerSession.h.ct#L148)）、`g_body_hook`（[EmitExpr.h.ct:164](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct#L164)） | **保留**。它们是为了打断 import 环，用函数指针是正确取舍；但 op 码目前是裸整数 |
| 构建器 / 运行上下文 | `TBuilder`、`BuildRun`、`LModulePlan`、`CcOptions` | **保留**。状态与阶段已经分开 |
| 门面 + 自由函数入口族 | `sym_type_*`/`sym_fn_*`/`sym_scope_*`/`sym_adt_*`，1,616 处调用，`sym_layout` 报 4 组已收窄、0 处直调 | **保留并推广**。这是拆 `SymbolOps`/`SupportOps` 的最低风险路径 |
| 表驱动 | 诊断码 registry、关键字表（`static const char *kw[]`）、标量类型表（[OwnershipPlanner.h.ct:395](../../selfhost/ct-ast/backend/emit/OwnershipPlanner.h.ct#L395-L417)） | **保留**。注意标量类型表只覆盖发射侧，解析/类型侧仍有重复 |

### 5.2 不算模式、但合理的“隐式状态机”

- `Lexer::next`（257 行）是字符级扫描器，用 `tok`/`pos`/`bol` 推进，没有显式状态枚举。**[推断]** 引入状态机类不会降低复杂度，只会增加间接层；只建议抽“数字/字符/字符串/标识符/运算符”五个局部函数。
- `Parser`/`Stmt` 有 `saw_trait`、`in_defer`、`switch_depth`、`for_init`、`static_decl`、`type_no_ptr` 等上下文标志。**[推断]** 这些是“递归下降 + 上下文标志”的正常形态；除非要修具体 bug，不建议改写成状态对象。

### 5.3 重复分派与字符串键

| 现象 | 量化 [事实] | 判断 |
| --- | --- | --- |
| kind 判别点 | 421 处 `kind ==` / `switch (…kind)` / `switch (k)`；`Expr.h.ct` 52、`EmitExpr.h.ct` 50、`LowerExpr.h.ct` 33 | 分层流水线天然存在，**不追求消除**；只要求同一函数内判别式只读一次 |
| `aux` 魔术码 | 536 处 `aux` 比较；`aux == 0..19`，其中 1/2/3/9/10 最密集 | **值得治理**：给每个语义命名，或在所属单元定义 `AUX_*` 常量；`em_expr_mcall` 的 4..12 最集中 |
| 类型前缀剥离 | `strncmp(x, "struct ", 7)` 161 处、`"union "` 59 处，跨 41 个文件 | **值得治理**：抽一个 `type_base_name()`（解析侧）与发射侧对应函数；但注意跨单元宏不可用，需放 `runtime::text` 或各自单元 |
| 方法名协议 | `"release"` 12 处、`"drop"` 6、`"push"` 5、`"put"` 6、`"set_ok"`/`"set_err"` 各 3，散在 parser/lower/emit | **值得治理**：在符号层提供 `is_release_method(name)` 一类谓词，避免每个单元各自拼字符串 |
| 字符串比较总量 | `strcmp(` 1,164 处；`text2` 引用 823 处 | 大部分是名字解析的合法成本；**不建议**全量改 interning，收益不确定、回归面大 |
| 诊断码字面量 | 61 个 `E-*`/`W-*` 字面量 | 已有 registry 门禁，**保持** |

### 5.4 值得做 vs 为模式而模式

**值得做（按收益排序）**：

1. **把 `fn_size` 从点名棘轮扩成“受控清单 + 前缀”**：把 `lw_expr_*`、`em_mcall_*`、`parse_decl_node`、`parse_func`、`parse_type`、`run`、`emit_impls` 纳入，给每项一个上限。否则新长出来的 909 行函数无人拦截（F-01）。
2. **复用 `build_main` 的阶段法拆 `run`**：不是引入新框架，而是把已有正例复制到同类入口（F-02）。
3. **按 kind 切片拆 `lw_expr_body` / `lw_pw_expr` / `lw_pw_stmt`**：直接复用发射器 `em_*` 的成熟形态（F-03/F-04）。
4. **完成 `SymbolOps`/`SupportOps`/`ModuleOps` 的职责拆分**：优先用 `sym_*` 自由函数入口，再决定是否新增 trait；每步都保持槽位顺序源唯一（F-05）。
5. **给 `aux` 码位命名、抽类型前缀/方法名谓词**：小改动、广覆盖，适合与上述拆分同批做（F-07/F-08/F-09）。

**为模式而模式（不建议）**：

- 引入经典 Visitor 类层次：现有 `match` 已经是穷尽、零分配、可读的静态 visitor；改成对象 visitor 只会增加 vtable 与分配。
- 把 `em_*` 改成函数指针表：`match` 的 84 臂是编译期穷尽的，查表反而丢失“新增 kind 必须显式处理”的门禁。
- 把所有 `strcmp` 改成全局 interning：名字解析是冷路径，改动面覆盖 parser/lower/emit，风险远大于收益。
- 给每个 trait 再包一层“接口”：45 个 trait 已经一 trait 一 impl，再包一层只增加 vptr。
- 按 1,000 行阈值强拆 `Emitter`/`RuntimeAmalgam`：前者是共享基座，后者是单一职责拼装器，拆了只会增加跨单元状态传递。

## 6. P1/P2/P3 清单

### P1（先做，直接影响可维护性或门禁有效性）

| 编号 | 动作 | 验收判据 |
| --- | --- | --- |
| F-01 | 扩展 `tools/fn_size.py` 的 `TRACKED`/`HELPERS`，覆盖当前 >300 行的未跟踪函数 | 每个新增项有上限；`--selftest` 有正负例；`check-ast` 第 8 门绿 |
| F-02 | `Driver::run` 按 5 阶段拆 `drv_*`，与 `build_main` 同构 | `run` 本体 ≤150 行；子命令分派与流水线分离；`ct compile`/`ct check`/`ct build` 夹具不变 |
| F-03 | `lw_expr_body` 按 `TK_*` 抽 `lw_expr_*`，派发只读 kind | 派发函数 ≤150 行；每个切片 ≤400 行；LIR 逐字节一致 |
| F-04 | `lw_pw_expr`/`lw_pw_stmt` 迁入 `LowerExpr`/`LowerStmt` 并按 kind 切片 | `Lower.h.ct` 不再含 per-kind 大分支；`lower_layout` 绿 |
| F-05 | `SymbolOps`/`SupportOps`/`ModuleOps` 按 §4.4 边界拆；先做自由函数入口 | 每个新 trait ≤25 方法；`sym_layout`/`unit_layout`/`layering` 绿 |
| F-06 | `parse_decl_node`/`parse_expr_stmt_node` 按形态拆，保留 LANG-45 单入口 | `parse_decl_node` ≤250 行；LANG-45 夹具与 ASan 绿 |

### P2（收益确定，排入后续窗口）

| 编号 | 动作 |
| --- | --- |
| F-07 | `em_expr_mcall` 按 `aux` 抽 `em_mcall_*`，并给码位命名 |
| F-08 | 抽类型前缀归一化函数，替换 220 处重复 |
| F-09 | 抽所有权方法名谓词（release/drop/retain/set_ok/set_err） |
| F-10 | `Parser` 按声明种类拆单元（func/record/impl/TU） |
| F-11 | `Pkg` 索引与安装按阶段抽函数 |
| F-12 | `TBuilder` 按 kind 切片 |
| F-13 | `OwnershipPlanner` 按“判定/hoist/发射”拆 |
| F-14 | `EmitDecl::emit_impls` 拆 trait/固有/Drop/实例壳四段 |
| F-15 | `EmitShell` 拆 unit 体/头/glue/布局校验 |

### P3（记录，不建议主动改）

| 编号 | 内容 |
| --- | --- |
| F-16 | `Emitter` 共享基座、`RuntimeAmalgam` 拼装器不按行数拆 |
| F-17 | 不引入 Visitor 类层次、不把 `em_*` 改成函数指针表 |
| F-18 | 不把全部 `strcmp` 改 interning；不把 Lexer/解析上下文改状态机对象 |
| F-19 | 45 个 trait 的“一 trait 一 impl”去虚化属于语言层优化，不在结构重构内 |

## 7. 已核实事实与推断的边界

**已验证事实（可复跑）**：

- 文件/行数、前 20 大文件、>1,000 行文件数：`find … | xargs wc -l`。
- 106 个 >120 行函数、决策点、最大嵌套：`tools/fn_size.py` 的 `measure`/`code_view` 逻辑 + 正则统计（附录 A）。
- 门禁实际覆盖：`tools/fn_size.py --check` 输出 5 个点名函数 + 5 组前缀。
- 45 个 trait、551 个方法、45 个 impl、每 trait 恰一个 impl：按花括号配对扫描。
- 默认方法体数量为 0：同一扫描在 `selfhost/ct-ast` 与 `lib/core` 均为 0。
- `MAX_METHODS=64`、`ensure_trait_capacity` 倍增到 `CAP_LIMIT`：源码逐行核对。
- 生成 C 的 vptr/vtable 与 413 处间接调用：`bootstrap/ct-ast` 逐行检索。
- `strcmp` 1,164、`aux` 比较 536、`"struct "` 前缀 161、`"union "` 59、`sym_*` 1,616、`sup->` 2,281：`grep -c`/`grep -r`。

**推断（未通过构建验证）**：

- 拆分后的具体行数、vtable 数量、性能影响。
- “先自由函数入口、后 trait”的迁移顺序对现有调用点的零改动程度。
- 各拆分项的风险排序；实际回归面取决于 import 环、seed 重生成与 LANG-45/48/51 夹具。

## 附录 A：>120 行函数全量清单（106 个）

行数与决策点口径同 §3.1；“决策点”为 `if/for/while/switch/case/&&/||` 计数。

| # | 行数 | 决策点 | 文件:行 | 函数 |
|---:|---:|---:|---|---|
| 1 | 909 | 305 | `backend/lir/LowerExpr.h.ct:528-1436` | `lw_expr_body` |
| 2 | 835 | 200 | `tool/driver/Driver.h.ct:420-1254` | `run` |
| 3 | 660 | 238 | `backend/emit/EmitExpr.h.ct:1946-2605` | `em_expr_mcall` |
| 4 | 647 | 240 | `backend/lir/Lower.h.ct:1488-2134` | `lw_pw_expr` |
| 5 | 612 | 218 | `frontend/parse/ExprTypeParse.h.ct:439-1050` | `parse_type` |
| 6 | 563 | 165 | `frontend/parse/Stmt.h.ct:2729-3291` | `parse_decl_node` |
| 7 | 541 | 172 | `backend/lir/Lower.h.ct:2349-2889` | `lw_pw_stmt` |
| 8 | 520 | 156 | `backend/emit/EmitDecl.h.ct:600-1119` | `emit_impls` |
| 9 | 500 | 170 | `frontend/parse/Parser.h.ct:5482-5981` | `parse_impl_inst` |
| 10 | 494 | 133 | `frontend/parse/Parser.h.ct:2247-2740` | `parse_func` |
| 11 | 481 | 159 | `frontend/parse/StmtMatch.h.ct:924-1404` | `pat_parse_atom` |
| 12 | 450 | 98 | `tool/pkg/Pkg.h.ct:425-874` | `pkg_index_refresh` |
| 13 | 448 | 117 | `frontend/module/Module.h.ct:3239-3686` | `load_unit` |
| 14 | 436 | 141 | `frontend/parse/Parser.h.ct:3729-4164` | `parse_enum_def` |
| 15 | 434 | 136 | `frontend/parse/Parser.h.ct:4427-4860` | `parse_trait` |
| 16 | 429 | 124 | `frontend/parse/Parser.h.ct:4863-5291` | `parse_impl` |
| 17 | 405 | 164 | `frontend/parse/Stmt.h.ct:3348-3752` | `parse_expr_stmt_node` |
| 18 | 375 | 112 | `frontend/parse/StmtMatch.h.ct:1894-2268` | `parse_match_expr` |
| 19 | 371 | 38 | `frontend/type/TypeInfer.h.ct:423-793` | `tc_maybe_box` |
| 20 | 367 | 82 | `frontend/module/Module.h.ct:4406-4772` | `br_options` |
| 21 | 361 | 134 | `frontend/parse/MapBuild.h.ct:765-1125` | `parse` |
| 22 | 310 | 53 | `tool/diag/Diag.h.ct:656-965` | `emit` |
| 23 | 302 | 89 | `frontend/parse/StmtMatch.h.ct:1541-1842` | `parse_match` |
| 24 | 296 | 113 | `backend/lir/LowerStmt.h.ct:491-786` | `lw_stmt_decl` |
| 25 | 295 | 121 | `frontend/parse/Parser.h.ct:1041-1335` | `top_decl` |
| 26 | 293 | 101 | `backend/tir/TBuilder.h.ct:1825-2117` | `tb_stmt` |
| 27 | 286 | 86 | `frontend/parse/Expr.h.ct:4408-4693` | `pp_qual` |
| 28 | 271 | 79 | `frontend/parse/StmtLoop.h.ct:412-682` | `parse_foreach` |
| 29 | 263 | 89 | `frontend/parse/Expr.h.ct:2069-2331` | `template_expand` |
| 30 | 257 | 140 | `frontend/lex/Lexer.h.ct:216-472` | `next` |
| 31 | 252 | 79 | `frontend/parse/Expr.h.ct:4858-5109` | `pp_call` |
| 32 | 249 | 112 | `frontend/parse/Stmt.h.ct:1868-2116` | `ps_return` |
| 33 | 244 | 72 | `backend/tir/TBuilder.h.ct:1334-1577` | `tb_expr` |
| 34 | 240 | 73 | `frontend/parse/Parser.h.ct:3479-3718` | `parse_record_def` |
| 35 | 230 | 65 | `tool/pkg/PkgInstall.h.ct:1398-1627` | `pkg_migrate` |
| 36 | 229 | 58 | `tool/driver/Driver.h.ct:190-418` | `load_builtin` |
| 37 | 225 | 74 | `frontend/parse/Expr.h.ct:3003-3227` | `parse_unary` |
| 38 | 224 | 88 | `tool/pkg/PkgInstall.h.ct:915-1138` | `pkgo_install` |
| 39 | 223 | 139 | `frontend/parse/Expr.h.ct:5111-5333` | `pp_name_value` |
| 40 | 218 | 58 | `frontend/parse/Expr.h.ct:6404-6621` | `pf_call_inherent` |
| 41 | 216 | 63 | `backend/emit/EmitShell.h.ct:951-1166` | `emit_unit_body` |
| 42 | 216 | 62 | `frontend/module/Module.h.ct:5032-5247` | `br_lib` |
| 43 | 214 | 105 | `backend/tir/TBuilder.h.ct:623-836` | `tb_type_of` |
| 44 | 208 | 43 | `tool/pkg/Pkg.h.ct:208-415` | `pkg_index_verify` |
| 45 | 206 | 16 | `backend/emit/EmitExpr.h.ct:450-655` | `emit_expr` |
| 46 | 204 | 70 | `frontend/parse/Parser.h.ct:4167-4370` | `parse_typedef` |
| 47 | 203 | 56 | `backend/emit/EmitHeader.h.ct:387-589` | `write_map` |
| 48 | 197 | 99 | `tool/pkg/PkgInstall.h.ct:1201-1397` | `pkgo_install_main` |
| 49 | 197 | 60 | `backend/emit/EmitExpr.h.ct:4584-4780` | `em_node_ret` |
| 50 | 197 | 43 | `frontend/parse/Stmt.h.ct:1442-1638` | `parse_block` |
| 51 | 196 | 59 | `backend/emit/Emitter.h.ct:950-1145` | `emit_program` |
| 52 | 195 | 101 | `frontend/parse/Parser.h.ct:1625-1819` | `tmpl_raw_scan` |
| 53 | 194 | 61 | `frontend/parse/ExprTypeParse.h.ct:1077-1270` | `parse_inst_type` |
| 54 | 192 | 74 | `frontend/parse/Expr.h.ct:2471-2662` | `parse_expr_inner` |
| 55 | 188 | 71 | `backend/lir/LowerStmt.h.ct:926-1113` | `lw_stmt_ret` |
| 56 | 185 | 57 | `frontend/parse/Expr.h.ct:6698-6882` | `pf_call_static` |
| 57 | 182 | 112 | `frontend/parse/MapBuild.h.ct:185-366` | `check_static_call` |
| 58 | 181 | 94 | `backend/emit/EmitInit.h.ct:151-331` | `sb_rewrite_init` |
| 59 | 180 | 60 | `frontend/parse/Parser.h.ct:2917-3096` | `parse_params` |
| 60 | 176 | 50 | `frontend/parse/Parser.h.ct:5299-5474` | `parse_impl_inherent` |
| 61 | 174 | 38 | `frontend/parse/Expr.h.ct:4233-4406` | `pp_struct_static` |
| 62 | 170 | 46 | `backend/emit/EmitShell.h.ct:1168-1337` | `impl_emit_method_inner` |
| 63 | 168 | 73 | `backend/emit/OwnershipPlanner.h.ct:858-1025` | `sb_decl` |
| 64 | 168 | 50 | `backend/lir/Lower.h.ct:789-956` | `lw_lower_func` |
| 65 | 165 | 69 | `frontend/parse/Expr.h.ct:1444-1608` | `bind_outconv_rewrite` |
| 66 | 162 | 62 | `frontend/parse/Expr.h.ct:4695-4856` | `pp_atomic` |
| 67 | 161 | 131 | `frontend/parse/MapBuild.h.ct:402-562` | `check_call` |
| 68 | 160 | 58 | `frontend/parse/ExprStaticType.h.ct:466-625` | `parse_array_dims` |
| 69 | 160 | 49 | `frontend/parse/StmtLoop.h.ct:251-410` | `parse_loop` |
| 70 | 159 | 85 | `frontend/parse/Parser.h.ct:2086-2244` | `parse_program` |
| 71 | 159 | 41 | `frontend/module/Module.h.ct:5350-5508` | `br_emit` |
| 72 | 159 | 33 | `frontend/type/TypeInitRewrite.h.ct:196-354` | `tc_rewrite_init_text` |
| 73 | 156 | 67 | `frontend/parse/Stmt.h.ct:1275-1430` | `is_decl_start` |
| 74 | 155 | 90 | `frontend/parse/ExprTypes.h.ct:320-474` | `chk_brace_init` |
| 75 | 154 | 3 | `backend/emit/EmitExpr.h.ct:656-809` | `emit_node` |
| 76 | 153 | 74 | `frontend/module/Module.h.ct:1194-1346` | `ct_shell_plan_add_glue` |
| 77 | 152 | 47 | `frontend/module/Module.h.ct:1997-2148` | `ct_map_plan_build` |
| 78 | 150 | 66 | `frontend/parse/Expr.h.ct:5563-5712` | `pf_subscript` |
| 79 | 150 | 39 | `frontend/parse/ExprAdtCtor.h.ct:96-245` | `parse_adt_ctor` |
| 80 | 150 | 33 | `tool/pkg/PkgInstall.h.ct:765-914` | `pkgo_get` |
| 81 | 147 | 71 | `backend/emit/OwnershipPlanner.h.ct:676-822` | `sb_assign` |
| 82 | 142 | 37 | `frontend/parse/Stmt.h.ct:257-398` | `parse_struct_agg_init` |
| 83 | 141 | 54 | `frontend/parse/Parser.h.ct:3297-3437` | `parse_field_def` |
| 84 | 140 | 51 | `backend/emit/EmitExpr.h.ct:5371-5510` | `map_subst_arg` |
| 85 | 137 | 57 | `backend/emit/EmitHoist.h.ct:315-451` | `hoist_scan` |
| 86 | 136 | 51 | `frontend/parse/Expr.h.ct:3289-3424` | `parse_postfix` |
| 87 | 136 | 49 | `frontend/parse/Parser.h.ct:904-1039` | `skip_import` |
| 88 | 135 | 55 | `frontend/parse/ExprStaticType.h.ct:627-761` | `tok_is_type_name` |
| 89 | 134 | 36 | `frontend/module/Module.h.ct:5524-5657` | `br_amalgam` |
| 90 | 133 | 59 | `backend/emit/EmitExpr.h.ct:1697-1829` | `em_expr_call` |
| 91 | 132 | 72 | `backend/lir/LowerExpr.h.ct:180-311` | `lw_hoist_scan_body` |
| 92 | 131 | 24 | `backend/emit/EmitExpr.h.ct:2923-3053` | `em_expr_try` |
| 93 | 131 | 12 | `frontend/type/TypeInfer.h.ct:244-374` | `tc_expr_ctype` |
| 94 | 130 | 51 | `backend/emit/EmitHeader.h.ct:591-720` | `write_abi_header` |
| 95 | 129 | 45 | `frontend/module/Module.h.ct:4052-4180` | `lib_scan` |
| 96 | 128 | 64 | `frontend/parse/Stmt.h.ct:1640-1767` | `parse_stmt` |
| 97 | 126 | 50 | `frontend/parse/ExprTraitInst.h.ct:153-278` | `parse_trait_inst_type` |
| 98 | 125 | 43 | `backend/tir/TBuilder.h.ct:1208-1332` | `tb_expr_children` |
| 99 | 125 | 34 | `frontend/parse/ExprNewObject.h.ct:165-289` | `parse_new_expr` |
| 100 | 125 | 32 | `backend/emit/EmitExpr.h.ct:4233-4357` | `em_node_func` |
| 101 | 125 | 30 | `backend/emit/EmitExpr.h.ct:5568-5692` | `match_bind_text` |
| 102 | 124 | 36 | `tool/pkg/PkgLock.h.ct:150-273` | `pkg_verify_lock` |
| 103 | 124 | 29 | `tool/pkg/PkgInstall.h.ct:537-660` | `pkgo_get_one` |
| 104 | 122 | 45 | `backend/emit/EmitShell.h.ct:1997-2118` | `header_layout_check` |
| 105 | 122 | 31 | `tool/pkg/PkgLock.h.ct:337-458` | `pkg_update_v2` |
| 106 | 121 | 33 | `frontend/module/Module.h.ct:3108-3228` | `find_builtin` |

## 附录 B：复现命令

```console
# 1. 文件规模
$ find selfhost -name '*.ct' | xargs wc -l | sort -rn | head -21
$ find selfhost -name '*.ct' | xargs wc -l | awk '$1>1000 && $2!="total"{n++;s+=$1} END{print n, s}'

# 2. 已有门禁
$ python3 tools/fn_size.py --check

# 3. >120 行函数 + 决策点（复用 fn_size 的 measure/code_view）
$ python3 - <<'PY'
import importlib.util, re, os
spec = importlib.util.spec_from_file_location("fn_size", "tools/fn_size.py")
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
base = "selfhost/ct-ast"; found = m.measure("."); cache = {}
def view(rel):
    if rel not in cache:
        cache[rel] = m.code_view(open(os.path.join(base, rel), encoding="utf-8", errors="replace").read())
    return cache[rel]
rows = []
for (rel, fn), (start, end, lines) in found.items():
    if lines <= 120: continue
    raw, code = view(rel); body = "\n".join(code[start-1:end])
    dec = sum(len(re.findall(p, body)) for p in (r"\bif\s*\(", r"\bfor\s*\(", r"\bwhile\s*\(", r"\bswitch\s*\("))
    dec += len(re.findall(r"\bcase\s+", body)) + body.count("&&") + body.count("||")
    rows.append((lines, dec, rel, fn, start, end))
for r in sorted(rows, reverse=True):
    print(r)
PY

# 4. trait 方法数与 impl
$ grep -rn '^pub trait \|^trait ' selfhost/ct-ast --include='*.ct' | wc -l
$ grep -rn '^impl .* for ' selfhost/ct-ast --include='*.ct' | wc -l

# 5. 重复分派 / 字符串键
$ grep -rn 'strcmp(' selfhost/ct-ast --include='*.ct' | wc -l
$ grep -rho 'aux == [0-9]*' selfhost/ct-ast --include='*.ct' | sort | uniq -c | sort -rn
$ grep -rn 'strncmp([^,]*, *"struct "' selfhost/ct-ast --include='*.ct' | wc -l
$ grep -rn 'strncmp([^,]*, *"union "' selfhost/ct-ast --include='*.ct' | wc -l

# 6. vtable / 间接调用
$ grep -c '__backend_emit_emitexpr_vptr->' bootstrap/ct-ast/EmitExpr.c
$ grep -n '__.*_vptr' bootstrap/ct-ast/Emitter.c | head

# 7. 文档门禁
$ python3 test/docs/check-docs.py
```
