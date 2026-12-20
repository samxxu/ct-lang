# selfhost 大文件复核（2026-12-07）

| 项 | 值 |
| --- | --- |
| 评审基线 | `fb7f4f7d5` |
| 对比基线 | `97c8ce70`（2026-11-30 报告） |
| 日期 | 2026-12-07 |
| 席位 | REVIEW |
| 范围 | `selfhost/ct-ast/**/*.ct`，按 `wc -l`；不含 `bootstrap/**` 生成 C |
| 判据 | 文件 >1,000 行；函数体 >100 / >200 / >300 / >500 行；同一脚本复核两棵树 |

## 0. 结论

重构确实把**单个函数体**压下来了，但没有把所有大文件消灭：

- 当前 **125 个 `.ct` 文件，107,499 行**（旧基线 72 个、85,585 行）；
- **31 个文件 >1,000 行**（旧 22 个），其中 **15 个 >2,000 行**（旧 11 个）；最大文件从 6,666 行变为 **7,682 行**；
- **2,563 个函数/方法**（旧 1,576 个）；
- **函数体 >500：0 个**（旧 13 个）；**>300：3 个**（旧 28 个）；**>200：44 个**（旧 45 个）；**>100：172 个**（旧 119 个）；
- 最大函数体从 **1,641 行降到 396 行**。

所以结论要分开说：

1. **超大方法体治理是成功的**：`>500` 清零，`>300` 从 28 降到 3；
2. **超大文件还没有解决**：拆分增加了文件数，31 个文件仍 >1,000 行；
3. **“文件大”不等于“函数大”**：`EmitWriters` 有 7,682 行、172 个函数，最大函数仅 205 行；`Symbols` 4,996 行、149 个函数，最大 149 行。这类文件是“多函数簇”，不能按方法体大小判断是否需要拆。

## 1. 复核方法

- 文件行数：`find selfhost/ct-ast -name '*.ct' | xargs wc -l`；
- 函数/方法体：按 `.ct` 的大括号配对提取，去掉注释/字符串；`impl` 内缩进方法记为“方法”，顶层函数记为“函数”；
- 分支：函数体内 `if/for/while/switch/case/match`、`?`、`&&`、`||` 的出现次数；
- 旧基线用同一脚本在 `git archive 97c8ce70` 的副本上计算；
- 这是启发式扫描，不是编译器 AST；绝对值可能有 ±1 行误差，但用于同基线对比足够稳定。

## 2. 超大文件（>2,000 行）

| # | 文件 | 行数 | 函数数 | 最大函数体 | 最大分支 |
| ---: | --- | ---: | ---: | ---: | ---: |
| 1 | [EmitWriters.h.ct](../../selfhost/ct-ast/emit/EmitWriters.h.ct) | 7,682 | 172 | 205 | 95 |
| 2 | [Expr.h.ct](../../selfhost/ct-ast/grammar/Expr.h.ct) | 7,309 | 111 | 337 | 139 |
| 3 | [Parser.h.ct](../../selfhost/ct-ast/grammar/Parser.h.ct) | 6,687 | 94 | 249 | 104 |
| 4 | [Symbols.h.ct](../../selfhost/ct-ast/symbols/Symbols.type.ct) | 4,996 | 149 | 149 | 45 |
| 5 | [Module.h.ct](../../selfhost/ct-ast/build/Module.h.ct) | 4,050 | 78 | 217 | 65 |
| 6 | [Stmt.h.ct](../../selfhost/ct-ast/grammar/Stmt.h.ct) | 3,964 | 56 | 249 | 116 |
| 7 | [TBuilder.h.ct](../../selfhost/ct-ast/tir/TBuilder.type.ct) | 2,883 | 56 | 245 | 111 |
| 8 | [RuntimeAmalgam.h.ct](../../selfhost/ct-ast/build/AmalgamWriter.h.ct) | 2,536 | 72 | 275 | 137 |
| 9 | [LirPrint.h.ct](../../selfhost/ct-ast/emit/LirPrint.type.ct) | 2,477 | 45 | 92 | 47 |
| 10 | [StmtMatch.h.ct](../../selfhost/ct-ast/grammar/StmtMatch.type.ct) | 2,392 | 39 | 241 | 80 |
| 11 | [EntryWriter.h.ct](../../selfhost/ct-ast/emit/EntryWriter.h.ct) | 2,377 | 78 | 221 | 104 |
| 12 | [EmitShell.h.ct](../../selfhost/ct-ast/emit/ShellWriter.type.ct) | 2,271 | 43 | 215 | 63 |
| 13 | [ParseSupport.h.ct](../../selfhost/ct-ast/grammar/ParseSupport.h.ct) | 2,236 | 125 | 120 | 43 |
| 14 | [DeclWriter.h.ct](../../selfhost/ct-ast/emit/DeclWriter.type.ct) | 2,225 | 45 | 211 | 68 |
| 15 | [OwnershipPlanner.h.ct](../../selfhost/ct-ast/semantics/OwnershipPlanner.type.ct) | 2,008 | 88 | 170 | 76 |

| # | 文件 | 行数 | 函数数 | 最大函数体 | 最大分支 |
| ---: | --- | ---: | ---: | ---: | ---: |
| 1 | [LowerStmt.h.ct](../../selfhost/ct-ast/lir/LowerStmt.type.ct) | 1,681 | 29 | 232 | 98 |
| 2 | [Emitter.h.ct](../../selfhost/ct-ast/emit/Emitter.h.ct) | 1,654 | 33 | 200 | 60 |
| 3 | [LowerExpr.h.ct](../../selfhost/ct-ast/lir/LowerExpr.type.ct) | 1,641 | 42 | 131 | 76 |
| 4 | [PkgInstall.h.ct](../../selfhost/ct-ast/pkg/PkgInstall.type.ct) | 1,627 | 10 | 396 | 120 |
| 5 | [Driver.h.ct](../../selfhost/ct-ast/cli/Driver.h.ct) | 1,469 | 15 | 239 | 63 |
| 6 | [ExprTypeParse.h.ct](../../selfhost/ct-ast/grammar/ExprTypeParse.type.ct) | 1,387 | 18 | 220 | 67 |
| 7 | [Pkg.h.ct](../../selfhost/ct-ast/pkg/Pkg.h.ct) | 1,297 | 17 | 219 | 54 |
| 8 | [ExprStaticType.h.ct](../../selfhost/ct-ast/grammar/ExprStaticType.type.ct) | 1,278 | 20 | 160 | 59 |
| 9 | [Diag.h.ct](../../selfhost/ct-ast/diag/Diag.h.ct) | 1,263 | 68 | 199 | 39 |
| 10 | [LowerTypes.h.ct](../../selfhost/ct-ast/lir/LowerTypes.type.ct) | 1,259 | 44 | 52 | 56 |
| 11 | [Lower.h.ct](../../selfhost/ct-ast/lir/Lower.h.ct) | 1,243 | 23 | 166 | 56 |
| 12 | [TypeInfer.h.ct](../../selfhost/ct-ast/semantics/TypeInfer.type.ct) | 1,236 | 31 | 197 | 41 |
| 13 | [ExprTypes.h.ct](../../selfhost/ct-ast/grammar/ExprTypes.h.ct) | 1,202 | 17 | 157 | 91 |
| 14 | [MapBuild.h.ct](../../selfhost/ct-ast/grammar/MapBuild.h.ct) | 1,189 | 15 | 247 | 131 |
| 15 | [LModule.h.ct](../../selfhost/ct-ast/lir/LModule.type.ct) | 1,106 | 51 | 25 | 11 |
| 16 | [TModule.h.ct](../../selfhost/ct-ast/tir/TModule.type.ct) | 1,056 | 39 | 57 | 31 |

## 3. 1,000–2,000 行文件

上表第二段列出 16 个；这些文件大多已经是拆分后的“单元”，继续按行数机械切分收益较低，除非其中的函数体或函数数量仍然过高。

## 4. 超大函数/方法（>300 行）

| 体行 | 分支 | 类型 | 位置 | 名称 |
| ---: | ---: | :---: | --- | --- |
| 396 | 120 | 方法 | [PkgInstall.h.ct:47](../../selfhost/ct-ast/pkg/PkgInstall.type.ct#L47) | `pkgo_fetch_git` |
| 337 | 96 | 方法 | [Expr.h.ct:3390](../../selfhost/ct-ast/grammar/Expr.h.ct#L3390) | `parse_qual_path` |
| 317 | 103 | 函数 | [Expr.h.ct:6033](../../selfhost/ct-ast/grammar/Expr.h.ct#L6033) | `pf_member_call` |

这三个是当前最明确的“超大方法体”：

- `pkgo_fetch_git`：396 行、120 分支，且是 `PkgInstall` 的方法；Pkg 拆分后仍在单函数里保留较多流程；
- `parse_qual_path`：337 行、96 分支，属于 `Expr` 的限定路径解析；
- `pf_member_call`：317 行、103 分支，是 `Expr` 的自由函数，说明拆分后仍有表达式分支聚合。

## 5. 200–300 行函数/方法

共 41 个；连同上面的 3 个，当前 **44 个 >200 行**。方法 19 个、自由函数 25 个。

| 体行 | 分支 | 类型 | 位置 | 名称 |
| ---: | ---: | :---: | --- | --- |
| 275 | 137 | 函数 | [RuntimeAmalgam.h.ct:2006](../../selfhost/ct-ast/build/AmalgamWriter.h.ct#L2006) | `tr_trim_core` |
| 249 | 116 | 函数 | [Stmt.h.ct:3428](../../selfhost/ct-ast/grammar/Stmt.h.ct#L3428) | `stmt_ps_return` |
| 249 | 69 | 方法 | [Parser.h.ct:5287](../../selfhost/ct-ast/grammar/Parser.h.ct#L5287) | `parse_impl` |
| 248 | 85 | 方法 | [Expr.h.ct:2150](../../selfhost/ct-ast/grammar/Expr.h.ct#L2150) | `template_expand` |
| 247 | 96 | 方法 | [MapBuild.h.ct:916](../../selfhost/ct-ast/grammar/MapBuild.h.ct#L916) | `parse` |
| 247 | 83 | 函数 | [Expr.h.ct:4855](../../selfhost/ct-ast/grammar/Expr.h.ct#L4855) | `pp_call` |
| 246 | 81 | 方法 | [Stmt.h.ct:2778](../../selfhost/ct-ast/grammar/Stmt.h.ct#L2778) | `parse_decl_node` |
| 245 | 83 | 函数 | [TBuilder.h.ct:1353](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1353) | `tb_expr` |
| 245 | 78 | 函数 | [Parser.h.ct:635](../../selfhost/ct-ast/grammar/Parser.h.ct#L635) | `ptr_method` |
| 243 | 73 | 方法 | [StmtLoop.h.ct:467](../../selfhost/ct-ast/grammar/StmtLoop.type.ct#L467) | `parse_foreach` |
| 241 | 80 | 方法 | [StmtMatch.h.ct:1872](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L1872) | `parse_match` |
| 239 | 95 | 函数 | [TBuilder.h.ct:1922](../../selfhost/ct-ast/tir/TBuilder.type.ct#L1922) | `tb_stmt` |
| 239 | 45 | 函数 | [Driver.h.ct:1064](../../selfhost/ct-ast/cli/Driver.h.ct#L1064) | `cmd_compile_unit` |
| 234 | 139 | 函数 | [Expr.h.ct:5104](../../selfhost/ct-ast/grammar/Expr.h.ct#L5104) | `pp_name_value` |
| 232 | 98 | 函数 | [LowerStmt.h.ct:577](../../selfhost/ct-ast/lir/LowerStmt.type.ct#L577) | `lw_stmt_decl` |
| 231 | 69 | 方法 | [Parser.h.ct:5730](../../selfhost/ct-ast/grammar/Parser.h.ct#L5730) | `parse_impl_inst` |
| 231 | 63 | 方法 | [Driver.h.ct:216](../../selfhost/ct-ast/cli/Driver.h.ct#L216) | `load_builtin` |
| 230 | 51 | 方法 | [Parser.h.ct:3946](../../selfhost/ct-ast/grammar/Parser.h.ct#L3946) | `parse_func` |
| 229 | 66 | 函数 | [PkgInstall.h.ct:1399](../../selfhost/ct-ast/pkg/PkgInstall.type.ct#L1399) | `pkg_migrate` |
| 226 | 69 | 方法 | [StmtMatch.h.ct:2165](../../selfhost/ct-ast/grammar/StmtMatch.type.ct#L2165) | `parse_match_expr` |
| 226 | 65 | 方法 | [Parser.h.ct:4468](../../selfhost/ct-ast/grammar/Parser.h.ct#L4468) | `parse_record_def` |
| 223 | 88 | 方法 | [PkgInstall.h.ct:916](../../selfhost/ct-ast/pkg/PkgInstall.type.ct#L916) | `pkgo_install` |
| 222 | 78 | 方法 | [Expr.h.ct:2911](../../selfhost/ct-ast/grammar/Expr.h.ct#L2911) | `parse_unary` |
| 221 | 104 | 函数 | [EntryWriter.h.ct](../../selfhost/ct-ast/emit/EntryWriter.h.ct) | `ct_shell_plan_add_surface` |
| 220 | 67 | 函数 | [ExprTypeParse.h.ct:772](../../selfhost/ct-ast/grammar/ExprTypeParse.type.ct#L772) | `tp_ident_bare` |
| 219 | 64 | 函数 | [Expr.h.ct:6429](../../selfhost/ct-ast/grammar/Expr.h.ct#L6429) | `pf_call_inherent` |
| 219 | 46 | 函数 | [Pkg.h.ct:501](../../selfhost/ct-ast/pkg/Pkg.h.ct#L501) | `pir_load_rows` |
| 217 | 65 | 函数 | [Module.h.ct:2306](../../selfhost/ct-ast/build/Module.h.ct#L2306) | `module_br_lib` |
| 215 | 111 | 函数 | [TBuilder.h.ct:632](../../selfhost/ct-ast/tir/TBuilder.type.ct#L632) | `tb_type_of` |
| 215 | 63 | 函数 | [EmitShell.h.ct:970](../../selfhost/ct-ast/emit/ShellWriter.type.ct) | `emit_unit_body` |
| 211 | 61 | 函数 | [DeclWriter.h.ct](../../selfhost/ct-ast/emit/DeclWriter.type.ct) | `emit_impls_trait_rows` |
| 210 | 71 | 方法 | [Parser.h.ct:4914](../../selfhost/ct-ast/grammar/Parser.h.ct#L4914) | `parse_typedef` |
| 208 | 68 | 函数 | [DeclWriter.h.ct](../../selfhost/ct-ast/emit/DeclWriter.type.ct) | `emit_impls` |
| 207 | 46 | 函数 | [Pkg.h.ct:209](../../selfhost/ct-ast/pkg/Pkg.h.ct#L209) | `pkg_index_verify` |
| 206 | 72 | 方法 | [Parser.h.ct:4705](../../selfhost/ct-ast/grammar/Parser.h.ct#L4705) | `parse_enum_def` |
| 205 | 95 | 方法 | [Parser.h.ct:1449](../../selfhost/ct-ast/grammar/Parser.h.ct#L1449) | `top_decl` |
| 205 | 17 | 函数 | [EmitWriters.h.ct:1872](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L1872) | `emit_expr` |
| 204 | 65 | 方法 | [Stmt.h.ct:3080](../../selfhost/ct-ast/grammar/Stmt.h.ct#L3080) | `parse_expr_stmt_node` |
| 202 | 72 | 函数 | [RuntimeAmalgam.h.ct:1196](../../selfhost/ct-ast/build/AmalgamWriter.h.ct#L1196) | `merge_single_header` |
| 202 | 65 | 函数 | [EmitWriters.h.ct:6178](../../selfhost/ct-ast/emit/EmitWriters.h.ct#L6178) | `em_node_ret` |
| 202 | 57 | 函数 | [EmitHeader.h.ct:418](../../selfhost/ct-ast/emit/EmitHeader.type.ct#L418) | `write_map` |

## 6. 分支热点

行数不是唯一指标；以下函数分支数最高，即使体行没有到 200，也应优先复核：

| 分支 | 体行 | 位置 | 名称 |
| ---: | ---: | --- | --- |
| 139 | 234 | [Expr.h.ct:5104](../../selfhost/ct-ast/grammar/Expr.h.ct#L5104) | `pp_name_value` |
| 137 | 275 | [RuntimeAmalgam.h.ct:2006](../../selfhost/ct-ast/build/AmalgamWriter.h.ct#L2006) | `tr_trim_core` |
| 131 | 161 | [MapBuild.h.ct:551](../../selfhost/ct-ast/grammar/MapBuild.h.ct#L551) | `check_call` |
| 120 | 396 | [PkgInstall.h.ct:47](../../selfhost/ct-ast/pkg/PkgInstall.type.ct#L47) | `pkgo_fetch_git` |
| 116 | 249 | [Stmt.h.ct:3428](../../selfhost/ct-ast/grammar/Stmt.h.ct#L3428) | `stmt_ps_return` |
| 112 | 148 | [MapBuild.h.ct:651](../../selfhost/ct-ast/grammar/MapBuild.h.ct#L651) | `check_static_call` |
| 111 | 215 | [TBuilder.h.ct:632](../../selfhost/ct-ast/tir/TBuilder.type.ct#L632) | `tb_type_of` |
| 104 | 221 | [EntryWriter.h.ct](../../selfhost/ct-ast/emit/EntryWriter.h.ct) | `ct_shell_plan_add_surface` |
| 104 | 202 | [Parser.h.ct:3677](../../selfhost/ct-ast/grammar/Parser.h.ct#L3677) | `tmpl_raw_scan` |
| 103 | 317 | [Expr.h.ct:6033](../../selfhost/ct-ast/grammar/Expr.h.ct#L6033) | `pf_member_call` |

## 7. 与旧基线的对比

| 指标 | `97c8ce70` | 当前 `fb7f4f7d5` | 判断 |
| --- | ---: | ---: | --- |
| `.ct` 文件数 | 72 | 125 | 拆分增加 |
| 总行数 | 85,585 | 107,499 | 拆分的 import/接口开销 |
| 文件 >1,000 行 | 22 | 31 | 未解决 |
| 文件 >2,000 行 | 11 | 15 | 未解决 |
| 文件 >3,000 行 | 8 | 6 | 改善 |
| 文件 >5,000 行 | 6 | 3 | 改善 |
| 最大文件 | 6,666（`Lower`） | 7,682（`EmitWriters`） | **变大** |
| 函数/方法数 | 1,576 | 2,563 | 拆分增加 |
| 函数 >500 行 | 13 | 0 | **清零** |
| 函数 >300 行 | 28 | 3 | **显著改善** |
| 函数 >200 行 | 45 | 44 | 基本持平 |
| 函数 >100 行 | 119 | 172 | 分母增加 |
| 最大函数体 | 1,641（`parse_postfix`） | 396（`pkgo_fetch_git`） | **显著改善** |

旧基线最大的几个函数（`parse_postfix` 1,641、`parse_primary` 1,482、`build_main` 1,261、`lw_one_stmt` 994、`parse_stmt` 854）已经不在当前 top 里；`parse_postfix` 当前约 134 行，说明拆分确实生效。

## 8. 判断与建议

### 8.1 成功的地方

- **单函数超大已基本解决**：>500 清零，最大体从 1,641 降到 396；
- `Lower` 从 6,666 行拆成 `Lower`/`LowerStmt`/`LowerExpr`/`LowerTypes` 等单元，旧 `lw_one_stmt`/`lw_expr_body` 的超大函数消失；
- `Pkg` 从 5,673 行拆成 `Pkg`/`PkgInstall`/`PkgGit`/`PkgLock`/`PkgStore` 等，包管理职责开始分离；
- `EmitExpr` 的旧 `em_expr_mcall` 585 行已不再是超大函数，表达式发射被拆进 `EmitWriters` 的小函数族。

### 8.2 还不能说“完成”的地方

- **文件数变多、总行数变多**：107,499 行比旧基线增加 21,914 行；这是拆分接口/import/包装的成本，不一定是坏事，但不能用“文件数”证明重构收敛；
- **`EmitWriters` 7,682 行、172 个函数**：这是一簇小函数，最大函数 205 行；继续按文件切分不一定减少单函数复杂度，反而可能增加跨单元调用；
- **`PkgInstall::pkgo_fetch_git` 396 行/120 分支**：当前唯一接近 400 行的函数，也是 Pkg 相关的热点；这比“文件 1,627 行”更值得下一轮处理；
- **`Expr` 仍有 `parse_qual_path` 337、`pf_member_call` 317、`template_expand` 248、`parse_unary` 222**：表达式解析仍是主要方法体集中区；
- **`Parser` 仍有 6,687 行、94 个函数、7 个 >200 的 parse 方法**：`parse_impl`、`parse_impl_inst`、`parse_func`、`parse_record_def`、`parse_typedef`、`parse_enum_def`、`top_decl` 构成下一批候选；
- **`RuntimeAmalgam::tr_trim_core` 275 行/137 分支**、`TBuilder::tb_expr/tb_stmt` 245/239 行：运行时文本和 TIR 构建仍有长流程。

### 8.3 建议的下一轮目标

不建议再按“所有文件 ≤1,000 行”推进；建议把目标改成：

1. **硬上限：单函数体 ≤300 行**；当前只有 3 个超标，先把它们压到 ≤300；
2. **软目标：单函数体 ≤200 行**；当前 44 个，按“分支数 × 调用频率”排序；
3. **文件 >2,000 行只做职责拆分**，优先那些“函数数很多但最大函数不大”的簇（`EmitWriters`、`Symbols`、`ParseSupport`）要谨慎，避免为行数制造跨单元调用；
4. **优先顺序**：
   - `PkgInstall::pkgo_fetch_git`（396/120）→ 先拆 git 获取流程；
   - `Expr::parse_qual_path`、`pf_member_call`（337/317）→ 限定路径/成员调用；
   - `RuntimeAmalgam::tr_trim_core`（275/137）→ 运行时文本裁剪；
   - `Stmt::stmt_ps_return`、`Parser` 的 7 个 parse 方法、`TBuilder::tb_expr/tb_stmt`；
5. **保留文件大小告警但不要硬切**：文件 >1,000 行只作为 review 信号；拆分判据应是“职责边界 + 单函数体 + 跨单元状态成本”。

## 9. 一句话结论

**这轮重构把“超大函数”从 13 个 >500 行降到 0 个，最大函数从 1,641 行降到 396 行，是实质进步；但“超大文件”仍未收敛：31 个 >1,000 行、15 个 >2,000 行，`EmitWriters` 甚至从 6,303 行涨到 7,682 行。下一轮不应继续追文件行数，而应先把 3 个 >300 行函数压下去，并把 44 个 >200 行函数按分支/职责逐个拆。**
