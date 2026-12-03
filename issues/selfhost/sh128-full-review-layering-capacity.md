# SH-128 · 全项目评审：前后端分层与容量表硬边界

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（分层、内存/表容量；行为保持） |
| 定性 | 架构债 / 静默截断风险 |
| 严重度 | Medium（P2；FR-13 为健壮性） |
| 锚点 | `a00c8037`；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-12/13；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.5**（架构批） |
| 负责人 | ARCH（分层）；DEV（容量表）；REV（边界复核） |
| 依据 | frontend→backend 40 处（32 个 parse 单元依赖 `Memory`）；backend→frontend 178 处；70 个文件级 static 单例；`g_cycle_adj[256][64]` 超限静默截断 |
| 关联 | [SH-126](sh126-selfhost-large-unit-split-backlog.md)、[SH-127](sh127-full-review-giant-functions-lir-mirror.md) |

## 1 范围

1. **FR-12 分层**：建立共享 `Memory`/`MapTable` 低层模块与 `ParseContext`；禁止 parse 单元直接依赖 backend singletons；逐步减少文件级 static 单例（先列清单，不一次性改）。
2. **FR-13 容量表**：`g_cycle_adj[256][64]` 超出时不静默截断——至少 `fail_at`/诊断；`own_*[4096]` 已 fail 但要给可操作错误。动态化（`Vec`/hash）列为后续 hotfix，先保证不误判。
3. **FR-15 待证**：`bool` 原样发射是否依赖 `<stdbool.h>` 尚无 PoC；若评审方补证成立，并入本卡 P3，不单独立案。

## 2 处置

- 先做 FR-13 的“超限不静默”：改判定为硬错/告警，加夹具；动态化后做。
- FR-12 先产出依赖清单与允许方向，再改一两个 parse 单元；每步保持行为与生成 C 不变。
- 不把 SH-126 的拆分与分层混成一批；SH-126 先拆单元，SH-128 再收窄依赖。

## 3 验收

- 构造 >256 模块 / >64 出边的循环依赖图，编译返回诊断而非静默漏检；正常图不受影响。
- 分层方向清单入文档；新增 frontend→backend 例外必须有注释/卡号。
- `check-all.sh`、`check-seed.sh` 全绿；生成 C 逐字节不变。

## 4 依赖与风险

- FR-12 与 SH-126/SH-127 共用文件，按 SH-126 → SH-127 → SH-128 顺序合并。
- 容量动态化可能影响 seed 内存与性能，需先测 50k/深嵌套基线。

## 5 DEV 处置（2026-12-03）

> `status` 字段不动（维持 `open`）：本节是 DEV 的 `fixed` 主张与证据，等待 REV
> 独立复核。工作树 `.temp/wt-sh128`，分支 `issue/sh128`；基线 `1702d54e`；
> 版本仍 `1.2.4`（无 bump、无 tag、未 push）。

### 5.1 S1 FR-13：容量窗口不静默 + own 上限可操作

- 红：`4feb1384`（`test/ast/p128_capacity.sh` + `check-ast` 挂载，baseline
  `1702d54e` 归档运行）：
  - 300 个 struct 行、环在 S280 <-> S281：`exit 0`，无任何诊断；
  - 单 struct 第 65 条 `Box<X>` 出边（唯一的环经该边闭合）：`exit 0`，无诊断；
  - `ct check` 同一输入：`exit 0`，JSON 无 finding；
  - `leaks = error` 包：`exit 0` 且写出 `prog.c`（截断的分析冒充了权威结果）；
  - 4097 条 `own`/`borrow`：`exit 1`，但只有 `too many owned variables`。
- 实现：`fecfc016`。
  - `Module::cycle_check`：`nstructs > CYCLE_ROWS` 时记 **W-MEM-007**
    （kind 16），指向第一个未分析行并报实际声明数；出边超 64 时每行记一次、
    点名 struct；>256 行是合法程序，默认仍是 warning（exit 0），但
    `ct check` / `leaks = error` 按既有策略升为 error，截断的分析不再能通过
    "无环"结论；
  - `Diag` 新增 kind 16 的记录、文本/JSON 发射（`cycle_analysis_limit`）、
    `--diag-codes` 的 `W-MEM-007`，以及 `leaks = error` 的升级集合；
  - `Memory::mark_owned` 与 `ParseSupport` 的 borrow 入口共用可操作文案：
    `too many owned or borrowed declarations: the ledger holds at most 4096
    entries in one unit; split the unit into smaller ones`。
- 绿证（本提交编译器，seed 已重生）：
  `p128_capacity: OK`（8/8），`p82_cycle` / `p82_errors` 全绿；
  1,715 份 `.ct` 语料基线 vs 本提交：`output_diffs=0 stderr_diffs=0 c_diffs=0`
  （正常图零回归，语料仍只有 `p81_box/cycle.ct` 一个 finding）。

### 5.2 S2 FR-12：依赖方向清单 + 两个 parse 单元收窄

- 红：`1977112f`（`tools/layering_check.py` + `test/ast/p128_layering.sh` 挂
  `check-ast`，baseline `fecfc016` 归档运行）：
  `parse->Memory 28 unit(s) (budget 26)`，`frontend/parse has 28 units ...`，rc=1。
- 实现：`0bc3f74e`。
  - `docs/design/sh128-layering.md` 落方向清单：四层允许方向、`frontend/module`
    12 行构建驱动缝、26 个 parse→Memory 单元、`backend→frontend` 178 行逐目标
    分解（Symbols 92 / MapTable 28 / TypeCheck 13 / Unit 13 / Lexer 10 /
    parse::Expr 9 / SymbolsTypeText 7 / parse::ExprTypeText 6）、29 单元 / 74 个
    文件级状态符号清单；新增例外须登记 + import 行带 `SH-128` 标记。
  - 只改 2 个 parse 单元：`ExprTry.h.ct` / `ExprTypeText.h.ct` 删除死
    `import backend::mem::Memory;`（两个单元内除 import 行外无任何 Memory
    引用）。第三个死 import（`StmtRangeText.h.ct`）按"不一次性大改"留给下一片。
  - 棘轮：`frontend→backend` 40 → 38 行，parse→Memory 28 → 26 单元，
    `backend→frontend` 178 行不变。
- 绿证：`p128_layering: OK`；编译器 C 树 delta 只有这 2 个单元的 `.c/.h`
  各少一行 `#include "Memory.h"`；同一 1,715 份语料 `0/0/0` 差异；
  `p88_metrics: 9 passed`（发射 C 105650 -> 105648，仅编译器自身源码）。
- 实测口径修正：评审 FR-12 写"32 个 parse 单元依赖 `Memory`"，按 baseline
  import 行实测是 **28 个单元**（40 行 = 28 parse + 12 module 缝）；文档与
  工具以源码实测为准。

### 5.3 FR-15：bool/stdbool PoC 复核

PoC 成立（不是实现缺陷，仍是文档项；本片不改代码）：

```console
$ ct-ast bool_strict.ct -o bool_strict.c      # struct P { bool ok; } 无 #include
$ cc -std=c99 -Wall bool_strict.c -o bool_strict.bin
bool_strict.c:6:5: error: unknown type name 'bool'      # rc=1
$ ct-ast bool_allow.ct -o bool_allow.c        # 有 #include <stdbool.h>，未加 allow
bool_allow.ct:1:1: error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h
$ CT_C_BOUNDARY=allow ct-ast bool_allow.ct -o bool_allow.c
$ cc -std=c99 -Wall bool_allow.c -o bool_allow.bin && ./bool_allow.bin; echo $?
0
```

生成的 C 原样写 `bool`、默认不注入 `<stdbool.h>`；`#include` 需
`--c-boundary=allow`（或 shim），与 `docs/language-spec.md` §4.23 的注记
（"strict `.ct` 禁止 `#include`，因此 `bool`/`true`/`false` 需由 shim 提供"）
一致。结论：PoC 成立，按评估留在 P3 文档项，不并入实现改动。

### 5.4 门禁

- `bash selfhost/check-all.sh`：**OK (9 hard gates green)**
  - gate 1 L0：165 passed；gate 8 AST：**1822 passed, 0 failed, 6 skipped**；
  - gate 9 warnings：**633 ok, 0 failed**；gate 10 semantics：OK (24)；
  - gate 11 docs：OK（62 diagnostic code(s)）；gate 12 goldens：**25/25**；
  - gate 13 seed：**OK（73 .c + 75 .h，两轮逐字节一致，手改负例红）**；
  - gate 14 security：10 PASS；codegen quality（soft）：15 corpus PASS。
- `bash tools/check.sh g0/g1/g6/g8`：全部 OK（g1 77 卡；g6 400 issues；
  g8 PN-2 coherence，版本仍 1.2.4）；p88 metrics：9 passed。
- seed 重生只含 S1/S2 对应文件；`bootstrap/MANIFEST.sha256` 同步。

### 5.5 边界与未覆盖

- 动态化容量表（`Vec`/hash）不在本片：本片只保证超限不静默；`>256` 行仍只
  分析前 256 行，但会明确报告"未分析"。
- 未搬移 SH-126 的任何单元；未改用户 ABI / 命名 / 既有诊断文本；唯一新增
  文本是容量诊断 W-MEM-007 与 own 上限的可操作错误（issue §1 允许）。
- `backend→frontend` 178 行未减：shared 层下移 `Memory`/`MapTable` 与
  `ParseContext` 是后续片；本片只把棘轮钉住并删两个死 import。
- 未逐字节对比 CLI 选项组合（沿用 SH-127 的口径：语料 + 模块入口 + seed
  两轮）；`leaks = error` 的升级是本片的有意行为变化，需 REV 确认。

## 6 REV 复核与关闭（2026-12-03，EDITOR/REQ 落账）

- 复核报告：[2026-12-03-sh128-rev.md](../../docs/reviews/2026-12-03-sh128-rev.md)（REV 只读，
  HEAD `1750f814`，基线 `1702d54e`）。
- 结论：**`REV: 通过`**。A1–A9 逐条通过：`p128_capacity` 8/8；W-MEM-007 文本 / JSON /
  `--diag-codes` 三路一致；4097 条 `own` 超限给可操作错误；1,715 语料生成 C `0/0/0`；
  `p128_layering` OK、`parse→Memory 28→26`、`frontend→backend 40→38`；REV 用
  `1702d54e` 归档复跑红证（1 ok / 7 FAIL / exit 1）后 HEAD 转绿。
- 红证：`4feb1384`（容量不静默）、`1977112f`（分层棘轮）；实现 `fecfc016` / `0bc3f74e`；
  baseline 为 HEAD 祖先，由 REV 独立核验。
- **剩余边界（如实登记，不阻断本条）**：① 容量表未动态化——`>256` 行仍只分析前 256 行，
  但明确报告“未分析”，不再冒充无环结论；② `backend→frontend` 178 行未减，shared 层下移
  `Memory`/`MapTable` 与 `ParseContext` 留后续片；③ `StmtRangeText.h.ct` 的第三个死 import
  按“不一次性大改”保留；④ `leaks = error` 的升级是本片有意行为变化，经 REV 复核确认；
  ⑤ 未逐字节对比 CLI 选项组合（沿用 SH-127 口径：语料 + 模块入口 + seed 两轮）。
- 状态变更：`open` → `verified`（依据上述独立复核；DEV 处置段保留为历史记录）。

## 6 后续：v1.2.6 回归修复（2026-12-04，DEV，基线 `bc9b62c69`）

> §5 的 `fixed` 主张与 `verified` 状态保持不动；本节记录 v1.2.6 暴露的回归与修复。
> 未改版本/tag，未 push。

### 6.1 问题

v1.2.6 的 `CYCLE_ROWS=256` 窗口把“截断”变成 `ct check` 的 error。合法的大程序
（300 行无环 struct）因此退出 1；`perf-sec08` 的三档 12.5k/25k/50k 输入全部在
倍率断言前失败（[TEST-29](../../issues/testing/test29-perf-sec08-threshold.md) §7.2）。

### 6.2 修复

- 红：`148947ea2`（`test/ast/p128_capacity.sh`，baseline 归档运行）。
- 实现：`69f488aa8`。
  - 删除 `g_cycle_adj[256][64]` / `g_cycle_nout[256]`，改为按 `nstructs` 精确
    分配的 `start[]`/`len[]` 段表 + 按需 `realloc` 倍增的边池；无 `Box<X>` 边的
    程序不分配边池；
  - 行数不再有窗口；每 struct 64 条出边的窗口保留，W-MEM-007（kind 16）与
    `ct check` / `leaks = error` 的升级策略不变；
  - 分配失败报 `cycle_analysis_limit`，不静默截断；
  - `docs/diagnostics/codes*.md` 的 W-MEM-007 文案同步（行窗口移除）。

### 6.3 绿证

```console
$ sh test/ast/p128_capacity.sh .temp/tmp/ct-new
p128_capacity: OK

$ sh test/security/perf-sec08.sh .temp/tmp/ct-new
sec08 check 12500: median 0.051s
sec08 check 25000: median 0.100s
sec08 check 50000: median 0.203s
sec08 ratios: t25/t12.5 = 1.96x, t50/t25 = 2.02x
security/sec08: OK

$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

正常图的环诊断逐字不变；1,715 份语料无回归由 `check-ast` 覆盖。
