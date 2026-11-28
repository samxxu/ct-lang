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

## 3 基线（2026-11-29，HEAD `cccb4c3a`）

| 范围 | `all` | `code`（治理） | target |
| --- | ---: | ---: | ---: |
| `bootstrap/ct-ast/*.c`（73 文件） | 2,935 | **2,882** | ≤ 2,882 |
| `bootstrap/ct-ast/*.h`（75 文件） | 74 | **74** | ≤ 74 |
| 全部生成 C（148 文件） | 3,009 | **2,956** | ≤ 2,956 |

前 12 个 `code` 超长行文件（完整 148 行见 TSV）：

| 文件 | `all` | `code` | target |
| --- | ---: | ---: | ---: |
| `bootstrap/ct-ast/Parser.c` | 371 | 370 | 370 |
| `bootstrap/ct-ast/Expr.c` | 343 | 343 | 343 |
| `bootstrap/ct-ast/Stmt.c` | 231 | 231 | 231 |
| `bootstrap/ct-ast/EmitExpr.c` | 172 | 171 | 171 |
| `bootstrap/ct-ast/Module.c` | 150 | 149 | 149 |
| `bootstrap/ct-ast/TypeCheck.c` | 120 | 119 | 119 |
| `bootstrap/ct-ast/Lower.c` | 116 | 116 | 116 |
| `bootstrap/ct-ast/Pkg.c` | 115 | 115 | 115 |
| `bootstrap/ct-ast/EmitDecl.c` | 88 | 87 | 87 |
| `bootstrap/ct-ast/ExprTypeParse.c` | 86 | 85 | 85 |
| `bootstrap/ct-ast/Symbols.c` | 77 | **76** | 76 |
| `bootstrap/ct-ast/StmtMatch.c` | 74 | 73 | 73 |

`Symbols.c` / `EmitExpr.c` 的冻结基线是 **76 / 171（`code`）**，与 card §6 E-V3-9b 的
REV 结论一致。issue 与 card §7.1 写的 `54 / 159` 是更早的引用值；本 HEAD 实测为
76 / 171（`all` 77 / 172），按较严的实测值冻结，并在 SH-123 处置段登记这一差异。
历史提交 `981f2ee9`、`233727d5`、`cbdf359c` 的 `Symbols.c` 也已是 75–76 行，
`EmitExpr.c` 为 170–172 行，说明 54/159 不是本分支可达的计数口径。

## 4 片记录

### 4.1 S1a：规则与基线（2026-11-29）

- 交付：本文件 + [readability-120-baseline.tsv](readability-120-baseline.tsv)（148 行快照）；
  `dogfooding` §3.8.2 与 SH-123 处置段交叉引用。
- 生成 C：**未改**（未动 `selfhost/**`，不重生成 seed）；`bootstrap/**` 字节不变。
- 门禁：`CT_C_BOUNDARY=allow check-goldens-ast` 25/25；`check-ast` 见片末报告；`check-docs` 绿。

### 4.2 S1b：D3 `snprintf` 一组

见提交与 SH-123 处置段；片末在此追加 `Pkg` / `Symbols` 的 `snprintf` before → after 与逐项表。

### 4.3 S1c：D2 `realloc` 表一组

见提交与 SH-123 处置段；片末在此追加 `funcs` / `vars` / `structs` 的迁移/不改证据。
