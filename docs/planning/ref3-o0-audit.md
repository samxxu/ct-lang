# REF-3 O0-a · 重扫基线审计

| 项 | 值 |
| --- | --- |
| 编号 | `REF-3` O0-a（不占 phase、不 bump、不打 tag） |
| 日期 | 2026-12-08 |
| 基线 | 工作树 HEAD `29419e5c0`（`baa17657c` = v1.3.7 发布提交 + 1 个 O0 排期提交） |
| 性质 | **只读审计**：只运行扫描命令、记录计数与 `file:line`，不改源码、不改版本 |
| 依据 | [REF-3 计划](ref3-oo-unitization.md) · [OO 单元评审 2026-12-07](../reviews/2026-12-07-oo-unit-decomposition-review.md) · [SH-137](../../issues/selfhost/sh137-oo-unitization.md) |
| 结论 | 600 行 `trait`/`impl` 清单 **8 条**；自由函数 2,530 / 方法 365；`g_*` 112 处（109 名）；import cycle 0；空壳 75 |

## 0 结论

| # | 项 | 计数 | 判据 | 结论 |
| --- | --- | ---: | --- | --- |
| R1 | `selfhost/ct-ast` 单元数 / 总行数 | 125 / 107,630 | `find` + `wc -l` | 基线 |
| R1 | 文件 `>1000` 行 | **31** | `awk '$1>1000'` | 与 2026-12-07 评审一致 |
| R1 | 文件 `>2000` 行 | **15** | `awk '$1>2000'` | 与评审一致；SH-137 的 32/16 已过期 |
| R2 | 单块 `trait`/`impl` `>600` 行 | **8** | 块跨度扫描（见 §2） | 最大 `ParseOps` 2,285 行 |
| R2 | 单块 `trait`/`impl` 最大值 | 2,285 | 同上 | 全部在 `grammar`；`emit` 无超限 impl |
| R3 | 自由函数 / `impl` 方法 | **2,530 / 365** | `p85_inventory.py doc` | 自由函数占 87.4% |
| R3 | 最大自由函数家族 | `lw_` 224 | 按首个 `_` 前缀归族 | 其次 `ps_` 127、`emit_` 107 |
| R4 | 文件级 `g_*` 声明 | **112 处 / 109 名** | 扫描器 globals | 72 单例、17 标志、9 句柄、14 表 |
| R5 | import cycle | **0** | Tarjan SCC | 981 条 import 边 |
| 补充 | 空壳 `pub struct X { int unused; }` | **75** | 多行块匹配 | 含 `PkgInstall` |
| 补充 | 自由函数体 `>200` / `>300` 行 | **28 / 2** | 函数体扫描 | 最大 `pkgo_fetch_git` 396 行 |

**对 O0-c 的一句话**：文件级计数没有继续恶化，但“600 行 trait”只覆盖有 `impl` 的对象；2,530 个自由函数、112 处 `g_*` 和 75 个空壳是行数规则抓不到的那部分结构债。

## 1 方法（可复现命令）

以下命令均在仓库根执行，只读。`R2/R4` 复用仓库内 `tools/p85_inventory.py` 的解析函数（该工具同时被 gate 8 使用），不引入新脚本。

```console
# R1：文件规模（把 >1000 换成 >2000 即第二项）
for f in $(find selfhost/ct-ast -name '*.ct'); do wc -l "$f"; done \
  | awk '$1>1000' | sort -rn

# R3：自由函数 / 方法总数（第 5、6 列），以及逐单元明细
python3 tools/p85_inventory.py --root . doc \
  | awk -F'|' '/^\| selfhost/ {gsub(/ /,"",$5);gsub(/ /,"",$6);f+=$5;m+=$6} END{print f, m}'
python3 tools/p85_inventory.py --root . doc | head -3

# R5：import 边数与环
python3 tools/p85_inventory.py --root . doc | tail -1
```

`p85_inventory.py doc` 首行按 `lines` 计 107,632，与 `wc -l` 的 107,630 差 2（两个文件末行无换行）；R1 表统一用 `wc -l`，其余计数不受影响。

`R2` 的块跨度与 `R4` 的 `g_*` 清单用同一段只读 Python（读取 `tools/p85_inventory.py` 的 `blank`/`match_braces`/`brace_info`）：

```console
python3 - <<'PY'
import importlib.util, re
spec = importlib.util.spec_from_file_location("inv", "tools/p85_inventory.py")
inv = importlib.util.module_from_spec(spec); spec.loader.exec_module(inv)
for u in inv.scan("."):
    src = open(u["path"], encoding="utf-8").read()
    code = inv.blank(src); pairs = inv.match_braces(code); depth, _ = inv.brace_info(code)
    for br in sorted(pairs):
        if depth[br] != 0: continue
        head = inv.split_header(code, br)
        m = re.match(r"impl\s+(?:(\w+)\s+for\s+)?(\w+)", head)
        if m:
            n = inv.line_of(src, pairs[br]) - inv.line_of(src, br) + 1
            if n > 600:
                print(n, u["path"], inv.line_of(src, br), m.group(2), m.group(1) or "-")
    for g in u["globals"]:
        if g["name"].startswith("g_"):
            print("G", "%s:%d" % (u["path"], g["line"]), g["name"])
PY
```


### 1.1 `>1000` 行文件（31 个；● 同时 `>2000`）

| # | 文件 | 行数 | ● |
| ---: | --- | ---: | :---: |
| 1 | `selfhost/ct-ast/emit/EmitWriters.h.ct` | 7682 | ● |
| 2 | `selfhost/ct-ast/grammar/Expr.h.ct` | 7309 | ● |
| 3 | `selfhost/ct-ast/grammar/Parser.h.ct` | 6686 | ● |
| 4 | `selfhost/ct-ast/symbols/Symbols.type.ct` | 4996 | ● |
| 5 | `selfhost/ct-ast/build/Module.h.ct` | 4050 | ● |
| 6 | `selfhost/ct-ast/grammar/Stmt.h.ct` | 3964 | ● |
| 7 | `selfhost/ct-ast/tir/TBuilder.type.ct` | 2883 | ● |
| 8 | `selfhost/ct-ast/build/RuntimeAmalgam.h.ct` | 2536 | ● |
| 9 | `selfhost/ct-ast/emit/LirPrint.type.ct` | 2477 | ● |
| 10 | `selfhost/ct-ast/grammar/StmtMatch.type.ct` | 2392 | ● |
| 11 | `selfhost/ct-ast/emit/EmitEntry.h.ct` | 2377 | ● |
| 12 | `selfhost/ct-ast/emit/ShellWriter.type.ct` | 2366 | ● |
| 13 | `selfhost/ct-ast/grammar/ParseSupport.h.ct` | 2235 | ● |
| 14 | `selfhost/ct-ast/emit/EmitDecl.h.ct` | 2231 | ● |
| 15 | `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct` | 2014 | ● |
| 16 | `selfhost/ct-ast/lir/LowerStmt.type.ct` | 1681 |  |
| 17 | `selfhost/ct-ast/emit/Emitter.h.ct` | 1654 |  |
| 18 | `selfhost/ct-ast/lir/LowerExpr.type.ct` | 1641 |  |
| 19 | `selfhost/ct-ast/pkg/PkgInstall.type.ct` | 1620 |  |
| 20 | `selfhost/ct-ast/cli/Driver.h.ct` | 1469 |  |
| 21 | `selfhost/ct-ast/grammar/ExprTypeParse.type.ct` | 1387 |  |
| 22 | `selfhost/ct-ast/pkg/Pkg.h.ct` | 1297 |  |
| 23 | `selfhost/ct-ast/grammar/ExprStaticType.type.ct` | 1278 |  |
| 24 | `selfhost/ct-ast/diag/Diag.h.ct` | 1263 |  |
| 25 | `selfhost/ct-ast/lir/LowerTypes.type.ct` | 1259 |  |
| 26 | `selfhost/ct-ast/semantics/TypeInfer.type.ct` | 1258 |  |
| 27 | `selfhost/ct-ast/lir/Lower.h.ct` | 1243 |  |
| 28 | `selfhost/ct-ast/grammar/ExprTypes.h.ct` | 1202 |  |
| 29 | `selfhost/ct-ast/grammar/MapBuild.h.ct` | 1189 |  |
| 30 | `selfhost/ct-ast/lir/LModule.type.ct` | 1106 |  |
| 31 | `selfhost/ct-ast/tir/TModule.type.ct` | 1056 |  |

> 计数口径：`R2` 数的是**单个 `impl` 块的跨度**（块内方法数另列）；`R4` 的 `g_*` 是文件级变量（含 `g_*_template` 与常量表），不是函数名。`R3` 的“自由函数”= 顶层 `brace` 且不在 `impl` 内的函数，与 `tools/p85_inventory.py:find_functions` 的 `kind=="free"` 同口径。

## 2 R2 · 600 行 `trait`/`impl` 完整清单（8 条）

| # | 文件:起-止 | 块 | 行 | 方法数 | 候选处置（O0-c 未签） |
| ---: | --- | --- | ---: | ---: | --- |
| 1 | `selfhost/ct-ast/grammar/Parser.h.ct:3679-5963` | `impl ParseOps for Parser` | 2,285 | 13 | 拆 `ct_ParseUnit`/`ct_ParseImpl`/`ct_ParseAttr` 子对象；高耦合，排 Parser 批次 |
| 2 | `selfhost/ct-ast/grammar/Expr.h.ct:2143-3772` | `impl ExprOps for Expr` | 1,630 | 12 | 拆后缀/调用/二元/模板子对象；高耦合，排 Expr 批次 |
| 3 | `selfhost/ct-ast/grammar/Stmt.h.ct:1933-3296` | `impl StmtOps for Stmt` | 1,364 | 12 | 拆 block/control/decl 子对象；排 Stmt 批次 |
| 4 | `selfhost/ct-ast/grammar/StmtMatch.type.ct:1364-2391` | `impl StmtMatch for ct_StmtMatch` | 1,028 | 11 | 模式匹配与 arm 发射分两个窄接口 |
| 5 | `selfhost/ct-ast/grammar/ExprStaticType.type.ct:492-1277` | `impl ExprStaticType for ct_ExprStaticType` | 786 | 22 | 22 个方法但职责集中：优先拆方法步骤，暂不拆对象 |
| 6 | `selfhost/ct-ast/grammar/ExprInstantiate.type.ct:153-887` | `impl ExprInstantiate for ct_ExprInstantiate` | 735 | 12 | 模板匹配与实例化两步分接口 |
| 7 | `selfhost/ct-ast/grammar/Parser.h.ct:1079-1778` | `impl ParseDeclOps for ct_ParseDecl` | 700 | 10 | 与 #1 同批：声明种类分派收进窄接口 |
| 8 | `selfhost/ct-ast/grammar/MapBuild.h.ct:549-1163` | `impl MapBuildOps for MapBuild` | 615 | 4 | 4 个方法平均 154 行：拆方法步骤，不拆对象 |

补充事实：

- `trait` 声明本身最大 68 行（`ExprCore.h.ct:75-142`），**没有任何 `trait` 声明超过 600 行**；超限全部出现在承载行为的 `impl`。
- 按“文件内 `trait`+`impl` 合计 >600 行”另有一个集合：8 个文件——它把 `Parser.h.ct` 的两块合并成一个文件，并纳入 `symbols/Symbols.type.ct`（3,803 行、87 个块，单块都 <600）。所以按块是 **8 块 / 7 个文件**，按文件是 **8 个文件**；两种口径不能混用，本表用按块口径。
- 8 块全部在 `grammar`；`emit`/`symbols`/`build` 的债是自由函数，不是宽 `impl`。这直接影响 `free_fn_check` 的必要性（§4）。

## 3 R3 · 自由函数家族（前 18 族）

总数 2,530；其中 `pub` 906、`static` 907、无修饰 717。方法只有 365，自由函数是方法的 6.9 倍。

| 家族 | 数量 | 文件数 | 代表 `file:line` |
| --- | ---: | ---: | --- |
| `ct_` | 293 | 27 | `selfhost/ct-ast/build/Module.h.ct:311` |
| `lw_` | 224 | 7 | `selfhost/ct-ast/emit/LirPrint.type.ct:267` |
| `ps_` | 127 | 1 | `selfhost/ct-ast/grammar/ParseSupport.h.ct:214` |
| `emit_` | 107 | 9 | `selfhost/ct-ast/build/EmitBoundary.type.ct:40` |
| `sb_` | 100 | 5 | `selfhost/ct-ast/emit/EmitDecl.h.ct:2077` |
| `parse_` | 89 | 6 | `selfhost/ct-ast/grammar/ExprAdtCtor.h.ct:122` |
| `em_` | 87 | 2 | `selfhost/ct-ast/emit/EmitDecl.h.ct:1249` |
| `tb_` | 58 | 1 | `selfhost/ct-ast/tir/TBuilder.type.ct:373` |
| `lmod_` | 56 | 1 | `selfhost/ct-ast/lir/LModule.type.ct:395` |
| `ts_` | 52 | 1 | `selfhost/ct-ast/lex/TokenStream.type.ct:173` |
| `sem_` | 47 | 1 | `selfhost/ct-ast/semantics/ParseEntry.h.ct:36` |
| `pkgo_` | 44 | 6 | `selfhost/ct-ast/pkg/PkgGit.type.ct:38` |
| `tmod_` | 44 | 1 | `selfhost/ct-ast/tir/TModule.type.ct:390` |
| `module_` | 42 | 1 | `selfhost/ct-ast/build/Module.h.ct:252` |
| `sym_` | 42 | 1 | `selfhost/ct-ast/symbols/Symbols.type.ct:1554` |
| `tc_` | 40 | 3 | `selfhost/ct-ast/semantics/TypeCheck.type.ct:83` |
| `diag_` | 38 | 1 | `selfhost/ct-ast/diag/Diag.h.ct:107` |
| `pkg_` | 31 | 6 | `selfhost/ct-ast/pkg/Pkg.h.ct:209` |

长尾：其余 188 个前缀各自 ≤20 个函数；`ct_` 前缀里混有 C ABI/入口与普通 helper，不能整体当一族看，`free_fn_check` 必须按 `ct-free` 类别逐函数判定。

自由函数最多的 8 个单元：

| 单元 | 自由函数 | 行数 |
| --- | ---: | ---: |
| `selfhost/ct-ast/emit/EmitWriters.h.ct` | 180 | 7,682 |
| `selfhost/ct-ast/grammar/ParseSupport.h.ct` | 132 | 2,235 |
| `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct` | 104 | 2,014 |
| `selfhost/ct-ast/grammar/Expr.h.ct` | 103 | 7,309 |
| `selfhost/ct-ast/emit/EmitEntry.h.ct` | 86 | 2,377 |
| `selfhost/ct-ast/grammar/Parser.h.ct` | 76 | 6,686 |
| `selfhost/ct-ast/build/Module.h.ct` | 74 | 4,050 |
| `selfhost/ct-ast/build/RuntimeAmalgam.h.ct` | 73 | 2,536 |

## 4 R4 · `g_*` 文件级全局（112 处声明 / 109 个名字）

| 类别 | 数量 | 说明 | 例子 |
| --- | ---: | --- | --- |
| 单例对象 | 72 | `static struct X g_x;`，对象状态放在文件级 | `ast/Arena.type.ct:294` `g_arena` |
| 标志/计数 | 17 | `static int g_*`，跨调用记忆 | `emit/EmitWriters.h.ct:1580` `g_oc_bypass_node` |
| 句柄/指针 | 9 | 外部对象回指 | `emit/EmitShell.h.ct:117` `g_plan`；`lir/LModule.type.ct:352` `g_plan` |
| 常量表 | 14 | `static const ...` 查表，不是可变状态 | `grammar/StdTable.type.ct:40` `g_std_rows` |

按目录：`grammar` 38、`emit` 17、`semantics` 15、`build` 8、`symbols` 8、`lir` 7，其余 7 个目录共 19。

112 处声明对应 109 个名字：`g_own`、`g_plan`、`g_sem` 各出现两次（不同单元，或一处声明一处定义）。

`g_plan` 同时出现在 `emit/EmitShell.h.ct:117`（`pub` 句柄声明）与 `lir/LModule.type.ct:352`（`static` 定义），SH-137 里“`g_plan` 在 `lir/LModule.type.ct`、不在 `EmitShell`”的说法只对定义成立，对声明不成立；B5 的复发面比该条描述的大。

[112 处 `g_*` 全表](ref3-o0-audit-globals.tsv)：`path`、`line`、`name`、`kind`、`declaration` 五列，按路径排序。

## 5 R5 · import cycle

- 125 个单元、981 条 import 边、**0 个环**（Tarjan SCC + 基本环枚举）。
- 入度最高：`symbols/Symbols.type.ct` 60、`ast/Arena.type.ct` 59、`source/Intern.h.ct` 48、`lex/Lexer.type.ct` 46、`source/Sh.h.ct` 44。
- 结论：B4 的“当前无环”成立，但高入度单元是新对象的天然汇点；O1 的 `Installer`/`GitFetcher`/`InstallPlanner` 必须留在 `PkgInstall` 单元内，不得为它们新增边。

## 6 补充扫描

**空壳对象 75 个**（`pub struct X { int unused; }`，仅 `int unused` 字段）。分布：`grammar` 29、`emit` 11、`semantics` 8、`pkg` 7、`lir` 6、`build` 6，其余 8。`PkgInstall.h.ct:29` 在列。

**函数体超限 28 个 >200 行、2 个 >300 行**（SH-137 的硬上限 300）：

| 函数 | 行数 | 位置 |
| --- | ---: | --- |
| `pkgo_fetch_git` | 396 | `selfhost/ct-ast/pkg/PkgInstall.type.ct:47` |
| `pf_member_call` | 317 | `selfhost/ct-ast/grammar/Expr.h.ct:6033` |
| `tr_trim_core` | 275 | `selfhost/ct-ast/build/RuntimeAmalgam.h.ct:2006` |
| `stmt_ps_return` | 249 | `selfhost/ct-ast/grammar/Stmt.h.ct:3428` |
| `pp_call` | 247 | `selfhost/ct-ast/grammar/Expr.h.ct:4855` |
| `ptr_method` | 245 | `selfhost/ct-ast/grammar/Parser.h.ct:635` |

2026-12-07 评审说“当前 3 个 >300、44 个 >200”；本次重扫为 **2 / 28**，说明函数体削减仍在推进，但 `pkgo_fetch_git` 仍是最大的单个自由函数，也是 O1 的直接对象。

## 7 对 O0-c 的输入（不签字）

| # | 发现 | 对 O0-c 的问题 |
| ---: | --- | --- |
| F1 | 8 条 600 行 impl 全在 `grammar`；`MapBuild` 是“方法大”不是“接口宽” | 8 条是否全部入门禁，还是只把 #1–#4 列强信号、#8 转函数体规则 |
| F2 | 2,530 自由函数、365 方法；`free_fn_check` 的例外表必须能覆盖纯函数/工厂/FFI/入口/测试五类 | 例外表的判定哪些机检、哪些留人检 |
| F3 | 75 个空壳；其中 `StdTable`/`DiagRegistry`/`SourceScan` 等是静态表命名空间 | 空壳是否按 `no-state` 理由一次性登记，还是逐个 O0-c 裁 |
| F4 | 112 处 `g_*`（109 名），72 个是可变态单例；`g_plan` 双位置 | B5 是否升级为“禁止新增文件级可变态”，静态表除外 |
| F5 | 0 import cycle、981 边、Symbols 入度 60 | O1 是否强制“不新增单元/不新增边” |
| F6 | 函数体 2 个 >300，`pkgo_fetch_git` 396 | O1 是否把“`fetch` 拆到 ≤120 行/步”写进验收 |

O0-a 不签 O0-c、不启 O1、不 bump、不打 tag；本文件只提供计数与位置。

## 8 边界

- 没有改 `selfhost/**`、版本号、tag、`ct.pkg`；
- 没有新增门禁脚本（`free_fn_check` 只是 O0-b 的规格，见[设计](ref3-o0-b-pkginstall-design.md)）；
- 扫描口径以本文件 §1 的命令为准，后续重扫必须贴同一命令的原始输出。
