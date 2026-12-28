# battle/sh209-dg09-scope 反对书（REV）

| 项 | 值 |
| --- | --- |
| 基线 HEAD | `3e6d11b8b`（`git rev-parse --short HEAD`） |
| 环境 | macOS / Apple clang；`python3` 3.x（系统）；只读工作树 |
| 席位 | opposition = REV |
| 本席写入 | 仅 `battle/sh209-dg09-scope/counter.md` 与 `battle/sh209-dg09-scope/tools/scope_census.py`（只读取证脚本，不改源码） |
| 立场 | **反对 A 的无条件形式**（尤其是卡面「真余量 5 个文件」这一定量口径）；主张 **B**，退而接受 **C 的条件形式** |

> 授权口径：`seats/opposition.md` 写「只负责证伪，不负责提出替代方案；替代方案按 §7.10 另出」。本任务书
> 明确要求「反对 A、主张 B 或 C」，故本席按任务书的更高约束执行：B/C 作为**证伪后的归属建议**，不视为
> 本席自立的替代方案；若裁判认为越权，只需采信 §0–§4 的证伪部分即可，C 的条款可整体交由 §7.10 重出。

---

## 0 一句话结论

方案 A（采纳 (a)/(b) 二分，DG-09 只收 (a)）**在争点上有一部分事实是对的**——struct 单例确实不是「零字段 `Ns` 藏
状态」那一类；但 A 的**可执行形态（本卡目前的卡面口径）把 (a) 的规模说小了 10 倍且分类有误**：按 A 自己宣称的
脚本口径复跑（J-1 指定的口径，非本席自造），HEAD 上有 **50 个文件 / 131 个文件作用域非 `const` `g_*` 定义**，
其中 (a) 不是卡面说的「5 个文件里那 4 个名字」，而是 **8 个文件 / 21 个定义**，且卡面这 5 个文件恰好
**漏掉了价值形态最密集的那个文件**（`grammar/ParseUnit.h.ct` 的 5 个 `g_pe_*` 裸指针等 9 个值形态定义）。所以 A 的**结论方向**可以
保留，A 的**量化基线不可采**；同时 A 把「单例存储」整体判为「不算藏状态」也**过头了**：`g_stmt_control` 一类
`Ns::host()` 返回的可写记录，其可变字段正是 `StmtControlNs` 的方法所改写的，`ns_behavior=0` 对它同样隐形。
本席主张 **B（DG-09 验收口径覆盖全部文件级可变状态）**，并认可一个比 A 温和得多的 **C** 作为等价出口：
(a) 全部收完是 DG-09 的**退出条件**，(b) 按「谁拥有可变字段」分档清零，而不是「不按本条清零」。

---

## 1 E1 — 可复制的命令与原始输出

### E1-1 分类统计（J-1 指定的口径：去注释后文件作用域、非 `const` 的数据定义）

脚本落在 `battle/sh209-dg09-scope/tools/scope_census.py`（只读；`--csv` 出逐条明细）。它做两件事：先把
`.ct` 源的注释与字符串体替换成空格（保留换行，逻辑与 `tools/check-naming.py` 的 `clean()` 同形），再在
**花括号深度 0** 处匹配 `^(pub )?static (?!const\b)<type> g_<name> [= …];`，最后按类型分档：
`a-ptr`（裸指针，含 `struct X *`）/ `a-scalar`（内建标量）/ `b-struct`（`struct X` 值形态单例）。

```bash
$ cd /Users/samxx/dsh-ws/ct-lang
$ python3 battle/sh209-dg09-scope/tools/scope_census.py
```

原始输出（未改写、未摘要，仅省略文件清单中段的重复行，用 `…` 标出并在 E1-2 给全量 CSV）：

```
HEAD 3e6d11b8b
total file-scope non-const g_* definitions: 131
  a-ptr: 14
  a-scalar: 7
  b-struct: 110
files with >=1: 50
files containing value-shape (a) state: 8
files whose every definition is singleton storage (b only): 42
files with no struct singleton (pure value shape): 5

-- files with >=1 (count, path) --
  1	selfhost/ct-ast/ast/Arena.type.ct
  1	selfhost/ct-ast/build/Cache.type.ct
  1	selfhost/ct-ast/build/EmitBoundary.type.ct
  11	selfhost/ct-ast/build/Module.h.ct
  1	selfhost/ct-ast/build/UnitGraph.type.ct
  1	selfhost/ct-ast/cli/Driver.h.ct
  1	selfhost/ct-ast/diag/Diag.h.ct
  21	selfhost/ct-ast/emit/EmitWriters.h.ct
  2	selfhost/ct-ast/emit/Emitter.h.ct
  7	selfhost/ct-ast/grammar/Expr.h.ct
  1	selfhost/ct-ast/grammar/ExprAdtCtor.h.ct
  1	selfhost/ct-ast/grammar/ExprCallCheck.type.ct
  1	selfhost/ct-ast/grammar/ExprClosure.type.ct
  1	selfhost/ct-ast/grammar/ExprInstantiate.type.ct
  1	selfhost/ct-ast/grammar/ExprOptional.type.ct
  1	selfhost/ct-ast/grammar/ExprStaticType.type.ct
  1	selfhost/ct-ast/grammar/ExprSubscript.type.ct
  1	selfhost/ct-ast/grammar/ExprTypeParse.type.ct
  2	selfhost/ct-ast/grammar/ExprTypes.h.ct
  2	selfhost/ct-ast/grammar/ParseSupport.h.ct
  10	selfhost/ct-ast/grammar/ParseUnit.h.ct
  6	selfhost/ct-ast/grammar/Parser.h.ct
  5	selfhost/ct-ast/grammar/Stmt.h.ct
  1	selfhost/ct-ast/grammar/StmtControl.type.ct
  1	selfhost/ct-ast/grammar/StmtDefer.type.ct
  1	selfhost/ct-ast/grammar/StmtLoop.type.ct
  2	selfhost/ct-ast/grammar/StmtMatch.type.ct
  1	selfhost/ct-ast/grammar/StmtSwitch.type.ct
  1	selfhost/ct-ast/grammar/StmtUninit.type.ct
  1	selfhost/ct-ast/grammar/TypeChk.type.ct
  1	selfhost/ct-ast/lex/Lexer.type.ct
  1	selfhost/ct-ast/lir/CleanupPlanner.type.ct
  1	selfhost/ct-ast/lir/LModule.type.ct
  2	selfhost/ct-ast/lir/LirExpect.type.ct
  3	selfhost/ct-ast/lir/Lower.h.ct
  1	selfhost/ct-ast/lir/LowerStmt.type.ct
  2	selfhost/ct-ast/pkg/PkgStore.type.ct
  2	selfhost/ct-ast/semantics/CheckEntry.type.ct
  1	selfhost/ct-ast/semantics/Memory.type.ct
  2	selfhost/ct-ast/semantics/OwnershipPlanner.type.ct
  6	selfhost/ct-ast/semantics/ParseEntry.h.ct
  1	selfhost/ct-ast/semantics/TraitSlot.type.ct
  1	selfhost/ct-ast/semantics/TypeCheck.type.ct
  1	selfhost/ct-ast/semantics/TypeInfer.type.ct
  1	selfhost/ct-ast/semantics/TypeInitRewrite.type.ct
  5	selfhost/ct-ast/source/Intern.h.ct
  8	selfhost/ct-ast/symbols/Symbols.type.ct
  2	selfhost/ct-ast/tir/TBuilder.type.ct
  1	selfhost/ct-ast/tir/TModule.type.ct
  1	selfhost/ct-ast/tir/Verifier.type.ct

-- value-shape (a) definitions --
  selfhost/ct-ast/diag/Diag.h.ct:34	int g_deny_deprecated
  selfhost/ct-ast/emit/Emitter.h.ct:224	int * g_slice_used
  selfhost/ct-ast/grammar/ParseSupport.h.ct:232	struct PsSem * g_sem
  selfhost/ct-ast/grammar/ParseUnit.h.ct:77	struct Arena * g_pe_arena
  selfhost/ct-ast/grammar/ParseUnit.h.ct:78	struct Lexer * g_pe_lex
  selfhost/ct-ast/grammar/ParseUnit.h.ct:80	struct Parser * g_pe_parse
  selfhost/ct-ast/grammar/ParseUnit.h.ct:81	struct ParseSupport * g_pe_sup
  selfhost/ct-ast/grammar/ParseUnit.h.ct:82	struct Symbols * g_pe_sym
  selfhost/ct-ast/grammar/ParseUnit.h.ct:83	int g_pe_inited
  selfhost/ct-ast/grammar/ParseUnit.h.ct:94	int g_ct_ncname
  selfhost/ct-ast/grammar/ParseUnit.h.ct:95	char * g_ct_cname_buf
  selfhost/ct-ast/grammar/ParseUnit.h.ct:96	int g_ct_cname_len
  selfhost/ct-ast/grammar/TypeChk.type.ct:72	struct ChkHost * g_chk
  selfhost/ct-ast/semantics/CheckEntry.type.ct:64	struct TypeCheck * g_ce_ty
  selfhost/ct-ast/semantics/CheckEntry.type.ct:65	struct Memory * g_ce_mem
  selfhost/ct-ast/semantics/TraitSlot.type.ct:31	struct Symbols * g_trait_slot_sym
  selfhost/ct-ast/source/Intern.h.ct:63	int g_ct_dir_ncname
  selfhost/ct-ast/source/Intern.h.ct:100	char ** g_iset
  selfhost/ct-ast/source/Intern.h.ct:101	int * g_ilen
  selfhost/ct-ast/source/Intern.h.ct:102	int g_icap
  selfhost/ct-ast/source/Intern.h.ct:103	int g_icount
```

> 注：`struct UnitCNameRow g_ct_cnames[CT_CNAME_MAX]`（`ParseUnit.h.ct:93`）与 `static const struct StdRow g_std_rows[]`
> （`grammar/StdTable.type.ct:40`）因数组下标使 `\b` 边界匹配失败，未计入 131；前者若计入，(a) 为 22 个定义。
> 这是**本席脚本的口径误差**，方向是**低估**，不影响下文「卡面 5 个文件低估」的结论。

### E1-2 与卡面「5 个文件」口径逐条对账

```bash
$ cd /Users/samxx/dsh-ws/ct-lang
$ python3 battle/sh209-dg09-scope/tools/scope_census.py --csv | grep -E "Diag.h|EmitWriters|Intern.h|ParseUnit.h|ParseSupport.h|TypeChk"; echo "EXIT=$?"
```

原始输出（`rc=0`，40 行全列）：

```
selfhost/ct-ast/diag/Diag.h.ct,34,int,g_deny_deprecated,,a-scalar
selfhost/ct-ast/emit/EmitWriters.h.ct,517,struct EmitSlices,g_slices,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,518,struct EmitHoist,g_hoist,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,519,struct EmitCond,g_cond,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,520,struct EmitInit,g_init,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,521,struct EmitExpr,g_expr,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,522,struct EmitArgTemp,g_argtemp,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,523,struct EmitInline,g_inl,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,524,struct EmitExprKind,g_exprkind,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,525,struct EmitCall,g_call,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,526,struct EmitCallTail,g_calltail,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,527,struct EmitTry,g_try,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,528,struct EmitStmtDecl,g_stmtdecl,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,529,struct EmitFunc,g_func,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,530,struct EmitControl,g_control,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,531,struct EmitStmtMisc,g_misc,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,532,struct EmitMatch,g_match,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,533,struct EmitRecipe,g_recipe,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,534,struct EmitClosureHost,g_closure,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,535,struct EmitNode,g_node,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,536,struct EmitSupport,g_support,,b-struct
selfhost/ct-ast/emit/EmitWriters.h.ct,539,struct OwnHost,g_own_host,,b-struct
selfhost/ct-ast/grammar/ParseSupport.h.ct,232,struct PsSem *,g_sem,,a-ptr
selfhost/ct-ast/grammar/ParseSupport.h.ct,234,struct ParseSupport,g_support,,b-struct
selfhost/ct-ast/grammar/ParseUnit.h.ct,77,struct Arena *,g_pe_arena,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,78,struct Lexer *,g_pe_lex,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,79,struct TokenStream,g_pe_stream,,b-struct
selfhost/ct-ast/grammar/ParseUnit.h.ct,80,struct Parser *,g_pe_parse,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,81,struct ParseSupport *,g_pe_sup,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,82,struct Symbols *,g_pe_sym,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,83,int,g_pe_inited,,a-scalar
selfhost/ct-ast/grammar/ParseUnit.h.ct,94,int,g_ct_ncname,,a-scalar
selfhost/ct-ast/grammar/ParseUnit.h.ct,95,char *,g_ct_cname_buf,,a-ptr
selfhost/ct-ast/grammar/ParseUnit.h.ct,96,int,g_ct_cname_len,,a-scalar
selfhost/ct-ast/grammar/TypeChk.type.ct,72,struct ChkHost *,g_chk,,a-ptr
selfhost/ct-ast/source/Intern.h.ct,63,int,g_ct_dir_ncname,,a-scalar
selfhost/ct-ast/source/Intern.h.ct,100,char **,g_iset,,a-ptr
selfhost/ct-ast/source/Intern.h.ct,101,int *,g_ilen,,a-ptr
selfhost/ct-ast/source/Intern.h.ct,102,int,g_icap,,a-scalar
selfhost/ct-ast/source/Intern.h.ct,103,int,g_icount,,a-scalar
EXIT=0
```

按此输出：`EmitWriters.h.ct` 共 **21** 条（20 个 `Emit*` 切片 + `g_own_host`），全部 `b-struct`；
`ParseUnit.h.ct` 共 **10** 条，其中 **9 条 (a)**（5 个 `g_pe_*` 裸指针 + `g_ct_cname_buf` + 3 个标量
`g_pe_inited`/`g_ct_ncname`/`g_ct_cname_len`），`g_pe_stream` 为唯一 `b-struct`；
`ParseSupport.h.ct`/`TypeChk.type.ct` 各含 1 个 (a) 裸指针。**8 个含 (a) 的文件 = {`diag/Diag.h.ct`(1)、
`emit/Emitter.h.ct`(1)、`grammar/ParseSupport.h.ct`(1)、`grammar/ParseUnit.h.ct`(9)、`grammar/TypeChk.type.ct`(1)、
`semantics/CheckEntry.type.ct`(2)、`semantics/TraitSlot.type.ct`(1)、`source/Intern.h.ct`(5)}，合计 21。**

**对账结论**：

| 卡面（SH-209 §「DG-09 余量收口口径」） | 实测（本席复跑） | 差异 |
| --- | --- | --- |
| 「仍持有文件级可变 `g_*` 的文件仅 **5 个**」 | 按同一口径 **50 个文件 / 131 个定义** | 低估 **10 倍** |
| 5 文件列举中无 `ParseUnit.h.ct` 的 `g_pe_*` | `ParseUnit.h.ct` 有 **10 个**定义，其中 **9 个是 (a)**（5 个 `g_pe_*` 裸指针 + `g_ct_cname_buf` + 3 个标量） | 漏掉 (a) 最密集的文件 |
| 5 文件列举含 `emit/Emitter.h.ct` 的 `g_slice_used` | 该文件还有 `static struct Emitter g_emit`（`b-struct`） | A 已把它划进 (b)，不矛盾，但文件级计数被拆成两套 |
| 「零字段 `*Ns` 现为 **88** 个」 | `docs/design/oo-type-spec.tsv` 中 `*Ns` 目标 **223** 行，`ns_behavior!=0` 为 **0** | 数量口径互不相容，且 `ns_behavior` 在这 223 行上**恒 0** |

`ns_behavior` 恒 0 的原始输出：

```bash
$ awk -F'\t' 'NR>1{print $7}' docs/design/oo-type-spec.tsv | sort | uniq -c
     24 host-instance
     11 keep-factory
    100 keep-instance
    248 keep-row
      3 keep-static-helper
      1 keep-static-shared
     36 merge-host-facade
      2 merge-into-instance
      3 merge-into-owner
      4 move-state-static
     74 pure-namespace
      6 reclassify-row
      1 rename
     35 singleton-instance
      1 split-companion
      1 static-to-instance-or-pure
      4 drop-phantom-row
      1 delete
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/ ' docs/design/oo-type-spec.tsv | wc -l
223
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/ && $7!="pure-namespace" && $7!="keep-static-shared" && $7!="deleted" {c++} END{print c+0}' docs/design/oo-type-spec.tsv
0
```

即 `tools/check-naming.py` 的 N6 规则（`tools/check-naming.py:206-209`：`target.endswith("Ns") and action not in
PURE_ACTIONS` → 计 `ns_behavior`）在本树**全部 223 个 `*Ns` 行上为 0**——它不是「前五片把它压下去了」，而是
**台账里每个 `*Ns` 都被标成了 `pure-namespace`**，包括下面 E2-2 那个 `host()` 直接返回可写单例的
`StmtControlNs`。A 若把「`ns_behavior=0` 已满足」当作退出条件，**这个条件在 HEAD 上恒真，不可证伪**。

---

## 2 E2 — `file:line` 锚点（含至少 1 条不利于己方）

### E2-1（支持本席：单例存储确实不是「零字段 Ns 藏状态」）

```
selfhost/ct-ast/grammar/Parser.h.ct:502
static struct Parser g_parse;
```
```bash
$ grep -rn "\bg_parse\b" --include=*.ct selfhost/ct-ast | wc -l
49
$ grep -rln "\bg_parse\b" --include=*.ct selfhost/ct-ast
selfhost/ct-ast/grammar/ExprCore.type.ct
selfhost/ct-ast/grammar/Parser.h.ct
selfhost/ct-ast/semantics/ParseEntry.h.ct
```
`g_parse` 在 `ExprCore.type.ct` 只出现在注释里（`:595`），在 `ParseEntry.h.ct` 只出现在注释里（`:15`），
**48/49 处都在 `Parser.h.ct` 本文件内**。同一形态见 `emit/Emitter.h.ct:1478` 的 `static struct Emitter g_emit`
（70 处引用、**1 个文件**）与 `build/Module.h.ct:1314` 的 `static struct Module g_module`（19 处引用、**1 个文件**）。
**这支持 A**：单例存储的可变字段已被类型拥有、访问已被 `->` 命名空间化，`g_*` 只剩那一个实例；把它连同
「藏状态」一起清算，确实是把 DG-09 的指控放大到「凡 file-scope 数据即罪」。

### E2-2（不利于本席、支持 A：但「(b) 不算藏状态」过头了）

A 的二分若按「零字段 `Ns` + `ns_behavior`」来判，会放过这一类：

```
selfhost/ct-ast/grammar/StmtControl.type.ct:120  static struct StmtControlHost g_stmt_control;
selfhost/ct-ast/grammar/StmtControl.type.ct:125  pub struct StmtControlNs {
selfhost/ct-ast/grammar/StmtControl.type.ct:129      pub static struct StmtControlHost *host()
selfhost/ct-ast/grammar/StmtControl.type.ct:131          return &g_stmt_control;
selfhost/ct-ast/grammar/StmtCore.type.ct:239     pub struct StmtControlHost {
selfhost/ct-ast/grammar/StmtCore.type.ct:240         struct Stmt *e;
selfhost/ct-ast/grammar/StmtCore.type.ct:246     int  nlabels;
selfhost/ct-ast/grammar/StmtCore.type.ct:250     Vec<LabelRow> labels;
selfhost/ct-ast/grammar/Stmt.h.ct:4403           g_stmt.slices.control = StmtControlNs::host();
selfhost/ct-ast/grammar/Stmt.h.ct:4404           g_stmt.slices.control->e = &g_stmt;
```

`StmtControlNs` 零字段、`oo-type-spec.tsv` 标 `pure-namespace`、`ns_behavior=0` 全部满足——但它的唯一方法把
一个**可写可变记录** `g_stmt_control`（`StmtControlHost` 持 `e`/`nlabels`/`labels`，其方法改 `nlabels`/`labels`）
的地址交给任意调用方，而该记录本身是 `static` 文件作用域。**「零字段 `Ns`」与「没有文件级可变状态」不是一回事**：
`check-naming.py` 查的是**声明形状**，DG-09 指控的是**状态可达性**。这一形态在树里不是孤例：

```bash
$ grep -rn "return &g_[a-z_]*;" --include=*.ct selfhost/ct-ast | wc -l
39
$ grep -rln "return &g_[a-z_]*;" --include=*.ct selfhost/ct-ast | wc -l
37
```

39 处「`Ns`（或 `get()`）直接回吐文件级单例地址」散布在 37 个文件。A 把这些归为 (b) 并在本卡**排除**，等于把
DG-09 的原始指控（「隐藏的单例伪装成无状态命名空间」）中**最典型的伪装形态**排除在外。

### E2-3（不利于本席：A 的「按文件计数会膨胀」是对的）

```bash
$ git log --oneline -5 --stat -- selfhost/ct-ast
3e6d11b8b sh209(dg09): LirPrint 的 range 游标 → LirPrinter 实例字段（第四片）
 selfhost/ct-ast/emit/LirPrint.type.ct | 11 ++++++++---
276d561bd refactor(sh209): DG-09c AbiPlan - the ABI plan is an instance
 4 files changed, 81 insertions(+), 85 deletions(-)
f99046d83 refactor(sh209): DG-09b Scratch - the run-scoped pool is an instance (A')
 18 files changed, 200 insertions(+), 121 deletions(-)
$ for g in g_emit g_parse g_stmt g_expr; do echo -n "$g refs="; grep -rn "\b$g\b" --include=*.ct selfhost/ct-ast | wc -l | tr -d ' '; echo -n " files="; grep -rl "\b$g\b" --include=*.ct selfhost/ct-ast | wc -l | tr -d ' '; done
g_emit refs=70 files=1
g_parse refs=49 files=3
g_stmt refs=32 files=2
g_expr refs=53 files=2
```

单例存储的引用高度集中（单文件 70 处），而按「文件→片」计数，它是**一块极难切分的巨片**；反观真实 (a)
（`g_slice_used` 等）改动量是「1 文件 8+/3−」。**A 的「按文件计数会失真」这一半是对的**，本席 §5 会承认并吸收。

---

## 3 E3 — 可证伪预测

| # | 预测（若本席成立） | 一次性验证方式 | 证伪条件（若出现即本席不成立） |
| --- | --- | --- | --- |
| P1 | 按 A 自己的口径（去注释、文件作用域、非 `const`），HEAD 上「持有文件级可变 `g_*` 的文件数」为 **50**，不是 5 | `python3 battle/sh209-dg09-scope/tools/scope_census.py` 第 7 行 | 复跑得 5 或 <10 |
| P2 | (a) 定义数 **21**（其中 `ParseUnit.h.ct` 占 9 个，含 5 个 `g_pe_*` 裸指针），且 `grammar/ParseUnit.h.ct` 必在 (a) 文件集中 | 同上脚本 `--csv` 过滤 `a-` | (a) 集不含 `ParseUnit.h.ct` |
| P3 | `ns_behavior` 对全树 `*Ns` 行恒 0，且**不因** DG-09 切片进度而下降 | 对上 E1-2 的 `awk` 在第五片前后各跑一次 | 出现任一 `*Ns` 行 action 变为非 `pure-namespace`/`keep-static-shared` |
| P4 | 若按 A 只收 (a)（21 个定义，8 文件）即宣布 DG-09 清零，则 `grep -rn "return &g_" selfhost/ct-ast` 仍 ≥ 35 | 计数 | 计数 < 5 |
| P5 | 「真余量」若真只有 4 个名字，则 `g_pe_*`/`g_ce_ty`/`g_chk`/`g_ct_dir_ncname` 必为**不可变**或**无写入点**；按名检索应有写入 | `grep -rn "g_ce_ty *=" --include=*.ct selfhost/ct-ast` 等 | 全无写入点（则本席 P2 分类错） |

P3 是 A 最吃亏的一条：**A 的退出条件「`ns_behavior` 全绿」在 HEAD 上恒真**，等于没有退出条件；这正是
question.md J-4 要求「可执行的定量基线与退出判据」所要挡的。

---

## 4 E4 — 代价量化

### E4-1 前五片的实测成本（`git log --stat`，用于给 B 定单位成本）

| 片 | 改动文件 | 行数（+ / −） | 类型 |
| --- | --- | --- | --- |
| 第一片 `StrPool`（`18e0c4103`） | 18 | 198 / 131 | 值→实例 + 台账 + 夹具 |
| 第一片收尾（`5ea1979f0`） | 5 | 39 / 50 | 夹具 |
| 第二片 `Scratch` A′（`f99046d83`） | 18 | 200 / 121 | 值→实例 + 台账 |
| 第三片 `AbiPlan`（`276d561bd`） | 4 | 81 / 85 | 值→实例 |
| 第四片 `LirPrint`（`3e6d11b8b`） | **1** | **8 / 3** | 值→实例 |

**单位成本（按 A 的计数法，即真正属于 (a) 的片）：4–18 个文件、8–200 行；每片配套
`tools/*_instance_check.py`（8.6–11.2 KB）+ `test/ast/p209_*_instance.sh`（80–150 行）+ seed 两段重签 +
p88/census/charstr/libc/DDR 台账。** 前五片没有一片触及 ABI、`--emit-c` 产物集或 runtime。

### E4-2 A 与 B 的代价差

| 项 | A（只收 (a)） | B（全收） | 差 |
| --- | --- | --- | --- |
| 改动定义数 | 21（8 文件） | 131（50 文件） | **+110 定义** |
| 按单位成本折算，片数 | 8 片（按 (a) 文件） | 50 片（按文件，A 的计数法） | **+42 片** |
| 单例存储迁移的特有代价 | 0 | 每个单例：`get()` 形态改写 + `impl` 内 `static` 缺陷（D-116，未修） | **新增阻塞** |
| 门禁影响 | 与前五片同：`check-ast`/`check-seed`/g1/g7/oo-gates/libc/charstr/p88/census/DDR | 同左，**外加**：`EmitWriters.h.ct` 单文件 21 个单例、`Module.h.ct` 11 个的**同片改写** | — |
| 回退步骤 | `git revert <片提交>` + `gen-seed.sh` 重签 + `check-ast` | 同左，但一个单例片回退会牵动 `--emit-c` 的 C 名（`ct_<Type>_*` → 实例方法），需 `oo-cname-abi-baseline` 反向 | **回退粒度变粗** |

**B 的诚实代价**：按 A 的计数法做 B 是 50 片、每片 4–18 文件，量级为**数百行改动 × 49**，且第一块
（`emit/EmitWriters.h.ct` 21 个单例）就撞上 `impl X { static }` 的 ctc 缺陷（D-116 已立项、**未修**），
必须先修 ctc 才能按 A′ 形态推进。**这是本席主张 B 时最重的负担，也是 §5 steepman 必须正面回应的**。

### E4-3 C 的条件形式（本席可接受的折中）的代价

C 若限定为：**(i) (a) 全收为退出条件；(ii) (b) 不以「文件数清零」计，而以「每个文件级单例的可变字段要么
在类型上、要么登记为 `ct-audit: allow H3`」计；(iii) 以 `grep` 可复现的双向计数作基线（本条 E1-1 命令）
+ `ns_behavior` 仅在 action 诚实填写时才有意义**——则增量成本 ≈ 一次真正的审计（约 1 片），
不触碰 ABI、不改 `--emit-c`、不阻塞 D-116。这是本席认为**最省**的出口，但它**不是 A**：A 的第 2 条是
「(b) 登记为独立问题，本卡不按文件计数清零」，而 C 要求 (b) **在本卡内留可执行的退出判据**。

### E4-4 变更面（本席未改任何源码/卡/规范，仅出新文件）

- 新增：`battle/sh209-dg09-scope/counter.md`、`battle/sh209-dg09-scope/tools/scope_census.py`（后者为只读脚本）。
- 未改：`selfhost/**`、`test/**`、`docs/**`、`issues/**`、`tools/**`。
- 回退：删上述两个文件即可，无副作用。

---

## 5 E5 — 对 A 最强论点的 steelman 与回应

**A 的最强论点（引用卡面原文）**：*「(b) 单例存储（`g_emit`/`g_parse`/`g_lir`/`g_arena`/`g_diag`…）：不算
DG-09 的『藏状态』，不按本条清零；若要动另立卡（涉及 `get()` 形态与 ABI）。」*

**Steelman（本席按最强形式重建）**：

1. 评审原文的指控有**具体指向**（`docs/reviews/2026-12-14-selfhost-dogfooding-review.md:155`）：*"declare
   **zero fields** yet directly read/write file-scope `g_*` globals! … invisible to `check-naming.py`'s
   `ns_behavior=0`"*。指控的是「**零字段**」这个**声明形状**造成的**隐形**，不是「有文件作用域变量」本身。
2. 单例存储的文件级 `g_*` 是**该记录自身的名字**，不是「一个无字段的空间去偷别人的状态」。`g_parse` 48/49
   处引用在 `Parser.h.ct` 内部（E2-1），`g_emit` 70/70 在 `Emitter.h.ct` 内部——**没有跨单元偷读**，
   DG-09 与 DG-10（未声明跨单元依赖）在这里都不成立。
3. 迁移单例的成本与收益严重不对称：`g_emit` 单文件 70 处、21 个单例挤在 `EmitWriters.h.ct` 一个文件；
   而改它要动 `get()` 形态、`impl` 内 `static`（D-116 未修）、`oo-cname-abi-baseline`——**风险落在
   `--emit-c` 产物契约与 ABI 上**，这正是 D-112 先例里「必须另立 accepted D」的情形。
4. 因此把 (b) 归到另一张卡不是逃避，而是**把一次性大改的风险从卫生 backlog 里隔离出去**。

**回应（逐条）**：

1. **指控形状 vs 指控实质**：`ns_behavior` 查的是**声明形状**，而 DG-09 的**危害**是「隐形的可变状态」。
   E2-2 的 `StmtControlNs` 零字段、`pure-namespace`、`ns_behavior=0`，却回吐 `&g_stmt_control`（持
   `nlabels`/`labels`）——**它满足指控的形状定义的全部前提，且危害完全相同**。所以「满足 (b) 即无藏状态」
   不成立；正确判据是**状态可达性**，不是**字段数**。A 的第 1 条把这两者混同了。
2. **「48/49 处在本文件内」恰好说明 `ns_behavior` 不是正确的尺子**：`check-naming.py` 只看 `*Ns` 行的
   TSV `action`，不看引用是否跨单元、也不看 `host()` 回吐什么。E2-1 的数字（39 处 `return &g_…`、37 个文件）
   说明**「本文件内」是这个形态的常态，不是净化**。用「本文件内」证明合规，等于用 `ns_behavior` 证明 `ns_behavior`。
3. **A 的第 1 条（值形态 (a)）本身规模就错了**：卡面 5 文件 / 4 名字，实测 50 文件 / 21 个 (a) 定义，
   而且**漏掉了 `grammar/ParseUnit.h.ct` 的 9 个值形态定义（含 5 个 `g_pe_*` 裸指针）**。一条连自己要去收的那一半都没数准的
   口径，不能作为验收基线——这正是 question.md J-1 要求「可复现」的原因。**A 的方向可以留，A 的数字必须作废。**
4. **「另立卡」可以，但本卡不能给出一个恒真的退出条件**：A 的第 2 条说「本卡不按文件计数清零」，那么本卡的
   退出条件是什么？卡面给的候选是 `ns_behavior` 全绿——而 E1-2 证明它在 HEAD 上**恒真**。**无退出条件的
   验收不是验收**（J-4）。B 的最温和读法——(a) 必收、(b) 必须**登记加量化基线**——比 A 更接近 J-4 的要求，
   且不比 C 贵。
5. **B 不必然是「一次巨型迁移」**：本席承认 E4-2 的数字（50 片、撞 D-116）是重代价。所以本席的 B 主张
   **不是**「本卡内迁完 110 个 (b)」，而是**「DG-09 的验收口径覆盖全部文件级可变状态」**：
   (a) 本卡收完为退出；(b) 以「每个文件级单例 → `ct-audit: allow H3` 单据 + 可变字段清单」为**本卡交付物**，
   迁移本身排到 D-116 修复之后的新卡。这样 B 的本卡增量 ≈ 1 片审计，与 C 的成本相同，但**定义了退出条件**。

**本席对 A 的让步（承认其正确的一半）**：

- A 的「按文件计数会失真」正确（E2-3：单例引用单文件 70 处，按文件切是巨型片，按定义切才是 1 片 8+/3−）。
- A 的「`DiagCodeNs` 的 `static const` 查表不是可变状态」正确（`grammar/StdTable.type.ct:40` 同类形态，
  本席脚本已排除 `const`）。
- A 的「单例需要另立卡、涉及 `get()`/ABI」与 D-112 先例一致（`docs/decisions/D-112.md`：改产物契约/自包含
  「必须先有新的 accepted D」）。**本席不反对「迁移另立卡」，反对的是「不计入 DG-09 验收」。**

---

## 6 逐条列 A 的失效条件

按 §7.7 / §7.9，A 只要命中**任一条**，其「无条件形式」即不成立（部分命中则 A 需按该条修正后才可采）：

| # | 失效条件 | 判据 | 本席已给证据 |
| --- | --- | --- | --- |
| F1 | 「真余量 5 个文件」经复跑不成立 | 与 E1-1 命令输出不符 | E1-1（50 文件 / 131 定义） |
| F2 | (a) 文件集遗漏任何裸指针或标量形态的可变状态 | `--csv` 的 `a-*` 行多于卡面列举 | E1-1（21 个 (a) 定义，`ParseUnit.h.ct` 占 9 个） |
| F3 | 本卡退出条件采用 `ns_behavior=0` | 该计数在 HEAD 上恒 0 | E1-2（223 行、0 违规）——**已命中** |
| F4 | (b) 中至少一个「零字段 `Ns`」通过 `host()`/`get()` 回吐含可变字段的单例 | 存在 `return &g_…` 且该记录有写入 | E2-2（`StmtControlNs`）——**已命中** |
| F5 | (b) 迁移被证明天然需要改 ABI 或 `--emit-c` 产物集 | 前五片中任一改动了这些面 | 未命中：前五片 **0** 处触及（E4-1），故「必须另立卡」的理由**弱于 A 的表述** |
| F6 | (b) 的迁移成本被高估到无法分片 | 单例引用集中在单文件，可逐单例分片 | 未命中：`g_emit` 可单片 8+/3− 式改写，前提是 D-116 修复 |
| F7 | A 未给出对 (b) 的**任何**兜底登记形式 | 卡面对 (b) 只有「另立卡」一句，无 owner/窗口/基线 | 命中（J-4 不满足） |
| F8 | A 对「值形态」的划分与 `check-naming.py`/评审原文的判据不同源 | 评审原文以「零字段」为判据，A 以「值形态/单例存储」为判据 | 命中：两个判据不同源，A 未说明为何可以互换 |

**未失效且必须保留的部分**：A 的第 1 条（(a) 必收）、A 关于 `DiagCodeNs` 为 `const` 表的判断、A 关于「迁移
单例需另立卡、涉及 `get()`/ABI、与 D-112 同构」的方向。B 与 C 都**吸收**这三条。

---

## 7 本席主张（供裁判 §7.9/§7.10 引用）

- **主张 B**：DG-09 的验收口径**覆盖全部文件级可变状态**。本卡退出条件 = (a) 全部收进实例字段（按 E1-1 的
  可复现基线，起点 **21 个定义 / 8 文件**，不以「5 文件」计）+ (b) 每个文件级单例完成「可变字段清单 + H3/owner
  单据」登记（本卡交付物），迁移排入 D-116 修复后的新卡。
- **可接受的 C**：若裁判认为 (b) 不应进本卡，则 C 必须同时满足：(i) 卡面基线与退出判据改为 E1-1 命令的**双向
  计数**（当前数与目标数），(ii) 删除「`ns_behavior` 全绿」这一恒真条件，(iii) 对 (b) 给出 owner / 窗口 / 新卡号
  / 重开条件（照 D-116 的「重开条件」体例），(iv) 明确 `StmtControlNs` 一类 `host()` 回吐形态归哪一边。
- **不接受 A 的无条件形式**：见 §6 F1–F4、F7、F8。
