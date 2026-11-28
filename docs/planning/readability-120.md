# 生成 C 的 120 列可读性规则与基线（SH-123）

> **状态：S1a 已定规则与基线（2026-11-29）；S1b/S1c 按卡片 §7.1 顺序在同一文件追加片记录。**
> 关联：[SH-123](../../issues/selfhost/sh123-readability-residual-d2-d3.md)、
> [v1-PH-2 §7](../phases/v1-PH-2/card.md#7-v120-pre-tag-清理2026-11-29-所有者裁定)、
> [dogfooding §3.8](dogfooding.md#38-结果2026-11-28s8b-rem-1-r1r2)。
> 本文件只定**规则与计数**，不改生成行为；`bootstrap/**` 一律由
> `selfhost/gen-seed.sh` 重生成，禁止手改（D-022、card §7.2）。

## 1 口径

| 项 | 定义 |
| --- | --- |
| 对象 | `bootstrap/ct-ast/*.c`、`*.h`（生成 C）；源是 `selfhost/ct-ast/**/*.ct` |
| 超长行 | `awk 'length>120'`，即第 121 列起算违规；生成 C 是 ASCII，字符数与字节数相同 |
| `all` | 包含每个文件第 1 行的生成 banner |
| `code` | `awk 'NR>1 && length>120'`，**排除 banner**；本文件与片报告的治理口径 |
| banner 为什么排除 | 它记录源路径与编译器版本（`Symbols.c` banner 121 字符、`EmitExpr.c` 122 字符），随路径/版本变化，不是代码；`all` 仍记录，避免用“排除”掩盖增长 |
| 基线快照 | [readability-120-baseline.tsv](readability-120-baseline.tsv)：逐文件 `all` / `code` / `target` |
| 不覆盖 | 手写 C（本仓不存在手写生成 C）、`test/cases` 的 golden 文本（由 `check-goldens-ast` 管） |

复现（在仓根执行，结果与快照逐行可比）：

```sh
for f in bootstrap/ct-ast/*.c bootstrap/ct-ast/*.h; do
  a=$(awk 'length>120' "$f" | wc -l | tr -d ' ')
  c=$(awk 'NR>1 && length>120' "$f" | wc -l | tr -d ' ')
  printf '%s\t%s\t%s\n' "$f" "$a" "$c"
done | sort -t"$(printf '\t')" -k3,3nr -k1,1
```

## 2 规则

**R1（上限）**：生成 C 的一个代码行不得超过 120 列；`code` 计数是唯一治理数字。

**R2（分类处置）**：超长行分三类，处置不得混用。

| 类 | 形态 | 处置 |
| --- | --- | --- |
| A banner / 许可证头 | 每个文件第 1–2 行 | 允许；`code` 口径已排除，`all` 保留可核对 |
| B 预处理行 | `#include` / `#define` / `#if` | 允许；C 预处理指令不能随意断行 |
| C 不可拆 token | 由源标识符决定的 mangled 名（`Vec_<unit>_<type>_from`）、单一超长字符串 | 允许但必须计数；拆它要改命名/诊断文本，不属本片 |
| D 用户可见诊断串 | `fail("…")` / 诊断消息 | **不改字节**；拆行只能用相邻字符串字面量拼接且拼接后逐字节相等，否则不拆 |
| E 条件/实参/声明/初始化器中的可分行处 | 长 `&&` / `||` 条件、长实参表、长声明、复合字面量 | **必须拆**；优先在 `.ct` 里提取局部名/helper 降嵌套，其次改 emitter 的打印策略 |

**R3（修改位置）**：只改 `selfhost/ct-ast/**/*.ct`（或 emitter 的打印代码）；
**禁止**直接编辑 `bootstrap/**` 求绿；生成物统一由 `selfhost/gen-seed.sh` 重生成并提交。

**R4（不静默增长）**：任何改动 `selfhost/**` 或 emitter 的提交，必须在交付报告里给
改动文件的 `code` 计数 before → after。**增加**必须写明理由并由 REVIEW 签字；
[readability-120-baseline.tsv](readability-120-baseline.tsv) 的 `target` 是冻结上限，
切片只能持平或下调，不得上调。SH-123 的两个主目标（`Symbols.c`、`EmitExpr.c`）只降不升。

**R5（行为先于行数）**：拆行不得改变求值顺序、括号语义、诊断文本、用户语料生成 C 的字节、
ABI 或 seed 不动点。每片按 card §7.2 验收：`CT_C_BOUNDARY=allow check-goldens-ast` 25/25、
`check-ast` 0 失败、`check-seed` 两轮逐字节（改 `selfhost` 时）。

**R6（禁止 minify）**：不得为过线删空格/括号、合并语句、缩短命名、用宏藏结构、把多行压成一行。
生成 C 可读性优先于行数；本规则不设“清零”目标，`target` 只是防增长。

## 3 基线（S1a 起，`cccb4c3a`；下表为 S1c2 后的当前值）

| 范围 | `all` | `code`（治理） | target |
| --- | ---: | ---: | ---: |
| `bootstrap/ct-ast/*.c`（73 文件） | 2,930 | **2,877** | ≤ 2,877 |
| `bootstrap/ct-ast/*.h`（75 文件） | 74 | **74** | ≤ 74 |
| 全部生成 C（148 文件） | 3,004 | **2,951** | ≤ 2,951 |

> 上表是 **S1c2 后的当前值**（S1a 基线为 `.c` all 2,935 / code 2,882，合计 3,009 / 2,956），
> TSV 随每片按 R4 刷新。S1b 后 `.c` 为 all 2,934 / code **2,881**，合计 all 3,008 /
> code **2,955**（`Pkg.c` 115 → 114）；S1c2 后 `.c` 为 all 2,930 / code **2,877**，
> 合计 all 3,004 / code **2,951**（`Symbols.c` 76 → 73、`Parser.c` 370 → 369，
> target 同步下调）。

前 12 个 `code` 超长行文件（完整 148 行见 TSV）：

| 文件 | `all` | `code` | target |
| --- | ---: | ---: | ---: |
| `bootstrap/ct-ast/Parser.c` | 370 | 369 | 369 |
| `bootstrap/ct-ast/Expr.c` | 343 | 343 | 343 |
| `bootstrap/ct-ast/Stmt.c` | 231 | 231 | 231 |
| `bootstrap/ct-ast/EmitExpr.c` | 172 | 171 | 171 |
| `bootstrap/ct-ast/Module.c` | 150 | 149 | 149 |
| `bootstrap/ct-ast/TypeCheck.c` | 120 | 119 | 119 |
| `bootstrap/ct-ast/Lower.c` | 116 | 116 | 116 |
| `bootstrap/ct-ast/Pkg.c` | 115 | 115 | 115 |
| `bootstrap/ct-ast/EmitDecl.c` | 88 | 87 | 87 |
| `bootstrap/ct-ast/ExprTypeParse.c` | 86 | 85 | 85 |
| `bootstrap/ct-ast/StmtMatch.c` | 74 | 73 | 73 |
| `bootstrap/ct-ast/Symbols.c` | 74 | **73** | 73 |

`Symbols.c` / `EmitExpr.c` 的冻结基线是 **76 / 171（`code`）**，与 card §6 E-V3-9b 的
REV 结论一致；S1c2 把 `Symbols.c` 降到 **73**，`EmitExpr.c` 仍 171。issue 与 card §7.1 写的 `54 / 159` 是更早的引用值；本 HEAD 实测为
76 / 171（`all` 77 / 172），按较严的实测值冻结，并在 SH-123 处置段登记这一差异。
历史提交 `981f2ee9`、`233727d5`、`cbdf359c` 的 `Symbols.c` 也已是 75–76 行，
`EmitExpr.c` 为 170–172 行，说明 54/159 不是本分支可达的计数口径。

## 4 片记录

### 4.1 S1a：规则与基线（2026-11-29）

- 交付：本文件 + [readability-120-baseline.tsv](readability-120-baseline.tsv)（148 行快照）；
  `dogfooding` §3.8.2 与 SH-123 处置段交叉引用。
- 生成 C：**未改**（未动 `selfhost/**`，不重生成 seed）；`bootstrap/**` 字节不变。
- 门禁：`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；`check-ast` 见片末报告；`check-docs` 绿。

### 4.2 S1b：D3 `snprintf` 一组（2026-11-29）

**改完（7 项）**：`Pkg.h.ct` 的 `index_row_check` 把 `kind` 出参从 `char *kind, size_t kcap`
改为 `const char **kind`，7 处 `snprintf(kind, kcap, "%s", "…")` 改为直接借用字面量；
3 个调用点同步（`pkg_index_lookup` 的 `bestkind` 改 `const char *`，`ct index verify`
与 `ct_pkg_index_refresh` 的 `kind` 改 `const char *` 并初始化）。旧 `kcap = 32` 下
7 个字面量都短于 32 字节、不会被截断，因此写入 `kind` 的字符串与 `index_err_add` /
`fprintf` 输出逐字不变；`test/pkg` 165/0。

| 文件 | S1a 基线站点 | 处置 |
| --- | --- | --- |
| `Pkg.h.ct` | L3632 L3637 L3642 L3648 L3655 L3660 L3665 | **改完**：`kind` 借用字面量（7 → 0） |

**不改（59 项，逐项给理由）**：

| 文件 | 站点（S1b HEAD 行号） | 形态 | 不改理由 |
| --- | --- | --- | --- |
| `Pkg.h.ct` | L297 L322 L341 L350 | `vsnprintf` fmt 透传 | 动态增长/长度探测；保留下界由调用方决定 |
| `Pkg.h.ct` | L2147 L2407 L4400 | `ct.lock` 追加 | `ct.lock` 字节冻结（R4 已判），整行拼装 + 动态扩容 |
| `Pkg.h.ct` | L1490 L2585 L5211 | 调用方 `out`/`cap` | 契约就是写入调用方缓冲并返回溢出/长度；换 API 会改调用方 |
| `Pkg.h.ct` | L3100–L3103 | 配置键 → `TEXT_LIMIT` 字段 | 定长配置字段；改指针会去掉截断行为 |
| `Pkg.h.ct` | L3266–L3268 | 版本 / tag / sha → 定长行 | 同上（字段由 cp 行布局决定） |
| `Pkg.h.ct` | L3775 L3800 L3801 L3810 L3811 L3839 | lookup 暂存 / 返回缓冲 | 行缓冲由 `g_pkg.row()` 管；换借用文本只是换一种缓冲，不减样板 |
| `Pkg.h.ct` | L4268 | `IndexRow.tag` 64B | 索引格式冻结，保留 "tag is too long" 诊断 |
| `Pkg.h.ct` | L4635 L4642 L4920 L5430 L5436 L5439 | `LockRow` / `LockParsedRow` 字段 | lock 读侧从行截断拷贝；改指针会去掉 32/80 字节上限、改变超长列行为 |
| `Pkg.h.ct` | L5165–L5170 | manifest 解析局部 `char[]` | 与 `TEXT_LIMIT`/`sizeof` 绑定，属容量类（S1a-0） |
| `Symbols.h.ct` | L1607 L1658 L1833 L2299 L2317 L2349 L2427 L2438 L2547 L2562 L2572 L2576 L2800 | buffer 形态 API（`out`/`cap`） | 与 `*_text` 形态成对；调用方/诊断/返回语义约束；R3 已判 15/15 不改（死 buffer 形态删除属独立死代码清理片，不混进 S1b） |
| `Symbols.h.ct` | L3129 L3130 L3153 L3306 L3309 L3349 L3441 L3442 L3653 | `char[MAX_TEXT]` / `char[1024]` 行 | 容量类（S1a-0 C2p）保留定长行；改 pool 文本属 C2n 范畴 |
| `Symbols.h.ct` | L3513 L3519 | `"struct %s%s"` → 调用方 `out` | 8 个调用点传 `CAP_LIMIT`/`TEXT_LIMIT` 就地拼接；text 化要 8 点重排换 2 站点 |

**前后计数**：

| 指标（`grep -rho 'snprintf('` 卡口径含注释/`vsnprintf`；括号内为实际调用） | S1a 基线 | S1b 后 |
| --- | ---: | ---: |
| `Pkg.h.ct` | 43（42） | **36（35）** |
| `Symbols.h.ct` | 24（24） | 24（24） |
| 全仓 `selfhost/ct-ast/**/*.ct` | 292 | **285** |
| `bootstrap/ct-ast/Pkg.c` `code` 长行 | 115 | **114** |
| `Symbols.c` / `EmitExpr.c` `code` 长行 | 76 / 171 | 76 / 171 |

发射 C 行数（自举 `.c`）：98,785 → 98,787（+2，两个 `kind = ""` 初始化）；
`p88_metrics` 的 live pin 已同批校准。门禁：`check-seed: OK`（73 .c + 75 .h，两轮逐字节 +
手改负例红）、`CT_C_BOUNDARY=allow check-goldens-ast` **25/25**、`check-ast` **1786/0/6**、
`check-warnings` **629/0**、`test/pkg` **165/0**、`check-docs` OK、`g1/g6/g8` OK。

### 4.3 S1c：D2 `realloc` 表一组（funcs / vars / structs）（2026-11-29）

**结论：冻结的 S1c 交付物在 card §7.1 冻结之前已经落地**（S8B-REM-1 R5/R6/R7），
当前树里 `funcs` / `vars` / `structs` 三表都是 `Vec<T>` 行块，已无裸指针 + 容量，
也没有并行数组。本片**不再改代码**：逐项核验 + 登记 D2 残余；生成 C 与 seed 逐字节不变，
`realloc(` 计数 87 → 87（三表自己的 −9 已记在 R5/R6/R7）。

| 表 | 落地提交 | 当前形态 | realloc（该提交） |
| --- | --- | --- | ---: |
| funcs | R5 `9a0312a0` | `Symbols.ftab → FnTable{ Vec<struct Fn> }`；`nfunc` 是 live count | 96 → 92 |
| vars / scope | R6 `3026f9bb` | `vtab → VarTable{ Vec<struct Var> }`；`sstack → ScopeStack{ Vec<int> }` | 92 → 90 |
| structs / fields | R7 `233727d5` | `stab → StructTable{ Vec<struct StructDef> }`；`nstruct_inst` 是计数，不是并行数组 | 90 → 87 |

核验（本 HEAD）：

```sh
grep -n 'struct FnTable\|struct VarTable\|struct StructTable' selfhost/ct-ast/frontend/sym/Symbols.h.ct
# 168: struct FnTable { Vec<struct Fn> rows; }
# 257: struct VarTable { Vec<struct Var> rows; }
# 460: struct StructTable { Vec<struct StructDef> rows; }
grep -n 'ftab->rows\|vtab->rows\|sstack->rows\|stab->rows' selfhost/ct-ast/frontend/sym/Symbols.h.ct
# 1130/1253/1268/1861：.len() / .push() / .at()；无一条 realloc
```

**D2 残余（Symbols 的 20 处 `realloc(`，全部逐项登记）**：

| 站点 | 表 / 用途 | 形态 | 本片处置 |
| --- | --- | --- | --- |
| L1304 | `types`（TypeRow） | 原子行块 | 不改：单块增长；`Vec` 包装只替换 realloc 调用 |
| L1326 | `ginsts`（GenericInst） | 原子行块 | 不改：同上 |
| L1345 | `closures`（Closure） | 原子行块 | 不改：同上 |
| L1364 | `taliases`（TypeAlias） | 原子行块 | 不改：同上 |
| L1383 | `gtaliases`（TypeAlias） | 原子行块 | 不改：同上 |
| L2012 | `traits`（Trait） | 原子行块 | 不改：同上 |
| L2036 | `traits[ti].m`（MethodSig） | 嵌套行块 | 不改：同上 |
| L2063 | `traits[ti].m[mi].ptype` | **并行对**（type + ann） | 不改（本片）：唯一剩余并行对，两列在同一 ensure 里依次 realloc；改行块要动 53 + 25 个读写站点，超出 S1c 冻结范围，登记为 D2 残余 |
| L2069 | `traits[ti].m[mi].pann` | 同上 | 同上（与 L2063 同一 ensure） |
| L2088 | `meth`（MethAnn） | 原子行块 | 不改：单块增长 |
| L2108 | `meth[mi].pann` | 嵌套数组 | 不改：每行一条 annotation 缓冲 |
| L2463 | `aliases`（AliasRow） | 原子行块 | 不改：S8b D2 已由并行三列合成行块 |
| L2506 | `bares`（BareTypeRow） | 原子行块 | 不改：同上 |
| L2986 | `g_tmpls`（StructTmpl） | 全局行块 | 不改：单块增长 |
| L3004 | `g_insts`（StructInst） | 全局行块 | 不改：同上 |
| L3235 | `g_impls`（StructImpl） | 全局行块 | 不改：同上 |
| L3551 | `g_adts`（ADT） | 全局行块 | 不改：同上 |
| L3586 | `g_adts[].variants` | 嵌套行块 | 不改：每 ADT 一条变体表 |
| L3612 | `g_adts[].variants[].fields` | 嵌套行块 | 不改：每变体一条字段表 |
| L3750 | `a[adt].tparams` | 嵌套指针数组 | 不改：每 ADT 一条模板参数名表 |

除 L2063/L2069 这一对之外，其余 18 处都是“一个 `ensure_*_capacity` 只动一个行块”，
不存在旧 D2 的“第二次 realloc 失败后并行块不同步”问题；转 `Vec<T>` 只会把 realloc
调用搬进 `Vec`，不改错误路径与生成行为，因此本片不做，留作后续 D2 清理片的输入。
**S1c2（§4.4）已把 L2063/L2069 这一对迁成 `Vec` 行块，该对残余清零。**

**前后计数**：`realloc(` 全仓 87 → 87（本片 0 代码改动；三表 −9 见上表）；
`snprintf(` 285 → 285；`code` 长行 `.c` 2,881 / `.h` 74 不变；发射 C 98,787 字节不变。
门禁：`check-seed: OK`（两轮逐字节 + 手改负例红）、`CT_C_BOUNDARY=allow check-goldens-ast`
25/25、`check-docs` OK、`g1/g6/g8` OK。

### 4.4 S1c2：D2 `ptype` / `pann` 行块（2026-11-29）

**改动**：`frontend/sym/Symbols.h.ct` 把 `MethodSig` 的两条并行数组
`const char **ptype` + `char *pann`（以及容量字段 `pcap`）改成
`struct MethParam { const char *type; char ann; }` 的 `Vec` 行块——
`MethodSig.pset` 指向 `struct MethParamSet { Vec<struct MethParam> rows; }`，
`nparams` 仍是 live count；`ensure_meth_param_capacity` 只按需 push 零行，
原有 CAP_LIMIT / OOM / 越界消息不变，该表的两处 `realloc` 归零。

- 布局：与 S8b R5 的 `FnParamSet` 同形；`MethParam` / `MethParamSet` 都非 pub，
  只出现在本单元 `.c`，生成的 `Symbols.h` 只有前向声明（`Vec` 定义不进头）。
- 行搬移只搬句柄：`traits` 或 `traits[ti].m` 增长时 memcpy 行只带走 `pset`
  指针；泛型实例克隆先 detach 再逐行深拷贝（`fn_copy_row` 同形），替换只写
  实例自己的行。
- 读写点：新增 `MethodSig::type_at` / `ann_at` / `has_params` / `set_param`，
  11 个源文件的 53 + 25 个引用站点改走访问器（issue 口径；其中 `MethodSig`
  直接读写 45 + 21 处，其余为声明/注释同步）；原来的 `!m->ptype` /
  `!m->ptype[0]` 空行判断由 `has_params()` 承接。
- 语义：`nparams` 计数、容量上限与失败路径不变；参数顺序、`ref`/`out` 槽位与
  诊断文本不变。

**前后计数**：

| 指标 | S1b 后 | S1c2 后 |
| --- | ---: | ---: |
| 全仓 `realloc(` | 87 | **85**（`Symbols` 20 → 18；该表 2 → 0） |
| 全仓 `calloc(` | 52 | 53（每个 `MethParamSet` 一个） |
| 全仓 `snprintf(` | 285 | 285 |
| 源码 LOC（`selfhost/**/*.ct`） | 82,647 | 82,717（+70） |
| `Symbols.h.ct` LOC | 3,857 | 3,922（+65） |
| `bootstrap/ct-ast/Symbols.c` `code` 长行 | 76 | **73** |
| `bootstrap/ct-ast/Parser.c` `code` 长行 | 370 | **369** |
| 全部生成 C `code` / `all` | 2,955 / 3,008 | **2,951 / 3,004** |
| 发射 C 行数（仅 `.c`） | 98,638 | 99,149（+511） |

生成 C 的行为不变：`CT_C_BOUNDARY=allow check-goldens-ast` **25/25**（用户语料逐字节）、
`check-seed` 两轮逐字节 + 手改负例红、`check-ast` 除本片同步校准的 `p88_metrics`
live pin 外无新增失败（pin 更新后 9/0）。`bootstrap/**` 由 `gen-seed.sh` 重生成，
未手改。
