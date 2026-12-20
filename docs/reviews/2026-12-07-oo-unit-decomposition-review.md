# OO 单元拆分评审（2026-12-07）

| 项 | 值 |
| --- | --- |
| 评审基线 | `fb7f4f7d5` |
| 日期 | 2026-12-07 |
| 席位 | REVIEW |
| 范围 | `selfhost/ct-ast/**/*.ct` 的结构与职责边界，不评审具体缺陷 |
| 关联 | [2026-12-07 大文件复核](2026-12-07-selfhost-large-files-rereview.md) |
| 结论 | **文件级拆分有进展，OO 单元化尚未完成** |

## 0. 结论

这轮重构解决的是“单函数体过大”，不是“OO 单元过大”。

- 函数体 `>500` 已从 13 个降到 0，最大函数体从 1,641 行降到 396 行；
- 但仍有 31 个文件 >1,000 行、15 个 >2,000 行；`EmitWriters` 7,682 行、172 个函数；
- 更关键的是，若干“单元”只是**以类型命名的文件**：

```ct
pub struct EmitWriters {
    int unused;
}
```

```ct
pub struct PkgInstall {
    int unused;
}
```

然后行为是一组自由函数，统一接收 `struct Emitter *`、`struct Pkg *` 等外部对象指针：

```ct
pub int pkgo_fetch_git(struct Pkg *self, ...);
pub int emit_node(struct Emitter *self, int n, int ind);
```

这不是 OO 单元，只是把原来的大文件换成了“文件 + 空壳类型 + 自由函数命名空间”。按行数继续切，只会产生更多这样的命名空间，不会降低概念耦合。

**评审意见：不能把“文件变小”当作 OO 拆分完成。应先定义对象的状态、不变量和接口，再决定文件边界。**

## 1. 什么叫 OO 单元

本项目在 Ct 里能表达的 OO 单元，至少要满足：

1. **一个主对象**：单元以一个 `pub struct` 为核心，而不是 `int unused` 占位；
2. **状态与不变量**：对象拥有自己的字段、生命周期和合法状态，不只是接收外部 `self` 指针的命名空间；
3. **行为在对象上**：核心行为通过 `impl Trait for Type` 暴露；自由函数只用于无状态纯函数或很薄的适配；
4. **显式协作者**：依赖通过字段/接口注入，不通过全局变量或任意 `struct X *` 回指；
5. **窄接口**：每个对象只暴露完成职责所需的方法；调用方不应拿到整个 `Emitter`/`Parser`/`Pkg` 的全部能力；
6. **文件边界服从对象边界**：行数是结果，不是拆分依据。

这不是要求所有东西都变成类。纯函数、纯表、纯格式化可以保持无状态；**但它们不应伪装成 `int unused` 的对象**。

## 2. 当前结构证据

以下函数数/行数来自 2026-12-07 的同一套启发式扫描；方法/自由函数的归类只作结构提示，具体仍以源码签名为准。

| 文件 | 行数 | 函数数 | 源码形态 | 主要问题 |
| --- | ---: | ---: | --- | --- |
| [EmitWriters.h.ct:171](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L171) | 7,682 | 172 | `struct EmitWriters { int unused; }`，自由函数族 | 空壳对象 + 超大命名空间 |
| [Expr.h.ct:2143](../../selfhost/ct-ast/grammar/Expr.h.ct#L2143) | 7,309 | 111 | 一个 `impl ExprOps for Expr` + 大量自由 helper | 单 trait 过宽，表达式职责集中 |
| [Parser.h.ct:293](../../selfhost/ct-ast/grammar/Parser.h.ct#L293) | 6,687 | 94 | `Parser` + `ct_ParseDecl`/`ct_ParseState`，仍有大量自由函数 | 已有一部分子对象，但宿主仍过大 |
| [Symbols.h.ct](../../selfhost/ct-ast/symbols/Symbols.type.ct) | 4,996 | 149 | 多个真实表对象 + 多个 `impl ...Ops` | 对象化程度较高，但多对象挤在一个单元 |
| [Module.h.ct:730](../../selfhost/ct-ast/build/Module.h.ct#L730) | 4,050 | 78 | `impl ModuleOps for Module` + 自由构建函数 | 加载/导入/输出职责仍宽 |
| [Stmt.h.ct:1933](../../selfhost/ct-ast/grammar/Stmt.h.ct#L1933) | 3,964 | 56 | `impl StmtOps for Stmt` + 自由 helper | 语句子对象仍需细分 |
| [TBuilder.h.ct:341](../../selfhost/ct-ast/tir/TBuilder.type.ct#L341) | 2,883 | 56 | 有真实 `TBuilder` 状态，但 56 个函数以 `tb_*` 自由函数为主 | 有状态对象没有对象化行为 |
| [RuntimeAmalgam.h.ct:76](../../selfhost/ct-ast/build/AmalgamWriter.h.ct#L76) | 2,536 | 72 | `struct RuntimeAmalgam { int unused; }`，自由函数 | 空壳对象 |
| [EntryWriter.h.ct](../../selfhost/ct-ast/emit/EntryWriter.h.ct) | 2,377 | 78 | `struct EmitEntry { int unused; }`，自由函数 | 空壳对象 |
| [EmitShell.h.ct:110](../../selfhost/ct-ast/emit/ShellWriter.type.ct) | 2,271 | 43 | `int unused` + 全局 `g_plan` | 空壳对象 + 全局状态 |
| [DeclWriter.h.ct](../../selfhost/ct-ast/emit/DeclWriter.type.ct) | 2,225 | 45 | `int unused`，自由函数 | 空壳对象 |
| [ParseSupport.h.ct](../../selfhost/ct-ast/grammar/ParseSupport.h.ct) | 2,236 | 125 | `SupportOps` + 大量自由 helper | 支持层仍是函数集合 |
| [PkgInstall.h.ct:29](../../selfhost/ct-ast/pkg/PkgInstall.type.ct#L29) | 1,627 | 10 | `struct PkgInstall { int unused; }` + `pkgo_*` 自由函数 | 空壳对象，且单函数 396 行 |

这些不是“文件太大”的单一问题，而是三种不同的结构问题：

- **空壳对象**：`EmitWriters`、`RuntimeAmalgam`、`PkgInstall`、`EmitEntry`、`EmitDecl`、`EmitShell`；
- **过宽 trait/宿主**：`ExprOps`、`Parser`、`StmtOps`、`ModuleOps`；
- **对象化较好但单元拥挤**：`Symbols` 的多张表、`ParseSupport` 的多个支持对象。

## 3. 评审发现

### OO-1：空壳对象不是 OO 单元

`int unused` 明确说明这个类型没有状态；它的存在只是为了满足“unit 文件名 = 主类型名”的约定。行为全是自由函数，且多数第一个参数是别的对象：

- `emit_* (struct Emitter *self, ...)`
- `pkgo_* (struct Pkg *self, ...)`
- `tb_* (struct TBuilder *self, ...)`
- `ct_amalgam_* (...)` 直接操作外部参数

**后果**：所谓拆分只是把 6,000 行的函数体搬到另一个文件；依赖没有变少，接口没有变窄，状态仍属于原来的 `Emitter`/`Pkg`/`TBuilder`。这不是“更小的 OO 单元”，只是更小的文件。

### OO-2：一个 trait 承载过多职责

`ExprOps`、`StmtOps`、`ParseOps`、`ModuleOps` 都是“大接口”。  
把方法移到多个文件时，如果仍由同一个 trait 声明，Ct 的 `impl` 仍要求集中在一个 unit，最终只能选择：

- 保持一个大 impl；或
- 把它改成多个 trait，再让宿主对象实现多个子接口。

当前重构多次选择了前者/自由函数，因此没有形成 OO 边界。

### OO-3：共享状态用回指传递，拆分会产生循环

`EmitWriters` 的文件头已经说明了这个风险：表达式 writer、hoist、初始化 writer、ownership planner 互相调用，作为自由函数拆到不同 unit 会形成 import cycle。  
`Parser`/`Expr`/`Stmt` 也通过 `Parser *`/`Expr *` 回指共享 cursor、arena、symbols、diagnostics。

**后果**：直接按函数族切文件，会把“调用关系”变成“跨 unit 循环依赖”；真正需要的是显式的 `WriterContext`/`ParseEnv` 等小上下文对象，而不是更多文件。

### OO-4：全局状态没有归对象

`EmitShell.h.ct:117` 有 `pub struct LModulePlan *g_plan;`。  
这类全局绑定即使拆成对象，也会让对象无法独立构造/测试。OO 单元要求 plan 通过构造参数或 `bind` 接口注入，而不是文件级全局变量。

### OO-5：用行数当拆分判据，会奖励错误的拆法

`EmitWriters` 7,682 行、172 个函数，最大函数 205 行；`PkgInstall` 1,627 行、10 个函数，最大函数 396 行。  
两者都是“大文件”，但问题相反：

- `EmitWriters` 需要的是**把自由函数族归入 writer 对象/上下文**，而不是再切文件；
- `PkgInstall` 需要的是**把 396 行 fetch 流程拆成对象内的步骤/协作者**，而不是按 1,000 行切。

如果只看 `wc -l`，会把这两类问题混为一谈。

## 4. 建议的目标 OO 单元

下面按“对象 + 拥有的状态 + 对外接口”给出方向；不要求一次全部实施。

### 4.1 表达式解析

当前：`Expr` + `ExprOps` + 99 个自由 helper。

目标：

| 对象 | 拥有的状态/职责 | 接口 |
| --- | --- | --- |
| `ExprParser` | 表达式入口、优先级链、错误恢复 | `parse_expr` / `parse_assign` |
| `ExprAtom` | 字面量、标识符、`new`、ADT 构造、括号 | `atom()` |
| `ExprPostfix` | `.`/`->`/`[]`/`?`/optional chain/调用后缀 | `postfix(base)` |
| `ExprCall` | 参数列表、call-graph 记录、模板调用 | `call(callee)` |
| `ExprBinary` | 二元/一元运算符、优先级 | `binary(lhs, min_prec)` |
| `ExprType` | `sizeof`、cast、类型实参 | `type_expr()` |
| `ExprTemplate` | 模板字面量展开 | `template(node)` |

它们共享一个显式的 `ExprEnv`（cursor、arena、symbols、diag、call table），由 `ExprParser` 构造并注入；不再各自持有 `struct Expr *` 回指。

### 4.2 语句解析

当前：`Stmt` + `StmtOps` + `StmtMatch`/`StmtLoop`/`StmtSwitch` 等。

目标：

- `StmtParser` 作为 facade；
- `BlockParser`：block/scope/defer/cleanup；
- `ControlParser`：if/while/for/switch/match 的通用骨架；
- `DeclStmtParser`：局部声明、初始化、`own`；
- `ReturnParser`：return/break/continue、错误出口。

共享 `ParseEnv`；`StmtMatch`/`StmtLoop`/`StmtSwitch` 保留为专用子对象，而不是同文件函数。

### 4.3 翻译单元/声明解析

当前：`Parser` + `ct_ParseDecl`/`ct_ParseState`/`ct_ParserWire`，仍有 `parse_impl`、`parse_impl_inst`、`parse_func`、`parse_record_def`、`parse_typedef`、`parse_enum_def`、`top_decl` 等 >200 方法。

目标：

- `TranslationUnitParser`：顶层循环、namespace、import；
- `DeclParser`：record/enum/typedef/func/trait 声明；
- `ImplParser`：impl/inherent impl/方法签名；
- `AttrParser`：属性/可见性/修饰符；
- `ParseState` 与 `ParseTables` 保留为状态对象，通过构造注入。

### 4.4 发射器

当前：`Emitter` + `EmitWriters` 的 172 个自由函数、`EmitDecl`/`EmitShell`/`EmitEntry` 的空壳。

目标：

| 对象 | 职责 |
| --- | --- |
| `WriterContext` | 输出 sink、缩进、临时名、hoist/intro 状态、错误状态 |
| `ExprWriter` | 表达式发射、retain/release、临时对象 |
| `StmtWriter` | 语句/控制流/声明语句 |
| `DeclWriter` | 全局声明、vtable、map、extern |
| `HeaderWriter` | include/prototype/header shell |
| `EntryWriter` | 入口/plan/shell 编排 |
| `ShellWriter` | unit shell 收尾 |

递归关系通过 `WriterContext` 或显式 writer 接口解决，不再用 `emit_* (Emitter *)` 自由函数族。`Emitter` 只保留 facade 和少量跨 writer 状态。

### 4.5 符号表

`Symbols` 已经是较好的对象化样本：`TypeTable`、`AliasTable`、`AdtTable`、`FnRegistry` 等都有 `impl ...Ops`。  
问题不是对象，而是**多对象挤在一个 4,996 行单元**。

目标：

- `SymbolTableSet` facade；
- `TypeTable`、`ValueTable`、`ScopeStack`、`TraitTable`、`AdtTable`、`ClosureTable`、`ImplTable` 分 unit；
- 每个表拥有自己的行/容量/不变量，`Symbols` 只做协作与查询编排。

这是低语义风险、较机械的对象边界拆分，适合作为后续批次。

### 4.6 Pkg

`PkgInstall` 是当前最明确的“空壳 + 上帝函数”组合：

```ct
pub struct PkgInstall { int unused; }
pub int pkgo_fetch_git(struct Pkg *self, ...);
```

目标：

- `Installer`：拥有 `PkgStore`/`PkgLock`/`PkgMeta`/`PkgGit`/`Reporter` 协作者；
- `GitFetcher`：fetch/clone/checkout/commit 校验；
- `InstallPlanner`：依赖排序、目标布局、manifest 写入；
- `Pkg` 作为 facade，只做命令分发和对象组装。

`pkgo_fetch_git` 的 396 行应拆成 `GitFetcher` 内的多个步骤方法，而不是从 `PkgInstall` 文件再切出去。

### 4.7 构建/TIR

- `Module` → `ModuleLoader`、`ImportResolver`、`BuiltinLoader`、`BuildOutput`；`Module` facade；
- `RuntimeAmalgam` → `AmalgamWriter`（拥有文件列表、drop 表、输出 sink）；
- `TBuilder` → `TBuilder` 对象 + `TExprBuilder`、`TStmtBuilder`、`TTypeBuilder`，共享 `BuildContext`；
- `LirPrint` 保持打印器对象/纯函数，不按行数拆。

## 5. 优先级

不建议按文件行数从大到小做，建议按“结构收益/风险”排序：

| 顺序 | 对象 | 理由 | 风险 |
| ---: | --- | --- | --- |
| 1 | `PkgInstall` → `Installer`/`GitFetcher` | 空壳 + 396 行 fetch + 当前 Pkg 热点 | 中 |
| 2 | `RuntimeAmalgam` → `AmalgamWriter` | 空壳对象，状态可完整收进对象 | 低 |
| 3 | `EmitEntry`/`EmitDecl`/`EmitShell` → writer 对象 | 空壳/全局 `g_plan`，可直接对象化 | 中 |
| 4 | `TBuilder` → 对象方法 + 子 builder | 有状态但行为仍是自由函数 | 中 |
| 5 | `Expr` → 原子/后缀/调用/二元/模板子对象 | 337/317 行函数集中，解析核心 | 高 |
| 6 | `Parser` → TU/Decl/Impl/Attr 子对象 | 7 个 >200 解析方法 | 高 |
| 7 | `Stmt` → block/control/decl/return 子对象 | 249 行函数与大量 helper | 高 |
| 8 | `Symbols` → 表分 unit | 已对象化，主要是单元拥挤 | 低语义风险、机械 |
| 9 | `EmitWriters` → `WriterContext` + writers | 最大文件、递归簇 | 最高 |
| 10 | `Module` → loader/import/output | 4,050 行、职责宽 | 高 |

`EmitWriters` 不是第一个做的对象化目标：它最大，但递归耦合最强，先做会把 import cycle 风险集中在最复杂处。先把 Pkg/Runtime/EmitEntry 这类“空壳可完整收进对象”的做出来，建立对象化模板。

## 6. 验收判据

建议把 OO 单元化写成可检查的评审判据，而不是只看行数：

1. **禁止空壳类型**：新增/保留的 `pub struct X { int unused; }` 必须说明为什么是无状态纯函数命名空间；否则视为未对象化；
2. **禁止核心行为以自由函数接收外部宿主指针**：`foo(struct Parser *self, ...)`、`foo(struct Emitter *self, ...)` 只能作为极薄适配，不得承载主要流程；
3. **一个对象一个状态边界**：字段、生命周期、失败状态、清理责任在对象内；
4. **接口窄化**：对象只暴露职责方法；调用方不应获得整个 `Emitter`/`Parser`/`Pkg` 的能力；
5. **无文件级全局状态**：如 `g_plan` 改为对象字段/注入；
6. **无 import cycle**：拆分前先画协作者图；递归簇通过 `Context`/接口收敛；
7. **函数体上限**：硬上限 ≤300 行，软目标 ≤200 行；当前 3 个 >300、44 个 >200；
8. **文件行数只作告警**：>1,000 行不是拆分理由；`EmitWriters` 这种“多小函数簇”要按对象/职责判断。

## 7. 最终意见

- 这轮重构在“减小函数体”上是成功的，应该保留；
- 但它主要是**文件级拆分**，不是 OO 单元拆分；
- 当前最大的结构债不是 31 个 >1,000 行文件，而是**空壳对象 + 自由函数家族 + 过宽 trait/宿主**；
- 下一轮应先做 3–4 个对象化样板（`PkgInstall`、`RuntimeAmalgam`、`TBuilder`、`EmitEntry`/`EmitDecl`/`EmitShell`），再动 `Expr`/`Parser`/`Stmt`/`EmitWriters`；
- 如果继续用“拿刀切文件”的方式追行数，文件会更碎，概念耦合不会降低，评审不应把这种拆分记为完成。
