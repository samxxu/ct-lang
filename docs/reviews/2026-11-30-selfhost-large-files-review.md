# selfhost 大文件梳理：>1000 行的 `.ct` 源文件

| 项 | 值 |
| --- | --- |
| 基线 | `97c8ce70` |
| 日期 | 2026-11-30 |
| 席位 | REVIEW |
| 范围 | `selfhost/ct-ast/**/*.ct`，按 `wc -l` 统计，不含 `bootstrap/**` 生成 C |
| 判据 | 只按“是否可拆、拆了是否值得”评审；不按行数强行切 |

## 0. 结论

`selfhost/ct-ast` 共 **72 个 `.ct`，85,585 行**；其中 **22 个文件超过 1000 行，合计 66,263 行**，占全部 Ct 源码约 **77%**。

结论分三档：

- **可以机械拆、低风险**：`TModule`、`LModule`、`ParseSupport`、`Diag`——类型表/注册表与行为分离；
- **可以拆，但要先拆 trait/接口**：`EmitDecl`、`EmitShell`、`EmitExpr`、`Driver`、`StmtMatch`、`ExprTypeParse`、`ExprStaticType`、`MapBuild`、`Symbols`、`TBuilder`；
- **高耦合、高回归风险**：`Lower`、`Expr`、`Parser`、`Pkg`、`Module`、`Stmt`、`TypeCheck`——它们多数是**一个 struct + 一个 trait impl 的大块**，拆文件必须同时拆职责边界，不是“挪函数”。

`Emitter.h.ct`（1,610 行）是发射器的共享状态/工具基座，**不建议为行数拆**；它被 `EmitDecl`/`EmitShell`/`EmitExpr` 共同依赖，拆散只会增加跨单元状态传递。

## 1. 总表

按行数降序。“可拆方向”是建议边界，不代表已经设计好；“难度”是相对当前 Ct 单 trait/impl 约束的改造难度。

| # | 文件 | 行数 | 职责 | 可拆方向 | 难度/风险 |
| ---: | --- | ---: | --- | --- | --- |
| 1 | [`backend/lir/Lower.h.ct`](../../selfhost/ct-ast/backend/lir/Lower.h.ct) | 6,666 | TIR→LIR 降低、清理/drop、loop/switch、函数收尾 | `LowerExpr` / `LowerStmt` / `LowerCleanup` / `LowerFunction`；需拆 `Lower` 的 trait/状态访问 | **高**，2–4 周 |
| 2 | [`frontend/parse/Expr.h.ct`](../../selfhost/ct-ast/frontend/parse/Expr.h.ct) | 6,425 | 表达式解析（调用/运算符/闭包/切片/`?`/optional chain/ADT/new） | `ExprAtom` / `ExprCall` / `ExprOperator` / `ExprPostfix` / `ExprClosure`；拆 `ExprOps` | **高**，2–4 周 |
| 3 | [`backend/emit/EmitExpr.h.ct`](../../selfhost/ct-ast/backend/emit/EmitExpr.h.ct) | 6,303 | 表达式 C 发射、retain/release、slice、match | `EmitExprCall` / `EmitExprAggregate` / `EmitExprControl` / `EmitExprSlice`；沿用 `impl EmitExpr for Emitter` 的分片模式 | **中**，1.5–3 周 |
| 4 | [`frontend/parse/Parser.h.ct`](../../selfhost/ct-ast/frontend/parse/Parser.h.ct) | 6,166 | 程序/函数/记录/枚举/typedef/字段/属性 | 已有 `ParseDeclOps` 分片；可再拆 `ParseRecordOps` / `ParseFuncOps` / `ParseAttrOps` | **高**，2–4 周 |
| 5 | [`tool/pkg/Pkg.h.ct`](../../selfhost/ct-ast/tool/pkg/Pkg.h.ct) | 5,673 | 包管理：git、lock、store、install、index、meta | `PkgGit` / `PkgLock` / `PkgStore` / `PkgInstall` / `PkgMeta`；`PkgIndex` 已经独立 | **中高**，2–3 周 |
| 6 | [`frontend/module/Module.h.ct`](../../selfhost/ct-ast/frontend/module/Module.h.ct) | 5,139 | 模块加载、import 解析、builtin、unit 依赖、cc 命令行 | `ModuleImport` / `ModuleUnits` / `ModuleBuiltin` / `ModuleCommand`；拆 `ModuleOps` | **高**，2–3 周 |
| 7 | [`frontend/sym/Symbols.h.ct`](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct) | 3,954 | 符号表：类型别名、函数、变量、scope、trait、struct、ADT、closure | `SymbolTypes` / `SymbolFuncs` / `SymbolScopes` / `SymbolAdt`；已有多个小 trait | **中高**，1.5–3 周 |
| 8 | [`frontend/parse/Stmt.h.ct`](../../selfhost/ct-ast/frontend/parse/Stmt.h.ct) | 3,410 | 语句/声明体、return/cleanup、loop、局部初始化 | `StmtDecl` / `StmtControl` / `StmtCleanup`；`StmtMatch` 已独立 | **高**，2–3 周 |
| 9 | [`backend/tir/TBuilder.h.ct`](../../selfhost/ct-ast/backend/tir/TBuilder.h.ct) | 2,827 | AST→TIR 构建、表达式/语句/decl | `TBuildExpr` / `TBuildStmt` / `TBuildDecl`；需要共享 builder 状态 | **中高**，1.5–3 周 |
| 10 | [`frontend/parse/StmtMatch.h.ct`](../../selfhost/ct-ast/frontend/parse/StmtMatch.h.ct) | 2,269 | match 模式读取、DNF、绑定校验、commit | `MatchPattern` / `MatchBind` / `MatchLower`；模式读与绑定检查可分开 | **中**，1–2 周 |
| 11 | [`backend/emit/EmitDecl.h.ct`](../../selfhost/ct-ast/backend/emit/EmitDecl.h.ct) | 2,090 | 全局声明、trait/vtable、map、link extern | `EmitVtable` / `EmitMap` / `EmitProto` / `EmitExtern` | **中**，1–1.5 周 |
| 12 | [`backend/emit/EmitShell.h.ct`](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct) | 1,766 | unit 头、include、原型、shell 收尾 | `EmitIncludes` / `EmitProtos` / `EmitUnitShell` | **中**，1 周 |
| 13 | [`frontend/type/TypeCheck.h.ct`](../../selfhost/ct-ast/frontend/type/TypeCheck.h.ct) | 1,729 | 类型推断、接口类型、初始化重写、box | `TypeIface` / `TypeExpr` / `TypeInit`；拆 `TypeOps` | **高**，1.5–3 周 |
| 14 | [`backend/emit/Emitter.h.ct`](../../selfhost/ct-ast/backend/emit/Emitter.h.ct) | 1,610 | 发射器共享状态、类型/名字/生命周期工具 | **不建议为行数拆**；只可抽纯工具函数 | **低收益** |
| 15 | [`tool/driver/Driver.h.ct`](../../selfhost/ct-ast/tool/driver/Driver.h.ct) | 1,585 | CLI：compile/build/check/show、参数、输出 | `DriverCompile` / `DriverBuild` / `DriverCheck`；共享 `Driver` 状态 | **中**，1–2 周 |
| 16 | [`frontend/parse/ExprTypeParse.h.ct`](../../selfhost/ct-ast/frontend/parse/ExprTypeParse.h.ct) | 1,293 | 类型读取、泛型、functor 箭头、`My::Type` | `TypeAtom` / `TypeGeneric` / `TypeFunctor` | **中**，3–5 天 |
| 17 | [`backend/tir/TModule.h.ct`](../../selfhost/ct-ast/backend/tir/TModule.h.ct) | 1,291 | TIR 类型定义/kind 枚举 | `TModuleTypes` / `TModuleKinds`；纯声明，低风险 | **易**，2–4 天 |
| 18 | [`backend/lir/LModule.h.ct`](../../selfhost/ct-ast/backend/lir/LModule.h.ct) | 1,278 | LIR 类型定义/kind 枚举 | `LModuleTypes` / `LModuleKinds`；纯声明 | **易**，2–4 天 |
| 19 | [`frontend/parse/ExprStaticType.h.ct`](../../selfhost/ct-ast/frontend/parse/ExprStaticType.h.ct) | 1,233 | 按 node kind 的静态类型分片 | 按 `ADTCTOR`/`VAR`/`TRY`/`INDEX`/`DEREF` 继续切片 | **中**，3–5 天 |
| 20 | [`frontend/parse/ParseSupport.h.ct`](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct) | 1,223 | parser 支持 trait + std 表 | `ParseSupportTables`（map std names/headers）+ 支持逻辑 | **易**，1–2 天 |
| 21 | [`tool/diag/Diag.h.ct`](../../selfhost/ct-ast/tool/diag/Diag.h.ct) | 1,182 | 诊断码 registry + warning store + JSON | `DiagRegistry`（码表/文本）+ `DiagStore` | **易**，1–2 天 |
| 22 | [`frontend/parse/MapBuild.h.ct`](../../selfhost/ct-ast/frontend/parse/MapBuild.h.ct) | 1,151 | `map trait` 构建/绑定/rewrite | `MapBuildParse` / `MapBuildBind` / `MapRewrite` | **中**，3–5 天 |

## 2. 为什么“大”不等于“该拆”

### 2.1 Ct 的 unit/接口约束

这些文件大多是 `.h.ct` 实现单元：一个主 struct + 一个 `pub trait ...Ops` + 一个 `impl` 承载大量方法。  
Ct 不允许把同一个 `impl` 的方法分散到多个 unit；拆文件必须选一种：

1. **拆成多个 Ops trait**（如 `Parser` 已有 `ParseOps` / `ParseDeclOps` 两个 impl）——改动调用方接口；
2. **抽成自由函数**，显式传 `self`/状态指针——改动函数签名；
3. **移走独立数据类型/常量表**——最安全，但只适用于 `TModule`/`LModule`/`Diag`/`ParseSupport` 这类。

所以“把 6,000 行文件切成 3 个 2,000 行文件”不是机械 `split`；它会改变 trait 边界和生成 C 的单元布局。

### 2.2 拆分本身有成本

每次拆分至少要做：

- 新 `.h.ct` unit + import；避免 import cycle；
- 把 `static` 私有 helper 改成 `pub` 或移到同 unit；
- 重新生成 seed（`selfhost/gen-seed.sh`），更新 `bootstrap/ct-ast`；
- 跑 `check-seed` 两轮、`check-ast`、`check-goldens-ast`、`check-warnings`；
- 纯重构不应改变语义，但生成 C 的文件/符号布局可能变化，不能只靠“编译通过”。

## 3. 建议顺序

### 第 1 批：低风险、纯声明/表（约 1–2 周）

- `TModule.h.ct`（1,291）
- `LModule.h.ct`（1,278）
- `ParseSupport.h.ct`（1,223）
- `Diag.h.ct`（1,182）

收益：文件数下降、边界清楚、几乎不动逻辑；风险最低。  
代价：减少的行数有限（约 5,000 行），但能建立拆分模板和门禁流程。

### 第 2 批：中风险、按发射/解析阶段切（约 3–5 周）

- `EmitDecl`、`EmitShell`、`EmitExpr`（发射器已有多 unit 结构，最适合继续切）
- `Driver`（CLI 子命令）
- `StmtMatch`（模式读/绑定/lower）
- `ExprTypeParse`、`ExprStaticType`、`MapBuild`

收益：`EmitExpr` 6,303 行可降到 2–3 个 2,000 行 unit；`Driver`/`StmtMatch` 职责变清楚。  
风险：共享 `Emitter`/parser 状态需要显式接口。

### 第 3 批：高耦合、按 trait 边界重构（约 6–10 周）

- `Pkg`（5,673）：`PkgGit`/`PkgLock`/`PkgStore`/`PkgInstall`，与 Windows 包管理直接相关，优先级最高；
- `Module`（5,139）：import/unit/builtin/command 分离；
- `Symbols`（3,954）：类型/函数/scope/ADT 分离；
- `Stmt`（3,410）、`TBuilder`（2,827）、`TypeCheck`（1,729）；
- 最后才是 `Lower`（6,666）、`Expr`（6,425）、`Parser`（6,166）。

不建议按行数从最大的开始；**按耦合度和近期改动频率**排。`Pkg` 因为 Windows 包管理要改，拆分收益最高；`Lower`/`Expr`/`Parser` 虽然最大，但当前改动风险也最高，应放最后。

## 4. 不建议做的事

- 不为“每个文件 ≤1000 行”而拆 `Emitter` 这种共享基座；
- 不把 `static` helper 简单复制到新 unit（会重复逻辑）；
- 不把 `impl` 方法搬到另一个 unit 后仍靠全局变量互访；
- 不在同一个提交里同时做“拆文件 + 行为修改”，否则无法判断回归来自哪边；
- 不跳过 seed 重新生成/`check-seed`。

## 5. 一句话结论

**22 个大文件都可以在技术上继续拆，但只有前 4 个是低风险机械拆分；`EmitExpr`/`EmitDecl`/`EmitShell`/`Driver`/`StmtMatch` 是中期最值得做的；`Lower`/`Expr`/`Parser`/`Module`/`Pkg` 需要先拆 trait/状态，属于重构而不是整理。**

如果目标是“先让代码可维护”，建议先做第 1 批 + `EmitExpr`/`Pkg` 两块；不建议一次追平所有 1000 行阈值。
