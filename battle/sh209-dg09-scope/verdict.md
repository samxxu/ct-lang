# battle/sh209-dg09-scope 判决（EDITOR）

| 项 | 值 |
| --- | --- |
| 日期 | 2026-12-28 |
| 基线 HEAD | `3e6d11b8b`（`git rev-parse --short HEAD`；工作树只有未跟踪的 `battle/sh209-dg09-scope/`） |
| 触发 | B-5（用户显式指令 `battle: sh209-dg09-scope`） |
| 席位 | proposer=DEV（方案 A）｜opposition=REV（方案 B，退守 C 条件形式）｜evidence=VERIFY｜judge=EDITOR |
| 裁决 | **C′（有条件组合）**：**(a)/(b) 二分保留**（= A 的分箱）+ **写死、可机检、单位唯一（定义）的基线与退出条件**（= C 的骨架）+ **(b) 三分量与 ratchet 作为强制交付物**（= REV 的 F7/P3 要求）。纯 A（无基线无登记）与纯 B（本卡内按文件清零 (b)）均不成立 |
| 口径单位 | **(a)/(b) 一律以「定义」为计数单位**；(b) 另设「类型」作审计单位；**文件数不得作退出判据** |
| 新 accepted D | **需要**：**D-117**（本席核对 `docs/decisions/` 最新为 D-116，故取 117；起草落盘时以实际下一号为准），记录本判决、卡面口径更正、三片判定与 (b) 登记/迁移的承接口径 |
| owner / 窗口 | (a)/(b) 冻结与 ratchet 落地的 owner=**DEV**，窗口 = SH-209 现行 **D-64 窗口 01-19～01-23**；(b) 迁移 owner=**DEV**，窗口 = **该窗口之后、D-116 第二片形态稳定之后**；审计余量由 **ARCH** 在 D-117 落盘后 5 个工作日内完成 |
| 本席写入 | 仅本文件 `battle/sh209-dg09-scope/verdict.md`；未改源码 / 卡 / 主规范 / 其它文件 |

> 本文件是 battle 裁判结论，**不是**新的 accepted 决策本身。按 §7.8 T5/T6，判决须落盘为一份新的 accepted D（本席建议 **D-117**）；
> 在 D-117 落盘、且卡面按 §4 完成更正之前，**不得**据本判决改 `selfhost/**`、重签 seed、或宣布 DG-09 清零。
> 三席 E1–E5 齐备；claim/counter 的 E1 命令均由本席独立复跑或逐条复核（§1.4）；verify.json 给出命令/输出/环境/anchors，`checks` 非空。

---

## 0 一句话结论

争点的**事实底座**在三席中各对一半、各错一半：**(a) 与 (b) 的形态区分是对的**（DG-09 原始指控的对象是「零字段 `Ns`」这个*声明形状*，而
`ns_behavior` 的判据与源码无关、在 HEAD 上结构性恒 0，不能当尺子——这一点 DEV 对、REV 的 F3 也对）；
但**两席给出的规模数字都不成立**，且**单位全错**：卡面「5 个文件」与 question.md「55 个文件」是两个不同对象、三个不同时点，
其中「55」在评审原文里是**零字段 `Ns` 的类型个数**，`question.md` 的「55 个文件」是转述错位。
本席四路独立复测（两席脚本 + 证据席三扫描器 + 本席自研扫描器）收敛到：**HEAD 上文件作用域可变数据定义 = 131–143 条（"定义"为单位；全量数据定义 = 151–156 条，含 13 条 `const` 表），
分布在 51–56 个文件；其中 (a) 值形态 = 21–22 条（本席口径 22，DEV/REV 口径 21），(b) = 110–121 条**。REV 的 131 是**计数缺陷**（数组下标正则 + 字符串字面量花括号，
少计 20 条左右），DEV 的 143 也受同一字面量花括号缺陷影响（至少漏 `diag/Diag.h.ct:1004 g_diag`）——**两席数字方向相反，都不能直接作基线**。
因此 **A 的方向保留、A 的数字作废、B 的"本卡内按文件清零"作废、C 的"必须给可执行基线"被采纳并加严**。
(a) 的退出条件不再看文件数，而看**定义数归零**——这一改让「`struct X *` 算 a 还是 b」这条曾让 (a) 文件数在 **4 与 8 之间摆动**的争议
**不再影响退出判据**（详见 §3.3）；但对**九条 `struct X *` 定义本身仍必须给一个唯一归属**，本席判归 **(b)**（理由见 §3.2、§3.3）。

---

## 1 判据 × 证据（J-1…J-4 二元判定）

| 判据 | DEV（A：二分，只收 (a)） | REV（B：全收；退守 C 条件形式） | 本席判定 |
| --- | --- | --- | --- |
| **J-1** 真实数量与构成可复现 | **部分成立**：分类四箱互斥、脚本可跑、8 文件 (a) 集与 REV 完全一致；但总数 143 与 L1 复现的 143 **数字相同、含义不同**，且**少计了字面量花括号造成的漏收**（`g_diag` 一类） | **部分成立**：脚本可复现、逐条 CSV 可核对；但**口径有计数缺陷**（数组下标漏收、字面量花括号致深度漂移），131 比真值少 19–25 条，且把 `g_ct_cnames`/`g_ct_dir_cnames` 两条真条目排除在外 | **成立（经本席修正后的口径为准）**：见 §1.1 三表；**本席以 131–143 条可变定义为 HEAD 实测区间（四路：REV 131 / DEV 134 / VERIFY 并集 ≈142 / 本席 143），取 (a)=22/(b)=121 作冻结基线预测值，并以 gate 首跑快照为最终仲裁** |
| **J-2** 单例存储是否已满足 DG-09 原始指控 | **成立（不满足）**：指控对象是「零字段 `Ns` 直接读写 `g_*`、对 `ns_behavior` 隐形」（评审 L155/L489 原文），`ns_behavior` 只读 TSV `action` 列（`tools/check-naming.py:206`），与"文件级有几个定义"无关 | **部分成立（本席采纳其"过头"结论）**：`StmtControlNs::host()` 回吐 `&g_stmt_control` 一类形态证明"零字段 Ns 可以有藏状态"；但 REV 的 F4 证据**指向 (a) 不指向 (b)**（§1.2） | **两边各取一半**：**(a) 收口不以 `ns_behavior` 为退出条件（结构性恒 0，见 §1.3）**；**(b) 不因"有类型"就免罪**，(b) 必须登记 + ratchet。故 A 的第 2 条"本卡不按文件计数清零"须改写为"本卡不按**文件**计数清零，按**定义**计数" |
| **J-3** 方案 A/B/C 的可行性与影响面 | **成立**：(a) 与已完成四片同形，单片 ≈ 1 文件 / 8–200 行；detection：(b) 22/46 文件无 `get()`，`PkgText.h.ct:101` 为 `pub struct Pkg g_pkg`（非 `static`，穿 ABI 面） | **部分成立**：(b) 的迁移代价确为 (a) 的 6–10 倍量级（REV E4-2 与本席 §3.4 一致）；但 REV 的"50 片"按**文件**计，按**定义**计为 ~121 条，且可由既有 `get()` 形态分片成 5–8 片 | **成立（A、B 皆可实施；A 明显更省）**：本席按 (a) 先收口、(b) 冻结+分批，见 §3.4；**本轮不实施任何迁移** |
| **J-4** 验收/退出条件与登记方式 | **部分成立**：给了 `(a) 归零 + 登记表 + ratchet` 的方向，但**基线数字错**（23 条 / 8 文件），且"单例计数只降不增"的 baseline **今天没有任何 gate 或 baseline 文件承载**（`tools/gates/naming-baseline.tsv` 只有 4 个命名 ratchet 键） | **成立（形式要求）**：F3/F7 命中——`ns_behavior=0` 恒真、卡面无 owner/窗口/基线，这类退出条件是空转；**本席采纳其 F3/F7** | **成立（加严）**：本席给出 §3 的**可机检、单位唯一（定义）、口径唯一**的基线、退出与重开条件，并要求 D-117 授权新增 `tools/gates/dg09-scope-baseline.tsv` 与 `tools/check-dg09-scope.py`（§3.5） |

### 1.1 J-1：HEAD 上的真实构成（本席四路复测）

**单位：定义（一条文件作用域数据定义 = 1）。** 文件数只作"报告单位"，**不作任何判据**。

| 来源 | 命令 | 总数（定义） | 其中 (a) | 其中 (b) | 文件数（报告用） | 已知缺陷 |
| --- | --- | --- | --- | --- | --- | --- |
| DEV（claim E1-1） | claim §2.1 脚本（`/tmp/dg09/e1.py`，不在仓库） | 143 | 27「(a) 值形态」（含 4 条无 `g_` 前缀，其中 2 条自认误收）→ **23 `g_*` + 14 裸指针口径** | 111（46 文件） | 非 const **51** | 漏收字面量花括号导致的全部漏项（至少 `g_diag`）；两处自认误收未剔除 |
| REV（counter E1-1） | `python3 battle/sh209-dg09-scope/tools/scope_census.py` | **131** | 21 | 110 | 50 | ①`DECL` 正则不接受 `[...]` → 漏 2 条；②字面量内花括号未清空 → 深度漂移 → 漏 `g_diag`/`g_parse_decl`/`g_stmt`/`g_lw_step`/`g_init`/`g_mapbuild` 等 7+ 条；③只认**单行** `static …;` |
| VERIFY（verify.json J-1） | 三扫描器并集 + 逐条回源 | **150** | 13 | 129 | 55 | 并集口径：两个漏项缺陷未统一，分类时 `struct X *` 归 (b) |
| 本席 | 自研扫描器（`/tmp/judge_census2.py`，行/语法兼容型，见 §1.4） | **156**（其中可变 **143**） | **22**（4 指针指向非 struct + 9 `struct X *` + 9 标量/`Vec`） | **121**（115 `struct X` 值 + 6 个 `static struct X`） | 56 | 已知残余：**多语句同行**（`int a; int b;`）只计首条、缺 `static` 的隐式定义、`impl` 体内 `static` 不计（后者**不属于文件作用域**，按口径正确排除） |

**收敛判断**：四个独立实现的**可变定义**计数落在 **131–143**（本席 143 为最高，REV 131 为最低）；**残余 ~12 条差异的成因已定位在三项口径上**——多语句同行、缺 `static` 的隐式定义、`struct X *` 归属——**不是事实分歧**（其中 `struct X *` 归属只影响分箱，不影响合计）。
本席**不强行选一个魔数为真值**，而是判：**(a) = 21–22 条（7–8 文件口径）、(b) = 110–121 条**，取 **(a)=22、(b)=121 作 D-117 的冻结基线预测值，
并以落地时 `tools/check-dg09-scope.py` 的**快照**为唯一仲裁（§3.5）——这正是 REV F1/F2 要求的"数字必须作废重定"与本席"口径必须可机检"的合并落实。

**(a) 的 22 条逐条清单（本席口径，`HEAD 3e6d11b8b`；单位=定义）**：

```
(a) 值形态 22 条（13 条非 struct 值形态 + 9 条 struct 指针）；文件口径：含 struct 指针 9 文件，仅非 struct 值形态 5 文件
  标量/其它 9 条
  diag/Diag.h.ct:34            static int  g_deny_deprecated
  grammar/Mem2Writes.type.ct:71  static Vec<struct ct_mem2_arg>  mem2_args      ← 无 g_ 前缀（L1 的 g_* 口径会漏）
  grammar/Mem2Writes.type.ct:72  static Vec<struct ct_mem2_call> mem2_calls     ← 同上
  grammar/ParseUnit.h.ct:83    static int  g_pe_inited
  grammar/ParseUnit.h.ct:94    static int  g_ct_ncname
  grammar/ParseUnit.h.ct:96    static int  g_ct_cname_len
  source/Intern.h.ct:63        static int  g_ct_dir_ncname
  source/Intern.h.ct:102       static int  g_icap
  source/Intern.h.ct:103       static int  g_icount
  裸指针（指向非 struct） 4 条
  emit/Emitter.h.ct:224        static int *  g_slice_used
  grammar/ParseUnit.h.ct:95    static char * g_ct_cname_buf
  source/Intern.h.ct:100       static char ** g_iset
  source/Intern.h.ct:101       static int *  g_ilen
  裸指针（指向 struct，按 §3.2 判归 (b)） 9 条
  grammar/ParseUnit.h.ct:77    static struct Arena *         g_pe_arena
  grammar/ParseUnit.h.ct:78    static struct Lexer *         g_pe_lex
  grammar/ParseUnit.h.ct:80    static struct Parser *        g_pe_parse
  grammar/ParseUnit.h.ct:81    static struct ParseSupport *  g_pe_sup
  grammar/ParseUnit.h.ct:82    static struct Symbols *       g_pe_sym
  grammar/ParseSupport.h.ct:232 static struct PsSem *        g_sem
  grammar/TypeChk.type.ct:72   static struct ChkHost *       g_chk
  semantics/CheckEntry.type.ct:64 static struct TypeCheck *  g_ce_ty
  semantics/CheckEntry.type.ct:65 static struct Memory *     g_ce_mem
  semantics/TraitSlot.type.ct:31  static struct Symbols *    g_trait_slot_sym
  → (a) 文件集（含 9 条 struct 指针，即 DEV/REV 的"8 文件"口径）：diag/Diag.h.ct、emit/Emitter.h.ct、
     grammar/Mem2Writes.type.ct、grammar/ParseSupport.h.ct、grammar/ParseUnit.h.ct、grammar/TypeChk.type.ct、
     semantics/CheckEntry.type.ct、semantics/TraitSlot.type.ct、source/Intern.h.ct（9 个文件；DEV/REV 记 8，
     是把 Mem2Writes 的 2 条无 `g_` 前缀定义剔出所致——正是 §3.3 采纳"按作用域不按前缀"的理由）
  → 按 §3.2 把 9 条 `struct X *` 归 (b) 后，(a) 文件集 = 5：diag/Diag.h.ct、emit/Emitter.h.ct、
     grammar/Mem2Writes.type.ct、grammar/ParseUnit.h.ct、source/Intern.h.ct（= 卡面 L1「5 个」的正确含义：
     只数裸标量/裸指针、不数 struct 指针——但**定义数是 13 条，不是卡面的 4 个名字**）
```

> 这张清单恰好证明**文件不是可判单位**：同一条 `struct X *` 归属不同，文件集就在 **4 / 5 / 8 / 9** 之间摆动（4 = 卡面 HEAD 重扫的"裸标量/裸指针且名 `g_*`"、
> 5 = 本席 (a) 文件集、8 = DEV/REV 的 `g_*` 口径、9 = 含 `Mem2Writes` 无前缀两条）。
> **定义数不受归属影响**：无论 `struct X *` 归哪箱，待清项恒为 **13 + 9 = 22 条**，归 (b) 时 (a) 待清 **13 条**（§3.3）。

### 1.2 J-2：`ns_behavior` 与评审原文如何界定（本席复跑原始输出）

```console
$ cd /Users/samxx/dsh-ws/ct-lang
$ python3 tools/check-naming.py --check
naming: OK ct_lower=0 ct_upper=0 non_ct_snake=0 ct_unique=0 target_non_pascal=0 target_ct=0 ns_behavior=0 directive_bad=0 directive_duplicate=0 directive_orphan=0 directive_mismatch=0 c_name_directives=0
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/ {print $7}' docs/design/oo-type-spec.tsv | sort | uniq -c
   1 keep-static-shared
  52 pure-namespace
$ awk -F'\t' 'NR>1 && $5 ~ /Ns$/' docs/design/oo-type-spec.tsv | wc -l
      53
```

- 规则实现只有一处：`tools/check-naming.py:206` —— `if target.endswith("Ns") and (row.get("action") or "") not in PURE_ACTIONS: counts["ns_behavior"] += 1`；
  `PURE_ACTIONS` 在 `:70`。**输入只有 `docs/design/oo-type-spec.tsv` 的 `target`/`action` 两列，不读源码。**
- 因此 **`ns_behavior` 对全树 53 个 `*Ns` 行恒 0**（52 `pure-namespace` + 1 `keep-static-shared`）。它不是"前五片把它压下去了"，
  而是**每个 `*Ns` 都被标成纯名字空间**。**任何以 `ns_behavior` 全绿为退出条件的口径在 HEAD 上恒真、不可证伪 → 不得作退出条件**（采纳 REV F3）。
- 评审原文（`docs/reviews/2026-12-14-selfhost-dogfooding-review.md:155`、`:489`）只规定**判据形状**（零字段 + 直接读写文件级 `g_*` + 对 `ns_behavior` 隐形），
  **没有**规定单位（条/文件/类型）与退出条件。**"55"是类型计数**（§1.5 第 3 条）。

**对 REV F4（`StmtControlNs` 回吐 `&g_stmt_control`）的裁定**：本席复核该项证据成立（`grammar/StmtControl.type.ct:120/125/129/131` 与 `Stmt.h.ct:4403-4404`），
但它证明的是**「零字段 `Ns` 可以持有藏状态」→ (a) 的判据不能只看字段数**，而 `g_stmt_control` 本身是 `static struct StmtControlHost` 值定义 = **(b) 条目**。
故 F4 **命中 (a) 的判据缺陷，不命中 "(b) 免罪"**。裁定：**(a) 的判据改按"文件作用域可变定义"计，(b) 的显隐问题由 (b) 登记/ratchet 承接**（§3）。

### 1.3 J-3：三方案的可行性（本席只判可实施性，不比工时）

| 项 | A：只收 (a)，(b) 另立卡 | B：本卡覆盖全部（含单例） | C′：二分 + 可执行基线 + (b) 登记/ratchet（**本席裁决**） |
| --- | --- | --- | --- |
| 与原始指控的对应 | 只对应"零字段 `Ns` 隐形" | 对应"全部文件级可变状态" | 分层：形态 (a) 清零；可达性 (b) 冻结 + 显式登记 |
| 可实施性 | **成立**（与已合入四片同形） | **本卡内不成立**：121 条 (b)，其中 22 文件无 `get()`；`PkgText.h.ct:101` 非 `static`，穿 `oo-cname-abi-baseline` | **成立**：(a) 按 8 片量级（实测四片单片 1–18 文件）分期；(b) 冻结 + 每片 1 行台账，**零 ABI 触碰** |
| 前五片的连续性 | **成立**（前五片终态即"实例 + `get()` 句柄"，其形状与 (b) 单例同形——见 §1.5） | **自我否定**：若 B 成立，前五片全未完成 | **成立**：把前五片终态明确定义为"(a)→(b) 的合法收敛" |
| 退出条件可证伪 | **否（原样）**：无基线、`ns_behavior` 恒真 | 部分是（可数），但按文件计会随口径漂移 4↔9 | **是**：定义计数 + ratchet + gate（§3） |

### 1.4 复跑记录（本席实际执行的命令）

```console
$ python3 battle/sh209-dg09-scope/tools/scope_census.py          # REV：131 / a-ptr 14 / a-scalar 7 / b-struct 110 / files 50 / (a) 8 files
$ python3 /tmp/judge_census2.py selfhost/ct-ast                  # 本席：defs 156 / mutable 143 / a 22 / b 121 / files 56 / duplicate 0
$ python3 tools/check-naming.py --check                          # ns_behavior=0（结构性恒 0）
$ grep -rn "return &g_[a-z_]*;" --include=*.ct selfhost/ct-ast | wc -l   # 39（37 文件）← 复核 REV E2-2
$ grep -rn "g_lir_range_k" --include=*.ct selfhost/ct-ast         # 仅注释残留（:283），第四片确已清除 → 卡面"5 文件"在 HEAD 已过期
$ sed -n '34p;1004p' selfhost/ct-ast/diag/Diag.h.ct              # g_deny_deprecated / g_diag：两处都在深度 0，REV 的深度漂移确实存在
```

本席修改的只有 `/tmp` 下的临时脚本；仓库内**未改**任何文件。

### 1.5 影响 J-4 判决形态的三条前置事实

1. **前五片终态 = (b) 形状**：第一片 `ast/StrPool.type.ct:39-46` 的 `impl StrPool { pub static struct StrPool *get(void) { static struct StrPool *pool; … } }`，
   第二片卡面 L64「句柄为 `get()` 内 function-local static」与同段「唯一保留的文件级名字是 `static struct StrPool *g_strpool`」**自相矛盾**（两说不兼容，实测为前一种）。
   → **(a) 实例化之后必然收敛为"进程期唯一 + 句柄"= (b) 的形态**。这不是 A 的失败，而是**口径必须把"迁移的两阶段"讲清楚**：
   **(a) = 形态层（裸值/裸指针在文件级）→ 清零；(b) = 持有层（进程期唯一实例 + 句柄）→ 冻结 + 登记**。
2. **卡面「5 个文件」的构成**：本席按 claim E1-2 与卡面 L78-81 对账——卡面 5 文件 = `Diag.h.ct`、`Emitter.h.ct`、`LirPrint.type.ct`、`ParseUnit.h.ct`、`Intern.h.ct` 在
   L1 时点（`e27ce9c37`）的"非 const `g_*` 裸标量/裸指针"文件数；`LirPrint` 已于第四片清掉（HEAD 实测 0 条，`g_lir_range_k` 只剩注释）。**故卡面数字在 HEAD 上已过期**。
3. **question.md「55 个文件」** 与评审原文「55 zero-field namespaces」单位不符（评审单位 = **类型/struct**）；HEAD 同口径实测 **29 类型 / 21 文件**（verify J-1）。
   **本条为转述错位，非事实争议。**

---

## 2 对五个"证据席关键事实"的正面处理（逐条）

| # | 关键事实 | 本席裁定 |
| --- | --- | --- |
| **K1** | 三扫描器 143 / 131 / 150；根源是正则漏 `[...]` 与字符串字面量里的 `{"warnings":[` 干扰深度；真值约 150，REV 131 少 19 | **采纳并加严**：两个缺陷**独立存在且已复现**（`scope_census.py` `DECL` 正则无 `[...]`；`diag/Diag.h.ct:593` 的 `fputs("{\"warnings\":[", jf)`，实测使该文件 L1004 的真定义 `g_diag` 被丢弃）。但"真值 150"仍非终值：DEV 的 143 也受同一深度缺陷影响（同样丢 `g_diag` 一类），本席自研扫描器得 **156 条定义 / 143 可变 / 56 文件**，与 DEV 的 143 **数字巧合、含义不同**（DEV 的 143 是全量数据定义，本席的 143 是其中可变的那部分；两者全量分别为 143 与 156）。**结论：不设单一魔数，设区间 + 快照仲裁（§3.5）**；REV 的 131 **不得作基线**，DEV 的 143 **不得作基线**，**卡面 5 与 question 的 55 均须更正**（§4）。 |
| **K2** | 卡面「5 个文件」= 非 const `g_*` 裸标量/裸指针文件数；第五片「55」是零字段 `*Ns` 的**类型个数**（12-14 时点）；`question.md` 写成"55 个文件"是转述错位；HEAD 同口径 29 类型 / 21 文件 | **采纳**。并补一条本席事实：卡面 5 文件在 HEAD 上只剩 4（`LirPrint` 已清），**卡面数字随片漂移、无锚**——这正是"文件不能作单位"的实证。**§4 给出更正表。** |
| **K3** | `ns_behavior` 结构性恒 0（只读 TSV `action` 列，不读源码），不能作退出条件 | **采纳（与 REV F3 一致）**。§3.2 明确把 `ns_behavior` **移出**退出条件，只保留为"台账诚实性"的辅助信号。 |
| **K4** | `struct X *` 归属（算 a 还是 b）会让 (a) 文件数在 4 与 8 之间摆动 | **裁定为 (b)，并靠换单位彻底消解**：**(a)/(b) 的计数单位改为"定义"，文件数退出判据废除**，摆动随之消失；(a) 的 clean-set = **13 条非 struct 值形态定义**，(b) 的 set 含 **9 条 `struct X *` 定义**。理由不是"数好看"，而是**判据不同源**：`struct X *` 的"状态"在**被指对象里**（像 `g_pe_arena` 指向 `Arena` 实例、`g_ce_ty` 指向 `TypeCheck`），指针本身只是**别名的持有槽**——它属于"句柄"这一类，与第一片收口后保留的 `static struct StrPool *pool` 同形。**把句柄算成值形态，会把第一片的终态判成"未完成"，与 §1.5 的事实冲突。** |
| **K5** | 前五片"实例 + `get()` 句柄"终态与 (b) 单例同形——两者更像同一迁移的前后两阶段 | **采纳为判决的核心结构**：本判决把 DG-09 定义为**两个阶段**——**阶段 I（形态清零，本卡，退出判据在此）**、**阶段 II（持有层单例化/去单例，另卡 + D-117 授权）**。A/B 的"二分"因此不是"两类债务"，而是**同一条路的两站**。这也是 B 的"覆盖全部"在本卡内**不做**、但**必须登记**的理由。 |

---

## 3 裁决：基线、退出条件、三片判定、登记与重开

### 3.1 单位与口径（唯一，写死）

- **计数单位 = 定义**（一条文件作用域数据定义计 1）。**禁止**用文件数、类型数作退出判据；它们只作"审计/报告"用途。
- **口径谓词**（机器可判定，D-117 绑定）：
  1. 扫描面：`selfhost/ct-ast/**/*.ct`（递归，131 个文件）；
  2. 预处理：**块注释与行注释置空格；字符串与字符字面量体置空格**（保留换行）——**必须**先清字面量再算深度（K1 缺陷 2）；
  3. 深度：**花括号深度为 0 的语句起点**（`struct`/`impl`/函数体内部一律不计；`get()` 内 `static` 属函数作用域 → **不计入 (a) 也不计入 (b)**）；
  4. 词法：`static|pub` 可省略；**跨行声明合并为一条**；**多语句同行按语句分别计数**（`int a; int b;` = 2）；
  5. **`[...]` 数组下标必须接受**（K1 缺陷 1）；**前向声明**（`struct X;`，无数据名）与 `typedef` 不计；
  6. **`const` 修饰的静态表不计**（DG-09 只查可变状态；`DiagCodeNs` 的 `g_diag_codes[]` 类是 const 表，卡面 L85 的判断本席维持）；
  7. **`#` 预处理行、`import`/`using` 行不计**。
- **分类**（互斥三箱）：
  - **(a) 值形态** = 非 `const`、**非 struct/union 值**、**指针目标不是 struct/union** 的文件作用域定义（标量、`Vec<…>`、`char*`/`char**`/`int*`、数组）；
  - **(a-b 边界规则)** `struct X *g_y` = **(b) 句柄**（K4 裁定；判据：状态在 `X` 实例里，指针只是持有槽）；
  - **(b) 单例存储** = `struct X y` 值定义 **∪** `struct X *y` 句柄定义（非 `const`）。
- **`ns_behavior` 不入退出条件**（结构性恒 0，K3）。
- **(b) 的审计单位 = 类型**：`*Ns` 且零字段且 whose impl 直接引用 `g_*` 的类型数目。HEAD 基线 **29 类型 / 21 文件**（verify J-1），评审时点 **55**（`68c345c71`，不可回测）。
  该计数**只降不增**；且须与"每个 `*Ns` 的 action 列是否诚实"一并审（`StmtControlNs` 类现存于 `pure-namespace` 行）。

### 3.2 退出条件（DG-09 阶段 I，本卡收口用）

> **DG-09 本轮退出 = 全部满足（缺一不算清零）**

| # | 退出判据 | 机检方式 | 当前值 |
| --- | --- | --- | --- |
| **E1** | **(a) 可变定义数 = 0** | `tools/check-dg09-scope.py --class a` 输出 `a=0`（自定义 gate，重写 REV/本席两套扫描器缺陷后的唯一实现） | **22** |
| **E2** | **(b) 可变定义数 ≤ 基线**（只降不增，ratchet） | `tools/gates/dg09-scope-baseline.tsv` 中 `b_mutable_defs` 行；gate 输出 `b=<n> baseline=<m>` 且 `n <= m` | **121**（以 D-117 落地时 gate 首跑快照为准） |
| **E3** | **(b) 审计计数 ≤ 29 类型**（只降不增） | `tools/check-dg09-scope.py --class ns-stateful` 的 `types` 键 + baseline | **29 类型 / 21 文件** |
| **E4** | **(b) 登记表与扫描 diff = 0** | `tools/gates/dg09-b-register.tsv` 的 (b) 行集 `{(file,line,name)}` 与 E2 计数逐条相等；多余/缺失均红 | 待建（D-117 首个交付物） |
| **E5** | **既有门禁全绿** | `check-ast` / `check-seed`（两轮）/ g1 / g7 / oo-gates / source-audit / p88 / charstr / libc 与 `check-all` 19 gates | — |
| **E6**（禁止项） | 退出判据中**不得**出现 `ns_behavior`，**不得**出现文件数 ≤ N | gate 自测用例显式断言这两条不被使用 | — |

- **三片（`Diag.h.ct` / `ParseUnit.h.ct` / `Intern.h.ct`）按哪个口径判**：**按 (a) 口径判**，即**按 §3.1 的定义口径逐条清零 E1**，
  且**每片同时输出一次 (b) 计数供 E2 冻结**（这三片里 `g_diag` / `g_pe_stream` / `g_ct_cnames` / `g_ct_dir_cnames` 是 (b)，**不在该片的退出判据内**）。
  逐片 (a) 目标（本席口径，定义数）：

| 片 | 文件 | (a) 条目 | 计入本片退出判据 | (b) 条目（不计入，仅冻结） |
| --- | --- | --- | --- | --- |
| 下一片（第五片） | `diag/Diag.h.ct` | 1 | `g_deny_deprecated` L34 | `g_diag` L1004 |
| 第六片 | `grammar/ParseUnit.h.ct` | 10 | `g_pe_inited` L83、`g_ct_ncname` L94、`g_ct_cname_len` L96、`g_ct_cname_buf` L95（+ 归 (b) 的 5 条 `g_pe_*` 指针 + `g_pe_stream` + `g_ct_cnames`） | `g_pe_arena/lex/parse/sup/sym`、`g_pe_stream`、`g_ct_cnames` |
| 第七片 | `source/Intern.h.ct` | 5 | `g_ct_dir_ncname` L63、`g_icount`/`g_icap` L102-103、`g_iset` L100、`g_ilen` L101 | `g_ct_dir_cnames` L62 |
| 随后片 | `emit/Emitter.h.ct`、`grammar/Mem2Writes.type.ct` | 1 + 2 | `g_slice_used` L224；`mem2_args` L71 / `mem2_calls` L72 | `g_emit` L1478 |
| 随后片 | `grammar/ParseSupport.h.ct`、`grammar/TypeChk.type.ct`、`semantics/CheckEntry.type.ct`、`semantics/TraitSlot.type.ct` | 0 | 无（4 条全是 `struct X *`，按 §3.2 归 (b)，**本片只冻结 (b)，不清零**） | `g_sem` L232、`g_chk` L72、`g_ce_ty` L64 / `g_ce_mem` L65、`g_trait_slot_sym` L31 |

- **顺序要求**：三片**先做 (a)、后做 (b)**；`ParseUnit` 片的 (b) 条目 **不得**在本轮借机迁移（`.type.ct`/`.h.ct` 无前向声明限制 B8 与 D-116 未修缺陷仍在下）。

### 3.3 为什么"文件 → 定义"换单位能消掉 K4 的摆动（可验证推导）

设 `P` = (a) 的 13 条非 struct 值形态（`Diag`1 + `ParseUnit`4 + `Intern`5 + `Mem2Writes`2 + `Emitter`1 = 13，含 `ParseUnit` 的 `char*` 与 `Intern` 的 `char**`/`int*`；
其中 `g_ct_cname_buf`/`g_iset`/`g_ilen` 为"指向标量的指针"，判为 (a)），`S` = 9 条 `struct X *`（K4 的争议位）。
- 若 `S ⊆ (a)`：`a_defs = 22`，`a_files = 8`（DEV/REV 口径）；
- 若 `S ⊆ (b)`（**本席裁定**）：`a_defs = 13`，`a_files = 5`（`Diag`/`Emitter`/`ParseUnit`/`Intern`/`Mem2Writes`）。
- **两种情形下"逐条清零"的终点都是 0**；差别只在 `b_defs` 起点是 121 还是 130。**故 E1 对 K4 不敏感**；
  `b_defs` 由 D-117 首跑快照冻结，之后**只降不增**——K4 的摆动因此**不再有任何判据依赖**。
- 另：`Mem2Writes.type.ct:71-72` 两条 `static Vec<…>` **无 `g_` 前缀**，按 L1 的 `g_*` 口径会漏——本席口径**按"文件作用域 + 非 const"而不是按前缀**，故计入 (a)（这是 DEV E1-5 自己提出的建议，本席采纳）；(a) 定义数因此与"是否带 `g_` 前缀"无关。

### 3.4 是否需新 accepted D（**是**：D-117）与 owner/窗口

| 项 | 内容 |
| --- | --- |
| **D-117（新，accepted）** | 记录：① 本判决 C′ 与 §3.1 口径；② `tools/check-dg09-scope.py` + `tools/gates/dg09-scope-baseline.tsv` + `tools/gates/dg09-b-register.tsv` 的建立与门禁挂载（check-ast 内）；③ `b_mutable_defs`/`ns_stateful_types` 两个 ratchet 键；④ (b) 迁移承接口径（见下）；⑤ 卡面更正授权（§4）；⑥ 禁用 `ns_behavior`/文件数作退出条件。 |
| **不授权的面** | D-117 **不**改 `--emit-c` 产物契约、`.abi.h`、`oo-cname-abi-baseline`、runtime、seed、`test/**`、`docs/language-spec.md`；**不**改 D-116 的 A′ 形态；**不**授权迁移 `g_emit`/`g_parse`/`g_pkg`（后者非 `static`、跨单元可见，动它必须另立 D）。 |
| **owner / 窗口** | ① **(a) 收口（8 片量级）**：owner=**DEV**，窗口 = SH-209 现行 **D-64 窗口 01-19～01-23**；② **gate + baseline + (b) 登记表**（D-117 首交付）：owner=**DEV**，窗口 = **同上窗口内、第一个 (a) 片之前**（否则三片会在无基线下开工）；③ **(b) 迁移**（`g_emit`/`g_parse` 一类）：owner=**DEV**，窗口 = **D-64 之后、D-116 第二片形态稳定后**，按 §3.4 末分片；④ **审计余量**（29 类型 → 目标与 `*Ns` action 诚实性）：owner=**ARCH**，窗口 = D-117 落盘后 **5 个工作日**。 |
| **(b) 迁移的承接口径** | 不按"文件一片"（`EmitWriters.h.ct` 21 条会成巨片），按 **(b) 定义分片**：从"无 `get()` 的 22 个文件"里按定义切最小片（建议首个试探片取 `grammar/StmtMatch.type.ct` 或 `emit/EmitBoundary.type.ct`，两处均只有 1–2 条定义），**每片必须先过 D-116 修复或改用实例方法形态绕开**；`g_pkg`（`pkg/PkgText.h.ct:101`，`pub`）**不入任何迁移片**，须先有触及 ABI 的新 D（D-112 先例）。 |

### 3.5 机检工具与基线文件（D-117 授权项，本判决只规定其形状）

```console
# 期望接口（D-117 首交付，挂 check-ast）
$ python3 tools/check-dg09-scope.py --class a      # → "dg09(a): a_mutable_defs=22  (target 0)  files=9 [info]"  退出码 0/1
$ python3 tools/check-dg09-scope.py --class b      # → "dg09(b): b_mutable_defs=121  baseline=121  ns_stateful_types=29  baseline=29"
$ python3 tools/check-dg09-scope.py --register     # → "dg09(b-register): rows=121  scan=121  diff=0"
$ cat tools/gates/dg09-scope-baseline.tsv
key	value	unit	noted_at
a_mutable_defs	22	definition	HEAD 3e6d11b8b（D-117 首跑快照；目标 0）
b_mutable_defs	121	definition	只降不增
ns_stateful_types	29	type	只降不增（评审时点 55 @68c345c71）
```

- **快照仲裁规则**：D-117 落地时 gate 首跑所得数字**即为冻结基线**（本席给的 22/121/29 是预测值，若与首跑不符**以首跑为准**并回填 D-117 正文），
  此后**任何片不得上调 baseline**；上调即视为"口径变更"，须新 D。
- 两套既有扫描器（`battle/sh209-dg09-scope/tools/scope_census.py`、DEV 的 `e1.py`）**不入门禁**，只留作历史证据；理由：二者各有已复现的计数缺陷（§1.1）。

### 3.6 重开条件（§7.10 出口）

满足任一即 **DG-09 重开**（或转 open-question）：

1. `b_mutable_defs` **上涨**（任一片引入新的文件作用域可变定义，或 `struct X *` 改写为文件级值定义）——与 D-116 的"禁新 `g_*`"一致；
2. `ns_stateful_types` **上涨**；
3. (a) 收口过程中有片**需要触碰** `--emit-c` 产物契约、`.abi.h`、`oo-cname-abi-baseline` 或 runtime 才可清零 → 停片，另开 D（D-112 先例）；
4. 发现 gate 口径**漏收可复现的定义**（首跑快照越出本判决 §1.1 的 131–143 区间超过 5 条，或出现同行多语句、缺 `static` 的隐式定义被系统性漏收）→ 修订口径并重设 baseline；
5. 任何席在卡面写出**以文件数或 `ns_behavior` 为退出条件**的条款 → 视为口径回退，直接打回；
6. `(b)` 迁移片出现**未登记**的 `static` 成员形态，或以 `impl` 内 `static` 方法经 `x->m()` 调用（D-116 未修缺陷）作为"通过"证据。

### 3.7 本判决生效范围

- **约束**：SH-209 的 DG-09 子项口径、后续三片（及 (a) 其余片）的验收判据、(b) 的登记/迁移承接方式、卡面数值更正授权。
- **不约束 / 不改动**：D-116 的 A′ 形态、前五片的已交付形态（**一律视为合规**——§1.5 已论证"实例 + `get()` 句柄"是 (b) 合法形态）、
  `ct-ast-static-instance-receiver` 的修复顺序、`docs/language-spec.md`、ABI 各基线。
- **本席写入**：仅本文件。

---

## 4 卡面与 question.md 需更正的数字（逐条，含更正目标）

| # | 位置 | 原文（错） | 为何错 | 更正为 |
| --- | --- | --- | --- | --- |
| C1 | `issues/selfhost/sh209-arch-hygiene-backlog.md:78` | 「仍持有文件级可变 `g_*` 的文件仅 **5 个**」 | ①单位错（文件）；②时点过期（`LirPrint` 已清）；③口径漏裸指针收窄 | 「文件作用域可变**定义 13 条**（(a) 值形态；另 9 条 `struct X *` 句柄按 §3.2 归 (b) 登记；**不含 const 表**），分布于 5 个文件（`Diag.h.ct`/`Emitter.h.ct`/`Mem2Writes.type.ct`/`ParseUnit.h.ct`/`Intern.h.ct`）；**单位=定义**，口径见 D-117 §3.1」 |
| C2 | 同上 `:79-81` | 5 文件清单（含已清的 `emit/LirPrint.type.ct`，只列 4 个名字） | 第四片已清；清单**只数 `g_*` 裸标量与裸指针中的 `char *` 一类**，漏了 `grammar/Mem2Writes.type.ct` 的 2 条无前缀 `Vec<…>` | 删 `LirPrint`；改为 `Diag.h.ct`(1)、`Emitter.h.ct`(1)、`Mem2Writes.type.ct`(2)、`ParseUnit.h.ct`(4)、`Intern.h.ct`(5) = **13 条**；另起一段列 (b)：5 个 `g_pe_*` + `g_pe_stream` + `g_ct_cnames`（ParseUnit）、`g_ct_dir_cnames`（Intern）、`g_sem`/`g_chk`/`g_ce_ty`/`g_ce_mem`/`g_trait_slot_sym`（4 文件）、`g_emit`/`g_diag` |
| C3 | 同上 `:82` | 「零字段 `*Ns` 现为 **88** 个」 | 与 `oo-type-spec.tsv` 的 53 行 `*Ns`、评审的 84/55 **均不可对齐** | 「零字段 `*Ns` 类型 **53**（TSV 现行行），其中**状态可从文件级可达的 29 类型 / 21 文件**（HEAD 实测）；评审时点 55 不可回测」 |
| C4 | 同上 `:84` | 「不按数量清零，只按『是否持有文件级可变状态』判定」 | 该表述**不可机检**（无 gate、无 baseline），且与 REV F7 命中项一致 | 「(a) 按**定义数**清零（E1）；(b) 按**定义数 + 类型数**双 ratchet（E2/E3）并逐条登记（E4）」 |
| C5 | 同上 `:63` 与 `:64` | 同一片一处写"保留 `static struct StrPool *g_strpool` 并挂 H3 allow"，另一处写"句柄在 `get()` 内、非文件级全局" | 两说**互斥**（实测 `ast/StrPool.type.ct:42` 为 `get()` 内 `static struct StrPool *pool`） | 保留后者，删前者；并注明「`get()` 内 `static` 属函数作用域，**不计入 (a)/(b)**」 |
| C6 | 同上 `:87` | 「`StmtDeferNs` 的 impl 目标与 `static struct StmtDefer` 值形态不一致，单列一条待查」 | 该形态即 REV F4 的同类（零字段 `Ns` 持有 `static struct` 值） | 移入 **(b) 登记表**首行，标 `owner=ARCH`，不留在"待查" |
| C7 | `battle/sh209-dg09-scope/question.md:15-16` | 「按同一口径重扫 … 仍有约 **55 个文件** 带文件级数据定义」 | **单位错位**：评审原文 55 = 零字段 `Ns` 的**类型**个数（`68c345c71`） | 「评审原文的 **55 个零字段 `Ns` 类型**（类型，非文件）；HEAD 同口径 29 类型 / 21 文件；**文件作用域可变定义 HEAD 为 131–143 条（单位=定义）**」 |
| C8 | `question.md:25`（方案 A 的表述） | 「本卡不按文件计数清零」 | 歧义：读成"不按文件"=对，读成"不清零"=错 | 「本卡**按定义计数**清零 (a)；文件数不作判据」 |
| C9 | 本判决 §1.1 的区间 | —（新增，非更正） | 四路**可变定义**实测 131–143（全量数据定义 151–156） | 卡面与 D-117 均须写「**快照仲裁**：以 `check-dg09-scope.py` 首跑为准」，禁写死单一魔数 |

> C1–C6 由 **DEV** 在 D-117 落盘后执行（卡文件不属本席写入范围）；C7–C8 由 **REQ/EDITOR** 在关闭本 battle 时随 `closed.md` 一并落；
> 本条不改 `question.md` 正文（历史证据原样保留），以 `closed.md` 的「口径更正」段回指。

---

## 5 三方席位小结与签发

| 席 | 采纳 | 不采 | 理由锚 |
| --- | --- | --- | --- |
| DEV（A） | 分箱、(a) 先收、(b) 另立、(b) 登记 + ratchet 的方向、`Mem2Writes` 无前缀的提醒 | 「23 条 / 8 文件」的数字、「143」作基线、「(b) 不计入」的整体豁免（改为「不清零但冻结 + 登记」）、「不按文件计数清零」的歧义表述 | §1.1、§3.2、§3.3 |
| REV（B/C） | F3（`ns_behavior` 恒真）、F7（无 owner/窗口/基线 = 空转）、F1/F2（卡面数字作废）、"B 本卡不迁完"的诚实代价 | 「131/50/8」作基线、"按文件清零 (b)"、F4 被读成"(b) 免罪"、F8 的"判据不同源"用作否定二分（二分按**形态**分层，不按 `ns_behavior` 判） | §1.1、§1.2、§3.1 |
| VERIFY | 三扫描器分歧的根因定位（K1）、`5` 与 `55` 口径对账（K2）、`ns_behavior` 结构性盲点（K3）、"口径不稳则任何 ratchet 都会误报"的结论 | 「150 为真值」的单一结论（本席不采单一魔数，改区间 + 快照） | §1.1、§3.5 |

**判决**：`C′ 成立（有条件组合）`；`A（无条件）` 与 `B（本卡内按文件清零 (b)）` 均 `rejected`。
**下一步**：EDITOR 起草 **D-117** → DEV 建 gate/baseline/登记表（D-64 窗口内、首个 (a) 片之前）→ 按 §3.2 三片先 (a) → `battle.sh close sh209-dg09-scope --adr docs/decisions/D-117.md`。

- 签发：EDITOR 2026-12-28（battle `sh209-dg09-scope` 裁判席）｜非作者席位追签：REVIEW（待）
- D-117 落盘前，本判决不授权任何源码/seed/卡面改动。
