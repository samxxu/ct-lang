# SH-195 · 狗粮化 D2/D3/D4 剩余（方法体 C 形态降级）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost 语义层（Symbols 大表 / 命名构建 / 判别式） |
| 严重度 | P2（AI 语料 C 味最大存量；以 SH-194 棘轮冻结防恶化） |
| 状态 | **verified** |
| 触发 | **S7 后队列（2027-07-06 起与 LANG-62 实施并列定序）**；M0 签收 / C0 复核时排窗（[D-095](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-095.md)）；定序已并入 [S7 后队列定序草案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-oo-queue-ordering.md) P3 波次（D4→D3→D2） |
| 锚点 | `17deab1cd`，2026-12-13 |
| 来源 | [dogfooding.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md) §3.6 剩余 + 独立分析报告建议一 |

## 范围（2026-12-14 评审 DG-16 刷新，锚点 `68c345c71`）

- **D2 大表容器化剩余**：全树干净 `realloc(` **94** 处（38 文件）；Symbols 实为 **15** 处（1 处 `rows_ensure` + 14 直调 = 27 个增长点，旧估"约 34"不准；注：D-045 有意保留 6 个 row 数组走裸数组避免头文件 Vec 符号发射）；次簇 EmitWriters 7、Expr/StmtMatch 6、MapBuild/PkgLock 5；
- **D3 命名构建剩余**：干净 `snprintf(` **269** 处（grammar 135 占 50%，StmtMatch 43/Parser 29 居首）；与 `strcmp` 1,442→`Str::eq` 合并计 AI 语料收益；
- **D4 判别式剩余**：干净 `match (` **29**（旧 83 系注释/字符串虚报）vs `else if` **755**（其中 737 个 `kind ==/!=` 标签比较）；最大目标 EmitWriters 113、Expr 65、Parser 52、Stmt 43；
- **语料评分基线**（方向 H）：热路径 953 函数均分 5.56/10、0 个 ≥9 分（String/Map/Option/Result 热路径零采用）——最差域 build_pkg 4.75，作优先级排序依据。

## 排期裁定（USER 2026-12-13；2026-12-16 按前移预案提前）

不挤占已批准窗口；**正式窗 03-09～04-24**（2026-12-16 撞车修正：初版 02-23～04-10 与 1 月已批准窗（SH-170～174/LANG-65/SH-189，02-07～08 止）双重订占，为 LANG-73 迁移批次（02-09～03-06）让位顺延——见 [定序](https://github.com/samxxu/ct-governance/blob/main/docs/planning/post-oo-queue-ordering.md) 撞车修正注记）——D4（03-09 起）→ D3（按模块切片）→ D2（压轴，依赖 SH-201 01-13～16 快赢包内先清）。与 [SH-194](sh194-libc-ratchet-gate.md) 棘轮配合——存量冻结、增量有序清。

## 验收

- D2：按 [D-83](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) 射程——A 档元素数组容器化清零；B 档按 [D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md) / M2–M5 挂账，C 档字节缓冲归 D3/Str 线；挂账位点 tagged-exception，SH-230 度量同步（2026-12-26 D-83；battle A 的绝对归零口径已被其修订）；
- D3：`snprintf` 归零（SH-194 口径），命名输出逐字节不变；
- D4：**D4a 源码形态**——判定核心改 `match`（16 域 `switch=0`）、行为不变、seed 两轮逐字节、`check-all` 绿；**D4b 载荷 ADT/match 语义未完成**（`synthetic_match_cast=63`、`payload_adt_enums=0`、`payload_match_arms=0`），由 [LANG-80](../lang/lang-80-d4b-payload-adt-match.md) 承接（[D-109](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-109.md) C′）。

## D-83 射程裁定（2026-12-26，USER 批）

- D2 射程改为**元素数组**（`Vec<T>` 语义等价的增长点）；字节缓冲增长归 D3/Str 线；Arena 池本体按 [D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md) 永久射程外；TIR/LIR/Symbols stride 池行挂 M2–M5。裁定全文见 [task-dispatch D-83](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) 与 [dogfooding §2 D2 行](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)。
- A 档 14 处（D-83 列举）：StmtSwitch:133、Diag:165、Module:2759/2780/2806、PkgStore:371、Pkg:353/614、PkgMeta:249、SymbolsTypeText:350/390、ExprCallCheck:323、Parser:969/4329 → DEV 逐文件红→绿。
- 进度：A 已清 14（StmtSwitch 切片㉛、PkgStore 切片㉜、Diag 切片㉝、PkgMeta 切片㉞、Pkg seen 切片㉟、Parser seg 切片㊱、Pkg rows 切片㊲、Parser pend_fields 切片㊳、ExprCallCheck 切片㊴、Module incdirs 切片㊵、Module depu 切片㊶、SymbolsTypeText text rows 切片㊷、SymbolsTypeText rows_pool 切片㊸、Module units 表切片㊹）→ **A 余 0**；全树 `realloc` 18。
- **B/C 挂账已核定（2026-12-27 [D-84](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)）**：A 档 14 处全清（切片㊹，`29c342818`）；实测余 **18 处** = D-83 **显式** B6 + C10 + **D-83 漏列 2 处**（`Module.h.ct:2792`〔原 :2802，行号随 A 档切片偏移〕、`PkgIndex.type.ct:44`——均为定宽文本列）；机器标签 **B7/C11 = 18**（B7 含 Module，C11 含 PkgIndex）；tagged-exception（`ct-d2` 站点标签）+ hybrid libc-ratchet 已随切片㊺ 落地（分支 `issue/sh195-d2-tagging`）。

### D2 挂账台账附表（2026-12-27 D-84 核定，USER 批）

| 组 | 处数 | 位点（2026-12-27 实测锚点） | 解除路径 |
| --- | ---: | --- | --- |
| ① 永久豁免 | 1 | `ast/Arena.type.ct:217` | [D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md) (a) 冻结，tag 永久 |
| ② 池行随行 | 3 | `lir/LModule.type.ct:493` · `tir/TModule.type.ct:559` · `tir/TBuilder.type.ct:506`（`*slot, ncap*row`） | M2–M5 内嵌载荷 ADT 随行消失 |
| ③ 行池机制 | 2 | `symbols/Symbols.type.ct:95` · `build/AmalgamWriter.h.ct:88`（`next * size` 泛型 stride 行池） | 行池机制定型战役统一处理（M 线 / S8 sym 重构） |
| ④ 定宽文本列 | 2 | `pkg/PkgIndex.type.ct:44`（`INDEX_ERR_STRIDE`） · `build/Module.h.ct:2792`（`cap * MAX_TEXT`） | **惯用法豁免**（D-84：定宽列是 C 域正当形态，`Vec<char>` 语义不等价） |
| ⑤ 字节缓冲 | 9 | `pkg/PkgText.h.ct:169` · `pkg/PkgInstall.type.ct:1934` · `build/ModuleBoundary.type.ct:493` · `build/Cache.type.ct:127` · `lir/LowerExpr.type.ct:214` · `semantics/TypeInitRewrite.type.ct:377` · `source/Sh.h.ct:72/444/478` | D3/Str 线承接（Str builder 战役，SH-194 libc 棘轮姊妹项） |
| ⑥ 位标志 | 1 | `grammar/ParseSupport.h.ct:1810`（`flags.raw`） | **惯用法豁免**（D-84；改 bitset 属新战役，不立项） |
| **合计** | **18** | | **豁免 4（①④⑥）/ 随行 14（②③⑤）** |

> 行号锚点为 A 档全清后实测；②③ 随 M2–M5 / 行池战役推进会偏移，**以 `ct-d2` 站点标签为准**（标签在位点，门禁可查）。
> SH-230 同步：realloc 度量口径 = **元素数组 0 + 挂账 18（豁免 4 / 随行 14）**，只降不升棘轮以 `ct-d2` 标签计数为准。

- **切片㊺ A′ 落地（2026-12-27）**：18 个站点已加 `ct-d2` 标签（机器分类 B7/C11；D-84 账目分组为豁免 4 / 随行 14）；hybrid `libc-ratchet` 与 `tools/gates/d2-tags-baseline.tsv`（B7/C11，合计 18）已落；5 个 `.h.ct` census 行已更新；SH-230 五信号重跑 `63/32/2156/0/0`、未重钉。D-84（USER 批，2026-12-27）已以正式挂账台账吸收 D-83 名单勘误，battle `sh195-d2-tags` 判词要求的 D-109 不再另立；D2 按 A 档 14 已清 + 18 挂账收口，SH-195 仍因 D3/D4 保持 open。

## 处置（DEV，2026-12-22）

### D4 切片①·semantics 域（开工授权：D-62「SH-195 提前开工授权」）

- 红证（T-7）：`baseline: b4be0e099`，夹具 `test/gates/d4_semantics_switch.sh`
  - 命令：`sh test/gates/d4_semantics_switch.sh`
  - 原始输出：`FAIL d4_semantics_switch: semantics switch=1 (expected 0)`
  - 退出码：1
- 范围：`selfhost/ct-ast/semantics/OwnershipPlanner.type.ct` 的 `sb_autodrop` 处
  最后一个 `switch (k)`（`N_TERN | N_CAST | N_COMPOUND | N_BIN | N_CLOSURE`）改 `match`；
  `NodeKind` 已含这五个成员，判别式单读。
- 度量口径：`tools/dogfood_metrics.py --print` 的 `switch` 列（不是卡面旧口径的
  `else if` 计数）；本切片只动 semantics 域 1 处，其余 44 处属后续切片。

### 绿证（D4 切片①·semantics）

- 改动：`OwnershipPlanner.type.ct` 的 5-kind `switch` 改 `match`（`NodeKind.NK_TERN | NK_CAST | NK_COMPOUND | NK_BIN | NK_CLOSURE` + `_`），判别式单读
- `sh test/gates/d4_semantics_switch.sh` → `d4_semantics_switch: OK (semantics switch=0)`
- `tools/dogfood_metrics.py --print`：semantics 行 `switch` 1 → 0、`match` 10 → 11；基线已随批更新
- seed 重签：`bootstrap/ct-ast/OwnershipPlanner.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193710 → 193695）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- `bash tools/linux-verify.sh` → OK（dash wrapper + GCC 12 check-warnings 774 ok / 0 failed）
- `bash selfhost/check-all.sh` → 仅 `lang32/r2` 一项红，即 SH-226 既有缺陷（基线同样复现）
- 剩余 D4：44 处（emit 29 / tir 9 / lir 5 / grammar 1），后续切片

### D4 切片②·tir 域 3 处（红证）

- 红证（T-7）：`baseline: 0b983c535`，夹具 `test/gates/d4_tir_switch.sh`
  - 命令：`sh test/gates/d4_tir_switch.sh`
  - 原始输出：`FAIL d4_tir_switch: tir switch=9 (expected <= 6)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的三处 kind 判别
  （`top_decl` 的 `switch ((*ar->node(n)).kind)`、`vclass(k)`、`expr_kind(k)`）改
  `match ((NodeKind){ .tag = ... })`；判据为 tir 域 `switch <= 6`（切片里程碑，不是
  D4 全部完成）。

### D4 切片②·tir 域 3 处（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `top_decl` / `vclass` / `expr_kind` 三处 kind 判别改
  `match ((NodeKind){ .tag = k })`；`top_decl` 的判别式先落 `k = (*ar->node(n)).kind`
  （`match` 的判别式不能内嵌方法调用，见骨架限制）
- `sh test/gates/d4_tir_switch.sh` → `d4_tir_switch: OK (tir switch=6)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 9 → 6、`match` 0 → 3；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 等同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193695 → 193667）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- `bash tools/linux-verify.sh` → OK（dash wrapper + GCC 12 check-warnings）
- `bash selfhost/check-all.sh` → 仅 `lang32/r2` 一项红，即 SH-226 既有缺陷
- 剩余 D4：tir 6 处、lir 5 处、grammar 1 处、emit 29 处

### D4 切片③·tir `target()` 判别（红证）

- 红证（T-7）：`baseline: 7903398d9`，夹具 `test/gates/d4_tir_switch2.sh`
  - 命令：`sh test/gates/d4_tir_switch2.sh`
  - 原始输出：`FAIL d4_tir_switch2: tir switch=6 (expected <= 5)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的 `target()` 内的 `switch (k)`
  （N_CALL/N_MCALL/N_VAR/N_ADTCTOR/N_NEWOBJ）改 `match`；判据为 tir 域
  `switch <= 5`（切片里程碑）。

### D4 切片③·tir `target()`（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `target()` 内 `switch (k)` 改
  `match ((NodeKind){ .tag = k })`（CALL/MCALL/VAR/ADTCTOR/NEWOBJ + `_`）
- `sh test/gates/d4_tir_switch2.sh` → `d4_tir_switch2: OK (tir switch=5)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 6 → 5；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193667 → 193666）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 5 处、lir 5 处、grammar 1 处、emit 29 处

### D4 切片④·tir `expr_children()` 判别（红证）

- 红证（T-7）：`baseline: 44549057f`，夹具 `test/gates/d4_tir_switch3.sh`
  - 命令：`sh test/gates/d4_tir_switch3.sh`
  - 原始输出：`FAIL d4_tir_switch3: tir switch=5 (expected <= 4)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的 `expr_children()` 内 `switch (k)`
  改 `match`（default 的通用四槽回落在 `_` 臂）；判据 tir 域 `switch <= 4`。

### D4 切片④·tir `expr_children()`（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `expr_children()` 内 `switch (k)` 改
  `match ((NodeKind){ .tag = k })`；default 的通用四槽回落在 `_` 臂
- `sh test/gates/d4_tir_switch3.sh` → `d4_tir_switch3: OK (tir switch=4)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 5 → 4；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193666 → 193643）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 4 处、lir 5 处、grammar 1 处、emit 29 处

### D4 切片⑤·tir `TModule` 的 `RT_*` 判别（红证）

- 红证（T-7）：`baseline: cbf546c97`，夹具 `test/gates/d4_tir_switch4.sh`
  - 命令：`sh test/gates/d4_tir_switch4.sh`
  - 原始输出：`FAIL d4_tir_switch4: tir switch=4 (expected <= 3)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TModule.type.ct` 的 `target_kind` 计数 switch 改
  `match`（整数字面量模式，S4 支持）；判据 tir 域 `switch <= 3`。

### D4 切片⑤·tir `TModule` 的 `RT_*`（绿证）

- 改动：`tir/TModule.type.ct` 的 `target_kind` 计数 `switch` 改 `match`
  （整数字面量模式 `0/1/2/…/8` + `_`，S4 支持）；行为不变
- `sh test/gates/d4_tir_switch4.sh` → `d4_tir_switch4: OK (tir switch=3)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 4 → 3；基线随批更新
- seed 重签：`bootstrap/ct-ast/TModule.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193643 → 193635）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 3 处（type_of / expr / stmt）、lir 5 处、grammar 1 处、emit 29 处

### D4 切片⑥·lir `lir_tmp_prefix()` 判别（红证）

- 红证（T-7）：`baseline: 051cefd89`，夹具 `test/gates/d4_lir_switch.sh`
  - 命令：`sh test/gates/d4_lir_switch.sh`
  - 原始输出：`FAIL d4_lir_switch: lir switch=5 (expected <= 4)`
  - 退出码：1
- 范围：`selfhost/ct-ast/lir/LModule.type.ct` 的 `lir_tmp_prefix` 内 `switch (kind)`
  （LTK_*）改 `match`（整数字面量模式）；判据 lir 域 `switch <= 4`。

### D4 切片⑥·lir `lir_tmp_prefix()`（绿证）

- 改动：`lir/LModule.type.ct` 的 `lir_tmp_prefix` 内 `switch (kind)` 改 `match`
  （整数字面量模式：2=>recv / 3=>opt / 4|5=>retval / 6=>new / 7=>q / 8=>match /
  9=>sold / `_`=>tmp）；行为不变
- `sh test/gates/d4_lir_switch.sh` → `d4_lir_switch: OK (lir switch=4)`
- `tools/dogfood_metrics.py --print`：lir 行 `switch` 5 → 4；基线随批更新
- seed 重签：`bootstrap/ct-ast/LModule.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193635 → 193631）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 3 处、lir 4 处、grammar 1 处、emit 29 处

### D4 切片⑦·lir `LowerTypes` 的两处 `t->kind`（红证）

- 红证（T-7）：`baseline: fd9b83e5e`，夹具 `test/gates/d4_lir_switch2.sh`
  - 命令：`sh test/gates/d4_lir_switch2.sh`
  - 原始输出：`FAIL d4_lir_switch2: lir switch=4 (expected <= 2)`
  - 退出码：1
- 范围：`selfhost/ct-ast/lir/LowerTypes.type.ct` 的 `lw_tir_is_place` 与
  `lw_tir_rhs_place` 两处 `switch (t->kind)` 改 `match`（`TExprKind` 枚举）；
  判据 lir 域 `switch <= 2`。

### D4 切片⑦·lir `LowerTypes` 两处（绿证）

- 改动：`lir/LowerTypes.type.ct` 的 `lw_tir_is_place` / `lw_tir_rhs_place` 两处
  `switch (t->kind)` 改 `match ((TExprKind){ .tag = t->kind })`；行为不变
- `sh test/gates/d4_lir_switch2.sh` → `d4_lir_switch2: OK (lir switch=2)`
- `tools/dogfood_metrics.py --print`：lir 行 `switch` 4 → 2；基线随批更新
- seed 重签：`bootstrap/ct-ast/LowerTypes.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193631 → 193621）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 3 处、lir 2 处（lw_ret_is_fresh / lw_ret_unsafe_place）、grammar 1 处、emit 29 处

### D4 切片⑧·lir `LowerTypes` 最后两处（红证）

- 红证（T-7）：`baseline: 8c4b913f9`，夹具 `test/gates/d4_lir_switch3.sh`
  - 命令：`sh test/gates/d4_lir_switch3.sh`
  - 原始输出：`FAIL d4_lir_switch3: lir switch=2 (expected 0)`
  - 退出码：1
- 范围：`lir/LowerTypes.type.ct` 的 `lw_ret_is_fresh` / `lw_ret_unsafe_place`
  两处 `t->kind` 判别改 `match`（`TExprKind`）；判据 lir 域 `switch == 0`（domain complete）。

### D4 切片⑧·lir `LowerTypes` 最后两处（绿证）

- 改动：`lir/LowerTypes.type.ct` 的 `lw_ret_is_fresh` / `lw_ret_unsafe_place`
  两处 `switch (t->kind)` 改 `match ((TExprKind){ .tag = t->kind })`；行为不变
- `sh test/gates/d4_lir_switch3.sh` → `d4_lir_switch3: OK (lir switch=0)`
- **lir 域 D4 完成**（`switch` 2 → 0）；基线随批更新
- seed 重签：`bootstrap/ct-ast/LowerTypes.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193621 → 193603）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 3 处、grammar 1 处、emit 29 处

### D4 切片⑨·grammar `B_*` 运算码判别（红证）

- 红证（T-7）：`baseline: b6abd7fbd`，夹具 `test/gates/d4_grammar_switch.sh`
  - 命令：`sh test/gates/d4_grammar_switch.sh`
  - 原始输出：`FAIL d4_grammar_switch: grammar switch=1 (expected 0)`
  - 退出码：1
- 范围：`selfhost/ct-ast/grammar/StmtSwitch.type.ct` 的 `switch (nd->aux)`（B_* 运算码）
  改 `match`（整数字面量模式）；判据 grammar 域 `switch == 0`（domain complete）。

### D4 切片⑨·grammar `B_*` 运算码（绿证）

- 改动：`grammar/StmtSwitch.type.ct` 的 `switch (nd->aux)` 改 `match`（整数字面量模式：
  1=>+ / 2=>- / 3=>* / 4=>/ / 11=>% / 17=><< / 18=>> / 15=>& / 16=>| / 14=>^ / `_`=>0）；
  行为不变
- `sh test/gates/d4_grammar_switch.sh` → `d4_grammar_switch: OK (grammar switch=0)`
- **grammar 域 D4 完成**（`switch` 1 → 0）；基线随批更新
- seed 重签：`bootstrap/ct-ast/StmtSwitch.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193603 → 193592）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 3 处、emit 29 处

### D4 切片⑩·tir `stmt()` 判别（红证）

- 红证（T-7）：`baseline: 7e44513b9`，夹具 `test/gates/d4_tir_switch5.sh`
  - 命令：`sh test/gates/d4_tir_switch5.sh`
  - 原始输出：`FAIL d4_tir_switch5: tir switch=3 (expected <= 2)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的 `stmt()` 内 `switch (k)`（28 个
  N_* 分支，全 `return`）改 `match`（`NodeKind`）；判据 tir 域 `switch <= 2`。

### D4 切片⑩·tir `stmt()`（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `stmt()` 内 `switch (k)` 改
  `match ((NodeKind){ .tag = k })`（28 个 case + default → 25 个臂；NK_INTO|NK_MATSEQ
  共用、default 落 `_`）；行为不变
- `sh test/gates/d4_tir_switch5.sh` → `d4_tir_switch5: OK (tir switch=2)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 3 → 2；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193592 → 193581）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 2 处（type_of / expr）、emit 29 处

### D4 切片⑪·tir `type_of()` 判别（红证）

- 红证（T-7）：`baseline: 34d00bab9`，夹具 `test/gates/d4_tir_switch6.sh`
  - 命令：`sh test/gates/d4_tir_switch6.sh`
  - 原始输出：`FAIL d4_tir_switch6: tir switch=2 (expected <= 1)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的 `type_of()` 内 `switch (k)` 改
  `match`（switch 退出的 `break` 改 `goto fall`，函数内 for 循环的 `break` 保留，
  `fall:` 标签放在 match 之后的尾码前）；判据 tir 域 `switch <= 1`。

### D4 切片⑪·tir `type_of()`（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `type_of()` 内 `switch (k)` 改
  `match ((NodeKind){ .tag = k })`（21 个臂）；switch 退出的 `break` 改
  `goto fall`，for 循环内 `break` 保留，`fall:` 标签置于 match 后的尾码前；行为不变
- `sh test/gates/d4_tir_switch6.sh` → `d4_tir_switch6: OK (tir switch=1)`
- `tools/dogfood_metrics.py --print`：tir 行 `switch` 2 → 1；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193581 → 193544）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：tir 1 处（expr）、emit 29 处

### D4 切片⑫·tir `expr()` 判别（红证）

- 红证（T-7）：`baseline: 1b0170bce`，夹具 `test/gates/d4_tir_switch7.sh`
  - 命令：`sh test/gates/d4_tir_switch7.sh`
  - 原始输出：`FAIL d4_tir_switch7: tir switch=1 (expected 0)`
  - 退出码：1
- 范围：`selfhost/ct-ast/tir/TBuilder.type.ct` 的 `expr()` 内 `switch (k)` 改
  `match`（35 个 case，break 全为 switch 退出且是臂的最后一句）；判据 tir 域
  `switch == 0`（domain complete）。

### D4 切片⑫·tir `expr()`（绿证）

- 改动：`tir/TBuilder.type.ct` 的 `expr()` 内 `switch (k)` 改
  `match ((NodeKind){ .tag = k })`（35 个 case + default → 25 个臂）；原 `break`
  全是 switch 退出、且都是臂的末句，改为臂结束自然落到 match 之后（与 switch 退出等价）；
  行为不变
- `sh test/gates/d4_tir_switch7.sh` → `d4_tir_switch7: OK (tir switch=0)`
- **tir 域 D4 完成**（`switch` 1 → 0）；基线随批更新
- seed 重签：`bootstrap/ct-ast/TBuilder.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193544 → 193495）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 29 处（`LirPrint.type.ct` 的 `LE_*`）

### D4 切片⑬·emit `LirPrint` 的 `bin_op` / `assign_op`（红证）

- 红证（T-7）：`baseline: a91406ec4`，夹具 `test/gates/d4_emit_switch.sh`
  - 命令：`sh test/gates/d4_emit_switch.sh`
  - 原始输出：`FAIL d4_emit_switch: emit switch=29 (expected <= 27)`
  - 退出码：1
- 范围：`selfhost/ct-ast/emit/LirPrint.type.ct` 的 `bin_op`（LB_*）与
  `assign_op`（1..10 赋值码）两处 `switch` 改 `match`（整数字面量模式）；
  判据 emit 域 `switch <= 27`。

### D4 切片⑬·emit `bin_op` / `assign_op`（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `bin_op`（LB_*）与 `assign_op`（1..10 赋值码）
  两处 `switch` 改 `match`（整数字面量模式）；行为不变
- `sh test/gates/d4_emit_switch.sh` → `d4_emit_switch: OK (emit switch=27)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 29 → 27；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193495 → 193493）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 27 处（25 个 `e->kind` + 2 个后续）

### D4 切片⑭·emit `LirPrint` 的首语句 `e->kind` 判别（红证）

- 红证（T-7）：`baseline: 33bd0e318`，夹具 `test/gates/d4_emit_switch2.sh`
  - 命令：`sh test/gates/d4_emit_switch2.sh`
  - 原始输出：`FAIL d4_emit_switch2: emit switch=27 (expected <= 25)`
  - 退出码：1
- 范围：`selfhost/ct-ast/emit/LirPrint.type.ct` 中「函数首句即 `switch (e->kind)`」
  的两处叶子 helper 改 `match`；判据 emit 域 `switch <= 25`（本屏里程碑）。

### D4 切片⑭·emit `LirPrint` 三处 `s->kind`（绿证）

- 改动：`lir/LModule.type.ct` 新增 `pub enum LExprKind` / `pub enum LStmtKind`
  （按 `LE_*` / `LS_*` 数值顺序、空缺用 `LEK_UNUSED0` / `LSK_UNUSED0` 占位，
  与 AST 的 `N_*` / `NK_*` 同一手法）；`emit/LirPrint.type.ct` 的
  `stmt_0`（单臂 `LS_DECLS`）、`stmt_2`、`stmt_3` 三处 `switch (s->kind)` 改
  `match ((LStmtKind){ .tag = s->kind })`；行为不变
- `sh test/gates/d4_emit_switch2.sh` → `d4_emit_switch2: OK (emit switch=24)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 27 → 24；基线随批更新
- seed 重签：`bootstrap/ct-ast/LModule.c` / `LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193493 → 193497）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK；
  `type_cap_report --check` → OK
- 剩余 D4：emit 24 处

### D4 切片⑮·emit `LirPrint` 三处 `e->kind`（红证）

- 红证（T-7）：`baseline: 96eee1477`，夹具 `test/gates/d4_emit_switch3.sh`
  - 命令：`sh test/gates/d4_emit_switch3.sh`
  - 原始输出：`FAIL d4_emit_switch3: emit switch=24 (expected <= 21)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的 `expr_5` / `expr_6` / `expr_7` 三处
  `switch (e->kind)`（各臂全 return）改 `match`（`LExprKind`）；判据 emit 域 `switch <= 21`。

### D4 切片⑮·emit `LirPrint` 三处 `e->kind`（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `expr_5` / `expr_6` / `expr_7` 三处
  `switch (e->kind)` 改 `match ((LExprKind){ .tag = e->kind })`；行为不变
- `sh test/gates/d4_emit_switch3.sh` → `d4_emit_switch3: OK (emit switch=21)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 24 → 21；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193497 → 193499）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 21 处

### D4 切片⑯·emit `LirPrint` 五处 `e->kind`（红证）

- 红证（T-7）：`baseline: f754d0a7d`，夹具 `test/gates/d4_emit_switch4.sh`
  - 命令：`sh test/gates/d4_emit_switch4.sh`
  - 原始输出：`FAIL d4_emit_switch4: emit switch=21 (expected <= 16)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的 `expr_8` / `expr_9` / `expr_10` / `expr_11` /
  `expr_12` 五处 `switch (e->kind)`（各臂全 return）改 `match`（`LExprKind`）；
  判据 emit 域 `switch <= 16`。

### D4 切片⑯·emit `LirPrint` 五处 `e->kind`（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `expr_8` / `expr_9` / `expr_10` / `expr_11` /
  `expr_12` 五处 `switch (e->kind)` 改 `match ((LExprKind){ .tag = e->kind })`；行为不变
- `sh test/gates/d4_emit_switch4.sh` → `d4_emit_switch4: OK (emit switch=16)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 21 → 16；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193499 → 193501）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 16 处

### D4 切片⑰·emit `LirPrint` 五处 `e->kind`（红证）

- 红证（T-7）：`baseline: 6437f6649`，夹具 `test/gates/d4_emit_switch5.sh`
  - 命令：`sh test/gates/d4_emit_switch5.sh`
  - 原始输出：`FAIL d4_emit_switch5: emit switch=16 (expected <= 11)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的 `expr_1` / `expr_2` / `expr_3` / `expr_4` /
  `expr_13` 五处 `switch (e->kind)` 改 `match`（`LExprKind`）；判据 emit 域 `switch <= 11`。

### D4 切片⑰·emit `LirPrint` 五处 `e->kind`（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `expr_1` / `expr_2` / `expr_3` / `expr_4` /
  `expr_13` 五处 `switch (e->kind)` 改 `match ((LExprKind){ .tag = e->kind })`；行为不变
- `sh test/gates/d4_emit_switch5.sh` → `d4_emit_switch5: OK (emit switch=11)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 16 → 11；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193501 不变）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 11 处

### D4 切片⑱·emit `LirPrint` 七处 `s->kind`（红证）

- 红证（T-7）：`baseline: 0b7a7e5eb`，夹具 `test/gates/d4_emit_switch6.sh`
  - 命令：`sh test/gates/d4_emit_switch6.sh`
  - 原始输出：`FAIL d4_emit_switch6: emit switch=11 (expected <= 4)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的 `stmt_0` / `stmt_4` / `stmt_5` / `stmt_6` /
  `stmt_7` / `stmt_8` / `stmt_9` / `stmt_10` 八处 `switch (s->kind)` 改 `match`
  （`LStmtKind`）；判据 emit 域 `switch <= 4`（三个主调度器留到下一片）。

### D4 切片⑱·emit `LirPrint` 八处 `s->kind`（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `stmt_0` / `stmt_4` / `stmt_5` / `stmt_6` /
  `stmt_7` / `stmt_8` / `stmt_9` / `stmt_10` 八处 `switch (s->kind)` 改
  `match ((LStmtKind){ .tag = s->kind })`；行为不变
- `sh test/gates/d4_emit_switch6.sh` → `d4_emit_switch6: OK (emit switch=3)`
- `tools/dogfood_metrics.py --print`：emit 行 `switch` 11 → 3；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193501 → 193507）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D4：emit 3 处（`expr` / `expr_0` / `stmt` 三个主调度器）

### D4 切片⑲·emit `LirPrint` 三个主调度器（红证）

- 红证（T-7）：`baseline: 470e8737c`，夹具 `test/gates/d4_emit_switch7.sh`
  - 命令：`sh test/gates/d4_emit_switch7.sh`
  - 原始输出：`FAIL d4_emit_switch7: emit switch=3 (expected 0)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的 `expr` / `expr_0` / `stmt` 三个主 `switch` 改
  `match`（`LExprKind` / `LStmtKind`）；判据 emit 域 `switch == 0`（domain complete）。

### D4 切片⑲·emit `LirPrint` 三个主调度器（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `expr` / `expr_0` / `stmt` 三个主 `switch` 改
  `match`（`LExprKind` / `LStmtKind`），原有 `default:` 保留为 `_` 臂（尾部的
  `return -1;` 不再重复加臂）；行为不变
- `sh test/gates/d4_emit_switch7.sh` → `d4_emit_switch7: OK (emit switch=0)`
- `tools/dogfood_metrics.py --print`：**全部 16 个域的 `switch` 列均为 0**；
  emit 行 3 → 0；基线随批更新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193507 → 193409）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- **D4 判别式（switch 列）全仓归零，domain 5/5 完成**（semantics / tir / lir /
  grammar / emit）

### D3 切片①·diag 域 `snprintf`（红证）

- 红证（T-7）：`baseline: fbd642f21`，夹具 `test/gates/d3_diag_snprintf.sh`
  - 命令：`sh test/gates/d3_diag_snprintf.sh`
  - 原始输出：`FAIL d3_diag_snprintf: diag snprintf=1 (expected 0)`
  - 退出码：1
- 范围：`selfhost/ct-ast/diag/Diag.h.ct` 的 `csuf[64]` 固定缓冲 + `snprintf(" [%s]")`
  改 `source::ct_scratch_fmt` 文本；判据 diag 域 `snprintf == 0`。

### D3 切片①·diag `snprintf`（绿证）

- 改动：`diag/Diag.h.ct` 的 `char csuf[64]` + `snprintf(" [%s]")` 改
  `const char *csuf` + `source::ct_internf(" [%s]", wcode)`；行为不变
- `sh test/gates/d3_diag_snprintf.sh` → `d3_diag_snprintf: OK (diag snprintf=0)`
- `tools/dogfood_metrics.py --print`：diag 行 `snprintf` 1 → 0；基线随批更新
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：diag `snprintf` 1 → 0
- seed 重签：`bootstrap/ct-ast/Diag.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193409 → 193408）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D3：`snprintf` 268 处（grammar 135 / semantics 30 / pkg 30 / emit 25 / symbols 25 / lir 12 / build 10 / cli 1）

### D3 切片②·emit `LirPrint` 十处本地缓冲 `snprintf`（红证）

- 红证（T-7）：`baseline: 119e8701c`，夹具 `test/gates/d3_emit_snprintf.sh`
  - 命令：`sh test/gates/d3_emit_snprintf.sh`
  - 原始输出：`FAIL d3_emit_snprintf: emit snprintf=25 (expected <= 15)`
  - 退出码：1
- 范围：`emit/LirPrint.type.ct` 的十处本地缓冲格式化（`mbuf`/`qbuf`/`vty`/`ety`/`obuf`/
  `soldbuf`）改直接复用 `lmod_temp_name` 文本 + 长度切分（`%.*s`）；两处
  `out`/`cap` API 与 EmitWriters 留到后续切片；判据 emit 域 `snprintf <= 15`。

### D3 切片②·emit `LirPrint` 十处本地缓冲（绿证）

- 改动：`emit/LirPrint.type.ct` 的 `mbuf` / `qbuf` / `obuf` / `soldbuf` / `vty` / `ety`
  十个本地缓冲的 `snprintf` 去掉，直接复用 `lmod_temp_name` 返回文本；`extra`
  的 `\n` 切分改用 `strchr` 指针 + `fwrite`/`fputs` 前缀打印（不引入 `strlen`）；
  行为不变
- `sh test/gates/d3_emit_snprintf.sh` → `d3_emit_snprintf: OK (emit snprintf=15)`
- `tools/dogfood_metrics.py --print`：emit 行 `snprintf` 25 → 15；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 268 → 258）；`lang73-census.tsv` 刷新
- seed 重签：`bootstrap/ct-ast/LirPrint.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193407 → 193396）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D3：`snprintf` 258 处（grammar 135 / semantics 30 / pkg 30 / symbols 25 /
  emit 15 / lir 12 / build 10 / cli 1）

### D4 收口（CI 三 job 全绿）

- run `51335375405`（切片⑲ `fbd642f21` 的推送）attempt 3：
  `ubuntu-gcc` / `ubuntu-clang-smoke` / `macos-clang` 三 job **全绿**，
  run 结论 **success**。
- attempt 1/2 的 `ubuntu-gcc` 失败都是同一处 `SOURCE-AUDIT S5 H ratchet`
  的 `ct audit` 偶发堆损坏（`rc=-6 free(): invalid pointer` / `rc=-11` SIGSEGV）；
  本地 macOS、`gcc:12` 容器、`ubuntu:24.04 + gcc 13` 容器重复跑该审计均未复现，
  重跑即过。
- D4 五域完成：semantics / tir / lir / grammar / emit 的 `switch (kind)`
  判别全部改为 `match`，`tools/dogfood_metrics.py --print` 的 16 个域
  `switch` 列均为 0。

### D3 切片③·emit `EmitWriters` 七处本地缓冲 `snprintf`（红证）

- 红证（T-7）：`baseline: 923a52bc9`，夹具 `test/gates/d3_emit_snprintf2.sh`
  - 命令：`sh test/gates/d3_emit_snprintf2.sh`
  - 原始输出：`FAIL d3_emit_snprintf2: emit snprintf=15 (expected <= 8)`
  - 退出码：1
- 范围：`emit/EmitWriters.h.ct` 的 `expr`（两处）、`tname`、`dmsg`（两处）、
  `msg`（两处）本地缓冲 `snprintf` 改 `ct_scratch_fmt`；判据 emit 域 `snprintf <= 8`。

### D3 切片③·emit `EmitWriters` 七处本地缓冲（绿证）

- 改动：`emit/EmitWriters.h.ct` 的 `expr`（两处 `%.*s` 短/长分支）、`tname`
  （`_ct_fmt%d`）、`dmsg`（两处）、`msg`（两处）本地缓冲 `snprintf` 改
  `source::ct_scratch_fmt`；`expr` 短分支删除后统一走 run-scoped 池，输出不变
- `sh test/gates/d3_emit_snprintf2.sh` → `d3_emit_snprintf2: OK (emit snprintf=8)`
- `tools/dogfood_metrics.py --print`：emit 行 `snprintf` 15 → 8；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 258 → 251）
- seed 重签：`bootstrap/ct-ast/EmitWriters.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193396 → 193380）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- `limits_sync`：`EmitWriters.h.ct` 的 `MAX_TEXT` 镜像在删掉两处定长缓冲后变成
  dead mirror，已删（52 caps / 119 mirrors / 0 drift）
- 剩余 D3：`snprintf` 251 处（grammar 135 / semantics 30 / pkg 30 / symbols 25 /
  emit 8 / lir 12 / build 10 / cli 1）

### D3 切片④·lir `LowerTypes` 五处名构造 `snprintf`（红证）

- 红证（T-7）：`baseline: 1dd9848fa`，夹具 `test/gates/d3_lir_snprintf.sh`
  - 命令：`sh test/gates/d3_lir_snprintf.sh`
  - 原始输出：`FAIL d3_lir_snprintf: lir snprintf=12 (expected <= 7)`
  - 退出码：1
- 范围：`lir/LowerTypes.type.ct` 的 `lw_spelling_is_trait` / `lw_result_tag`
  （去定长拷贝，改长度比较 / `intern_len`）、`lw_vptr_items` 的 `lead` 折叠进
  格式串、`p2` / `r2` 前缀改 `ct_scratch_fmt`；判据 lir 域 `snprintf <= 7`。

### D3 切片④·lir `LowerTypes` 五处名构造（绿证）

- 改动：`lir/LowerTypes.type.ct`：
  - `lw_spelling_is_trait`：去掉 `char tag[512]` + `snprintf("%s")`，改
    `strlen` + `strncmp`/`name[n]` 长度比较
  - `lw_result_tag`：去掉 `char buf[512]` + `snprintf("%s")`，改
    `source::InternNs::intern_len(sp, n)` + 前缀指针
  - `lw_vptr_items`：`lead` 固定缓冲折叠进格式串；`p2` 改 `ct_scratch_fmt`
  - `lw_vptr_stmts`：`r2` 固定缓冲改 `ct_scratch_fmt`
- `sh test/gates/d3_lir_snprintf.sh` → `d3_lir_snprintf: OK (lir snprintf=7)`
- `tools/dogfood_metrics.py --print`：lir 行 `snprintf` 12 → 7；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 251 → 246、strcmp 1447 → 1446、strlen 394 → 393）
- seed 重签：`bootstrap/ct-ast/LowerTypes.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193380 → 193372）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK；
  `limits_sync` → 52 caps / 119 mirrors / 0 drift
- 剩余 D3：`snprintf` 246 处（grammar 135 / semantics 30 / pkg 30 / symbols 25 /
  lir 7 / build 10 / emit 8 / cli 1）

### D3 切片⑤·grammar `Parser` 十一处本地消息缓冲 `snprintf`（红证）

- 红证（T-7）：`baseline: 2fa39c1cf`，夹具 `test/gates/d3_grammar_snprintf.sh`
  - 命令：`sh test/gates/d3_grammar_snprintf.sh`
  - 原始输出：`FAIL d3_grammar_snprintf: grammar snprintf=135 (expected <= 124)`
  - 退出码：1
- 范围：`grammar/Parser.h.ct` 的 `msg`（十处）、`amsg`（一处）本地消息缓冲改
  `ct_scratch_fmt`；判据 grammar 域 `snprintf <= 124`。

### D3 切片⑤·grammar `Parser` 十一处本地消息缓冲（绿证）

- 改动：`grammar/Parser.h.ct` 的 `msg`（十处）与 `amsg`（一处）本地定长缓冲
  `snprintf` 改 `ct_scratch_fmt`；声明改 `const char *msg = ""` / `const char *amsg = ""`；
  输出不变
- `sh test/gates/d3_grammar_snprintf.sh` → `d3_grammar_snprintf: OK (grammar snprintf=124)`
- `tools/dogfood_metrics.py --print`：grammar 行 `snprintf` 135 → 124；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 246 → 235）
- seed 重签：`bootstrap/ct-ast/Parser.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193372 不变）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK；
  `limits_sync` → 52 caps / 119 mirrors / 0 drift
- 剩余 D3：`snprintf` 235 处（grammar 124 / semantics 30 / pkg 30 / symbols 25 /
  build 10 / emit 8 / lir 7 / cli 1）

### D3 切片⑥·grammar `StmtMatch` 39 处 `msg`/`msgbuf` 本地缓冲（红证）

- 红证（T-7）：`baseline: 7fcd5745a`，夹具 `test/gates/d3_grammar_snprintf2.sh`
  - 命令：`sh test/gates/d3_grammar_snprintf2.sh`
  - 原始输出：`FAIL d3_grammar_snprintf2: grammar snprintf=124 (expected <= 85)`
  - 退出码：1
- 范围：`grammar/StmtMatch.type.ct` 的 `msgbuf`（25 处）+ `msg`（14 处）本地消息
  缓冲改 `ct_scratch_fmt`；判据 grammar 域 `snprintf <= 85`。

### D3 切片⑥·grammar `StmtMatch` 39 处消息缓冲（绿证）

- 改动：`grammar/StmtMatch.type.ct` 的 `msgbuf`（25 处）与 `msg`（14 处）本地消息
  缓冲 `snprintf` 改 `ct_scratch_fmt`，声明改 `const char *msgbuf = "";` /
  `const char *msg = "";`；输出不变
- `sh test/gates/d3_grammar_snprintf2.sh` → `d3_grammar_snprintf2: OK (grammar snprintf=85)`
- `tools/dogfood_metrics.py --print`：grammar 行 `snprintf` 124 → 85；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 235 → 196）
- seed 重签：`bootstrap/ct-ast/StmtMatch.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193372 不变）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK；
  `limits_sync` → 52 caps / 119 mirrors / 0 drift
- 剩余 D3：`snprintf` 196 处（grammar 85 / semantics 30 / pkg 30 / symbols 25 /
  build 10 / emit 8 / lir 7 / cli 1）

### D3 切片⑦·grammar 余下本地消息缓冲 22 处（红证）

- 红证（T-7）：`baseline: 41a4f521e`，夹具 `test/gates/d3_grammar_snprintf3.sh`
  - 命令：`sh test/gates/d3_grammar_snprintf3.sh`
  - 原始输出：`FAIL d3_grammar_snprintf3: grammar snprintf=85 (expected <= 63)`
  - 退出码：1
- 范围：`grammar/Expr.h.ct`（`msg`/`semsg`）、`ExprCallCheck`（`msg`）、
  `ExprClosure`（`msg` ×5）、`ExprInstantiate`、`ExprTypeParse`（`nbuf`）、
  `Mem2Writes`、`ParseSupport`（`msg` ×2）、`Stmt.h`（`msg` ×4 + `nbuf`）、
  `StmtMatch`（`row`/`head`/`lit` ×2）共 22 处本地消息缓冲改 `ct_scratch_fmt`；
  判据 grammar 域 `snprintf <= 63`。

### D3 切片⑦·grammar 余下本地消息缓冲 22 处（绿证）

- 改动：`grammar/Expr.h.ct`（`msg`/`semsg`）、`ExprCallCheck`（`msg`）、
  `ExprClosure`（`msg` ×5）、`ExprInstantiate`、`ExprTypeParse`（`nbuf`）、
  `Mem2Writes`、`ParseSupport`（`msg` ×2）、`Stmt.h`（`msg` ×4 + `nbuf`）、
  `StmtMatch`（`row`/`head`/`lit` ×2）共 22 处本地消息缓冲改 `ct_scratch_fmt`；
  输出不变
- 连带：四处 `MAX_TEXT` 镜像随本地缓冲删除变成 dead mirror，已删
  （`limits_sync`：52 caps / 115 mirrors / 0 drift）
- `sh test/gates/d3_grammar_snprintf3.sh` → `d3_grammar_snprintf3: OK (grammar snprintf=63)`
- `tools/dogfood_metrics.py --print`：grammar 行 `snprintf` 85 → 63；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 196 → 174）
- seed 重签：`bootstrap/ct-ast/*.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193372 → 193357）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK
- 剩余 D3：`snprintf` 174 处（grammar 63 / semantics 30 / pkg 30 / symbols 25 /
  build 10 / emit 8 / lir 7 / cli 1）

### D3 切片⑧·grammar `PsDiag` 的 `errfile`/`errcode` 定长字段（红证）

- 红证（T-7）：`baseline: 55ce02dd9`，夹具 `test/gates/d3_grammar_snprintf4.sh`
  - 命令：`sh test/gates/d3_grammar_snprintf4.sh`
  - 原始输出：`FAIL d3_grammar_snprintf4: grammar snprintf=63 (expected <= 53)`
  - 退出码：1
- 范围：`grammar/ParseSupport.h.ct` 的 `PsDiag.errfile[1024]` / `errcode[32]` 改为
  `const char *`（记 path 与 code 文本，不再拷贝），同步 `ParseUnit.h.ct` /
  `cli/Driver.h.ct` 的两处清零；判据 grammar 域 `snprintf <= 53`。

### D3 切片⑧·grammar `PsDiag` 的 `errfile`/`errcode`（绿证）

- 改动：`grammar/ParseSupport.h.ct` 的 `PsDiag.errfile[1024]` / `errcode[32]` 改成
  `const char *`：
  - 记录处 `snprintf("%s", path)` → `source::InternNs::intern(PsUtilNs::path())`
  - 记录处 `snprintf("%s", code_for_error(errmsg))` → 直接取
    `DiagCodeNs::code_for_error` 的静态文本；`"E-PARSE-999"` 兜底保留
  - 清零处 `errfile[0] = 0`（4 处 + `ParseUnit.h.ct` / `cli/Driver.h.ct` 各 1 处）
    改 `errfile = ""`
  - 读取处 `errcode[0]` 加空指针保护
- `sh test/gates/d3_grammar_snprintf4.sh` → `d3_grammar_snprintf4: OK (grammar snprintf=53)`
- `tools/dogfood_metrics.py --print`：grammar 行 `snprintf` 63 → 53；基线随批更新
- `libc-ratchet-baseline.tsv` 收紧（snprintf 174 → 164）
- seed 重签：`bootstrap/ct-ast/*.c` 同步；`check-seed` 两轮逐字节一致
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193357 → 193348）
- `bash tools/check.sh libc-ratchet` → OK；`dogfood_metrics --check` → OK；
  `limits_sync` → 52 caps / 115 mirrors / 0 drift
- 剩余 D3：`snprintf` 164 处（grammar 53 / semantics 30 / pkg 30 / symbols 25 /
  build 10 / emit 8 / lir 7 / cli 1）

### D3 切片⑨·删除十二个无调用者的 `out`/`cap` 包装函数（红证）

- 红证（T-7）：`baseline: 2fdbea6c8`，夹具 `test/gates/d3_dead_wrappers.sh`
  - 命令：`sh test/gates/d3_dead_wrappers.sh`
  - 原始输出：`FAIL d3_dead_wrappers: grammar snprintf=53 (expected <= 37)`
  - 退出码：1
- 范围：删除 12 个已无调用者的 `out`/`cap` 包装（其 `_text` 版本才是现行 API）——
  `ExprTypeText::arg_class` / `subst_tparam`、`ExprPure::bind_conv_key`、
  `StmtRangeText::map_brace_target` / `range_element_spelling` / `range_vec_target`、
  `StmtRangeScan::range_spelling` / `range_bound_value`、
  `StmtLoop::range_element_bad`、`SymbolsTypeText::generic_subst`、
  `EmitterMapText::path_base`、`EmitterQuery::qual_name`；判据 grammar <= 37、
  emit <= 6、symbols <= 24。

### D3 切片⑨·删除十二个无调用者的 `out`/`cap` 包装（绿证）

- 删除 12 个已无调用者的包装（`_text` 版本才是现行 API）：
  - `grammar/ExprTypeText.type.ct`：`arg_class`、`subst_tparam`
  - `grammar/ExprPure.type.ct`：`bind_conv_key`
  - `grammar/StmtRangeText.type.ct`：`map_brace_target`、`range_element_spelling`、`range_vec_target`
  - `grammar/StmtRangeScan.type.ct`：`range_spelling`、`range_bound_value`
  - `grammar/StmtLoop.type.ct`：`range_element_bad`
  - `symbols/SymbolsTypeText.type.ct`：`generic_subst`
  - `emit/EmitterMapText.type.ct`：`path_base`
  - `emit/EmitterQuery.type.ct`：`qual_name`
- `sh test/gates/d3_dead_wrappers.sh` → `d3_dead_wrappers: OK`
- 指标：grammar 53 → **37**、emit 8 → **6**、symbols 25 → **24**；全仓 `snprintf` 164 → **145**
- `libc-ratchet-baseline.tsv` 收紧（snprintf 164 → 145；strcmp 1446 → 1443、strlen 393 → 390、
  memcpy 90 → 89 随删函数一并下调）
- seed 重签；`check-seed` 两轮逐字节；`p88_metrics` 9/0（`emitted_after` 193348 → 193135）
- `dogfood_metrics --check` OK、`limits_sync` 52 caps / 115 mirrors / 0 drift
- 剩余 D3：`snprintf` 145 处（grammar 37 / semantics 30 / pkg 30 / symbols 24 /
  build 10 / emit 6 / lir 7 / cli 1）

### D3 切片⑩·`snprintf("%s")` 纯拷贝改 `TextNs::copy_into`（红证）

- 红证（T-7）：`baseline: 8793ec1dd`，夹具 `test/gates/d3_plain_copy.sh`
  - 命令：`sh test/gates/d3_plain_copy.sh`
  - 原始输出：`FAIL d3_plain_copy: grammar snprintf=37 (expected <= 7)`
  - 退出码：1
- 范围：`source/Sh.h.ct` 新增 `TextNs::copy_into(out, cap, s)`（有界拷贝，
  返回 snprintf 口径的 would-be 长度）；把 104 处 `snprintf(D, C, "%s", S)`
  纯拷贝换成它（`out`/`cap` API 签名与输出不变）；判据 grammar <= 7、
  semantics <= 6、pkg <= 6、symbols <= 3、emit <= 4、build <= 8、lir <= 7、cli <= 0。

### D3 切片⑩·`snprintf("%s")` 纯拷贝改 `TextNs::copy_into`（绿证）

- 改动：`source/Sh.h.ct` 新增 `TextNs::copy_into(out, cap, s)`：有界拷贝，
  返回 snprintf `%s` 口径的 would-be 长度（`>= cap` 仍表示截断），写入截断前缀与结尾 0；
  104 处 `snprintf(D, C, "%s", S)` 纯拷贝（21 个文件）改为它，`out`/`cap` API
  签名与输出不变；7 个文件补 `import source::Sh`
- `sh test/gates/d3_plain_copy.sh` → `d3_plain_copy: OK`
- 指标：grammar 37→7、semantics 30→6、pkg 30→6、symbols 24→3、emit 6→4、
  build 10→8、lir 7、cli 1→0；全仓 `snprintf` 145 → **41**
- `libc-ratchet-baseline.tsv` 收紧（snprintf 145 → 41）
- seed 重签；`check-seed` 两轮逐字节；`p88_metrics` 9/0（`emitted_after` 193135 → 193162）
- `dogfood_metrics --check` OK、`limits_sync` 52 caps / 115 mirrors / 0 drift
- 剩余 D3：`snprintf` 41 处（lir 7 / grammar 7 / semantics 6 / pkg 6 / emit 4 / build 8 / 其余 3）

### D3 切片⑪·格式化 `snprintf` 站点的第一批（红证）

- 红证（T-7）：`baseline: 2e0bd9331`，夹具 `test/gates/d3_formatted_copy.sh`
  - 命令：`sh test/gates/d3_formatted_copy.sh`
  - 原始输出：`FAIL d3_formatted_copy: semantics snprintf=6 (expected <= 0)`
  - 退出码：1
- 范围：`semantics/TypeInfer`（5）、`TypeInitRewrite`（1）、`symbols/Symbols`（3）、
  `emit/LirPrint`（2）与 `EmitWriters`（2）、`build/Module`（2，含 `stamp`）、`Cache`
  （1，含 `stamp`）、`pkg/PkgStore`（3，mode 与 sha256）、`lir/LModule`（1，`lmod_temp_name`
  改返回 `ct_scratch_fmt`）、`LowerStmt`（2）、`LowerTypes`（2）共 24 处格式化站点改
  `ct_scratch_fmt` + `TextNs::copy_into`；判据 grammar <= 7、semantics/symbols/emit/cli
  == 0、pkg <= 3、build <= 5、lir <= 2。

### D3 切片⑪·格式化 `snprintf` 站点的第一批（绿证）

- 改动：24 处格式化站点改 `ct_scratch_fmt` + `TextNs::copy_into`：
  `semantics/TypeInfer`（5）、`TypeInitRewrite`（1）、`symbols/Symbols`（3）、
  `emit/LirPrint`（2）、`EmitWriters`（2）、`build/Module`（2，含 `stamp`）、
  `Cache`（1，含 `stamp`）、`pkg/PkgStore`（3）、`lir/LModule`（`lmod_temp_name`
  改直接返回 `ct_scratch_fmt`）、`LowerStmt`（2）、`LowerTypes`（2）；6 个文件补
  `import source::Sh`
- `sh test/gates/d3_formatted_copy.sh` → `d3_formatted_copy: OK`
- 指标：semantics 6→0、symbols 3→0、emit 4→0、pkg 6→3、build 8→5、lir 7→2；
  全仓 `snprintf` **41 → 17**
- `libc-ratchet-baseline.tsv` 收紧（snprintf 41 → 17）
- seed 重签；`check-seed` 两轮逐字节；`p88_metrics` 9/0（`emitted_after` 193162 → 193165）
- `dogfood_metrics --check` OK、`limits_sync` 52 caps / 115 mirrors / 0 drift
- 剩余 D3：`snprintf` 17 处（grammar 7 / build 5 / pkg 3 / lir 2）

### D3 切片⑫·收口：余下 17 处追加式格式化（红证）

- 红证（T-7）：`baseline: 7f4cdce29`，夹具 `test/gates/d3_snprintf_zero.sh`
  - 命令：`sh test/gates/d3_snprintf_zero.sh`
  - 原始输出：`FAIL d3_snprintf_zero: snprintf not zero: build=5 grammar=7 lir=2 pkg=3`
  - 退出码：1
- 范围：`grammar/Parser` 的 `parse_pat_arg` 追加（7）、`build/Module` 的 `ih` 累积
  （3）、`build/Cache` 键（2）、`pkg/Pkg.h` 行（1）、`PkgInstall` 锁行/out 行（2）、
  `lir/LowerTypes` 的 vptr 项（2）共 17 处改 `ct_scratch_fmt` + `TextNs::copy_into`；
  判据：16 域 `snprintf` 全 0（D3 验收）。

### D3 切片⑫·收口：余下 17 处追加式格式化（绿证）

- 改动：17 处改 `ct_scratch_fmt` + `TextNs::copy_into`：
  - `grammar/Parser.h.ct`：`pfun_tparams` 的 `tparam`（`%.*s`）、`parse_pat_arg` 的 6 处追加（`<`/`>>`/`>`×2/`*`/`%ld%.*s`）
  - `build/Module.h.ct`：`ih` 累积 3 处（dep 行、`sh@`、`sc@`）
  - `build/Cache.type.ct`：键 2 处（runtime_checks 两个分支）
  - `pkg/Pkg.h.ct`：索引行 1 处
  - `pkg/PkgInstall.type.ct`：锁行与 out 行 2 处
  - `lir/LowerTypes.type.ct`：`lw_vptr_items` / `lw_vptr_stmts` 各 1 处
- `sh test/gates/d3_snprintf_zero.sh` → `d3_snprintf_zero: OK (all 16 domains snprintf=0)`
- `tools/dogfood_metrics.py --print`：16 域 `snprintf` **全 0**（D3 验收）
- `libc-ratchet`：snprintf 17 → **0**（131 units；其余计数不变）
- seed 重签；`check-seed` 两轮逐字节；`p88_metrics` 9/0（`emitted_after` 193165 不变）
- `dogfood_metrics --check` OK、`limits_sync` 52 caps / 115 mirrors / 0 drift
- **D3 收口**：`snprintf` 归零（D3 验收条件之一达成）；D4 已完成；D2（realloc）仍待做

### D2 切片①·tir `TGraph` nodes/edges → `Vec<T>`（红证）

- 红证（T-7）：`baseline: afc3834dd`，夹具 `test/gates/d2_tir_realloc.sh`
  - 命令：`sh test/gates/d2_tir_realloc.sh`
  - 原始输出：`FAIL d2_tir_realloc: tir realloc=3 (expected <= 2)`
  - 退出码：1
- 范围：`tir/TGraph.h.ct` 的两行表（`nodes` / `edges`，唯一增长点 `tg_reserve`）改 core
  `Vec<Tnode>` / `Vec<Tedge>`；`TModule` 的 `nnodes`/`nedges` 读改 `node_count()`/`edge_count()`，
  `Verifier` 经 `graph_node_count()` 宿主入口；判据：tir 域 clean `realloc(` ≤ 2（切片里程碑，
  非 D2 全部完成）。

### D2 切片①·tir `TGraph`（绿证）

- 改动：`tir/TGraph.h.ct`：`struct TGraph` 的 `struct Tnode *nodes; int nnodes; int ncap;
  struct Tedge *edges; int nedges; int ecap;` → `Vec<Tnode> nodes; Vec<Tedge> edges;`；
  `tg_reserve` 删除；`reset`/`dispose` 改 `release()`（len>0 守卫）；`node`/`edge` 改
  `len()`/`at(i)->`/`push(值)`；`has_cycle`/`tg_dfs`/`tg_reach` 读 `len()`/`at()`；
  新增 `node_count()`/`edge_count()`；`TModule.type.ct` 的 `graph.nnodes/nedges` → `node_count()/edge_count()`
  ；`Verifier.type.ct` 去掉 `graph_view()->nnodes > 0` 守卫（`has_cycle` 自己判空图；type-cap pin
  只降不升，故不新增任何方法——TGraph 6、TModule 94 保持）。
- `sh test/gates/d2_tir_realloc.sh` → `d2_tir_realloc: OK (tir realloc=2)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 95 → **94**、free 536 → 534、void `*` 486 → 482
- seed 重签（`selfhost/gen-seed.sh`：128 .c + 130 .h，273401 行，11304 KB）；
  `selfhost/check-seed.sh` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 193166 → **193848**，+682：
  `Vec_tir__Tnode` / `Vec_tir__Tedge` 两套 12 个方法实例化；`docs/history/p88_metrics.md` 已校准）
- `python3 tools/dogfood_metrics.py --check` → OK
- `tools/gates/lang73-census.tsv`：`tir/TGraph.h.ct` LOC 590 → 547（`--write-expected` 重写）；
  `limits_sync` 52 caps / 114 mirrors / 0 drift（删掉 TGraph 的死 `NODE_LIMIT` 镜像——`tg_reserve` 是它唯一使用者）
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**（本片改动重签 seed 后全量）
- 剩余 D2：**94 处**（38 文件）；下一刀可切 `emit/EmitWriters`（7）或 `grammar/StmtMatch`（6）

### D2 切片②·source `LineIndex` + lex `tok_cstr` 缓冲 → `Vec<T>`（红证）

- 红证（T-7）：`baseline: a33737a27`，夹具 `test/gates/d2_sourcelex_realloc.sh`
  - 命令：`sh test/gates/d2_sourcelex_realloc.sh`
  - 原始输出：`FAIL d2_sourcelex_realloc: source realloc=4 (expected <= 3), lex realloc=2 (expected 0)`
  - 退出码：1
- 范围：`source/LineIndex.type.ct` 的 `starts` → `Vec<int>`；`lex/Lexer.type.ct` 与
  `lex/TokenStream.type.ct` 的 `tok_cstr` 暂存缓冲 `cbuf` → `Vec<char>`；判据：source ≤ 3
  （`Sh.h.ct` 三个可变参格式化器留下）、lex = 0。

### D2 切片②·source `LineIndex` + lex `tok_cstr` 缓冲（绿证）

- 改动：`source/LineIndex.type.ct`：`int *starts; int count; int cap` → `Vec<int> starts`；
  `init`/`dispose` 改 `release()`（len>0 守卫）；`push` 改 `starts.push(offset)`；`pos`/`offset`
  读 `starts.len()`/`get(i)`（`SourceFile` 只经 `LineIndexNs` 访问，无需改）。
  `lex/Lexer.type.ct`：`char *cbuf; int cbufcap` → `Vec<char> cbuf`，`tok_cstr` 改 `clear()` +
  逐字节 `push` + `push(0)` + `at(0)`（返回 C 串；OOM 仍回 ""）。
  `lex/TokenStream.type.ct`：同款 `Vec<char>`，`new()` 先 `memset(&ts, 0, sizeof(struct TokenStream))`
  再逐字段赋值（Vec 不能 `= 0`）。
- `sh test/gates/d2_sourcelex_realloc.sh` → `d2_sourcelex_realloc: OK (source realloc=3, lex realloc=0)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 94 → **91**、memcpy 89 → 87、free 534 → 533
- seed 重签（`selfhost/gen-seed.sh`：128 .c + 130 .h，273722 行，11312 KB）；`check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 193848 → **194034**，+186：
  `Vec_char` 一套 12 个方法新实例化；`docs/history/p88_metrics.md` 已校准）
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`limits_sync` 52 caps / 114 mirrors / 0 drift；
  `lang73-census` 24 rows 无漂移
- `docs/design/p86_metrics.md`：`lex/Lexer.type.ct` 行 650 → **642**（`+259` → `+251`；p86_docs 探针
  钉死该行）；`sh test/ast/p86_docs.sh <ct>` → 23 passed, 0 failed
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**
- 剩余 D2：**91 处**（38 文件）

### D2 切片③·emit 三张 layout 状态表 → `Vec<int>`（红证）

- 红证（T-7）：`baseline: 5c1ba9c16`，夹具 `test/gates/d2_emit_realloc.sh`
  - 命令：`sh test/gates/d2_emit_realloc.sh`
  - 原始输出：`FAIL d2_emit_realloc: emit realloc=13 (expected <= 10)`
  - 退出码：1
- 范围：`emit/DeclWriter.type.ct` 的 `adt_layout_state` / `inst_layout_state` 与
  `emit/EmitterCore.type.ct` 的 `EmitHoistScratch.shell_emit_state` → `Vec<int>`；判据：emit 域
  clean `realloc(` ≤ 10（EmitWriters 7 + EntryWriter 3 留待后续切片）。

### D2 切片③·emit 三张 layout 状态表（绿证）

- 改动：`emit/DeclWriter.type.ct`：`int *adt_layout_state; int adt_layout_cap; int *inst_layout_state;
  int inst_layout_cap;` → `Vec<int> adt_layout_state; Vec<int> inst_layout_state;`；`init` 只设
  `ctx`/`nlife_proto`（**不再 memset 整条记录**——那会连 `use` trait 的 vptr 一起清掉，首版即
  因此段错误）；两条 `ensure_*` 从 realloc 增长改 `while (len < need) push(0)`；读 `get(i)`、
  写 `set(i, v)`。`emit/EmitterCore.type.ct`：`EmitHoistScratch.shell_emit_state` 同款 `Vec<int>`，
  `ensure_shell_emit_state` 同款。
- 死镜像：`emit/DeclWriter.type.ct` 的 `MAX_LAYOUT_ADTS`（唯一使用者是旧 `ensure_adt_layout_state`）
  与权威 `symbols/Limits.type.ct` 的 `MAX_LAYOUT_ADTS` 一并删除 → `limits_sync` **51 caps /
  113 mirrors / 0 drift**。
- `sh test/gates/d2_emit_realloc.sh` → `d2_emit_realloc: OK (emit realloc=10)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 91 → **88**（free 533、void `*` 482 不变）
- seed 重签（`selfhost/gen-seed.sh`：128 .c + 130 .h，273724 行，11312 KB）；`check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194034 → **194038**，+4；
  `docs/history/p88_metrics.md` 已校准）
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`lang73-census`（`--write-expected`）24 rows OK
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**
- 剩余 D2：**88 处**（38 文件）

### D2 切片④·grammar `Mem2Writes` 两张边表 → `Vec<T>`（红证）

- 红证（T-7）：`baseline: adb9d4b5f`，夹具 `test/gates/d2_grammar_realloc.sh`
  - 命令：`sh test/gates/d2_grammar_realloc.sh`
  - 原始输出：`FAIL d2_grammar_realloc: grammar realloc=25 (expected <= 23)`
  - 退出码：1
- 范围：`grammar/Mem2Writes.type.ct` 的 `mem2_args` / `mem2_calls` 两张进程级边表（各自的
  `*_n*` / `*_cap` 计数一起去掉）→ `Vec<struct ct_mem2_arg>` / `Vec<struct ct_mem2_call>`；判据：
  grammar 域 clean `realloc(` ≤ 23（其余 StmtMatch 6 / Expr 6 / MapBuild 5 / Parser 2 / StmtSwitch 2
  等候后续切片）。

### D2 切片④·grammar `Mem2Writes` 两张边表（绿证）

- 改动：`grammar/Mem2Writes.type.ct`：`static struct ct_mem2_arg *mem2_args; int mem2_nargs;
  int mem2_acap; struct ct_mem2_call *mem2_calls; int mem2_ncalls; int mem2_ccap;` →
  `Vec<struct ct_mem2_arg> mem2_args; Vec<struct ct_mem2_call> mem2_calls;`；`mem2_add_arg`
  / `mem2_add_call` 改局部结构体 + `len() >= CAP_LIMIT` 守卫 + `push`；读侧循环改
  `len()` 与 `at(e)->`。
- `sh test/gates/d2_grammar_realloc.sh` → `d2_grammar_realloc: OK (grammar realloc=23)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 88 → **86**
- seed 重签（`selfhost/gen-seed.sh`：128 .c + 130 .h，274700 行，11344 KB）；
  `check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194038 → **194730**，+692：
  两套 `Vec<struct ct_mem2_*>` 新实例化；`docs/history/p88_metrics.md` 已校准）
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`limits_sync` 51 caps / 113 mirrors / 0 drift；
  `lang73-census` 24 行一致
- **source-audit H3**：`static Vec<…> mem2_args/mem2_calls` 被 H3 判为「mutable file-scope global」
  （旧 `struct … *` 指针形态已在基线里）→ 按工具支持的显式例外加 `ct-audit: allow H3 -- …` 注释
  （注释须落在声明行前 3 行内）；`source_audit_gate --ct <ct>` 现 **572 H findings, 0 over baseline**。
  顺带发现 `tools/ct_audit_all.py` 的缓存键只哈希根单元（main.ct）+ ct 二进制、不含被 import 单元
  → 改了被 import 的 .ct 而 ct 二进制未变时会命中过期 facts（表现为 `node … (return) has no span`）；
  本次以清 `.temp/ctaudit-cache` 规避（建议另立小卡修缓存键）。
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**（静默环境重跑；此前一次因并行压测下
  `c2p/limits` 偶发红，探针单独 3 次 + `check-ast.sh` 单独重跑均绿，判定为负载偶发）
- 剩余 D2：**86 处**（34 文件）

### D2 切片⑤·lir `LowerLoops` 两张栈表 → `Vec<int>`（红证）

- 红证（T-7）：`baseline: d0ea6b75b`，夹具 `test/gates/d2_lir_realloc.sh`
  - 命令：`sh test/gates/d2_lir_realloc.sh`
  - 原始输出：`FAIL d2_lir_realloc: lir realloc=4 (expected <= 2)`
  - 退出码：1
- 范围：`lir/LowerSession.type.ct` 的 `LowerLoops.loops` / `LowerLoops.breaks` → `Vec<int>`
  （`loopcap`/`breakcap` 去掉，`nloops`/`nbreaks` 计数保留）；`Lower.h.ct` 的 init/free 三处、
  `CleanupPlanner.type.ct` 的 push/peek 四处同步；判据：lir 域 clean `realloc(` ≤ 2
  （`LModule` 的通用 reserve + `LowerExpr` 的 `CondText` 留待后续）。

### D2 切片⑤·lir `LowerLoops`（绿证）

- 改动：`lir/LowerSession.type.ct`：`LowerLoops.loops`/`breaks`（`int *` + `loopcap`/`breakcap`）→
  `Vec<int> loops; int nloops; Vec<int> breaks; int nbreaks;`；`dispose` 改 `release()`（len>0 守卫）；
  `lir/Lower.h.ct` 两处 init 块 + 两处 free 块改 `if (len>0) release(); n*=0;`；
  `lir/CleanupPlanner.type.ct` 的 `lw_push_break`/`lw_push_loop` 改 `push(block)`（失败置 hard）；
  `lw_peek_break`/`lw_peek_loop` 读 `get(n-1)`。
- `sh test/gates/d2_lir_realloc.sh` → `d2_lir_realloc: OK (lir realloc=2)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 86 → **84**、free 533 → 527
- seed 重签（`selfhost/gen-seed.sh`：128 .c + 130 .h，274698 行，11344 KB）；`check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194730 → **194733**，+3：
  `LowerStmt.c`；`docs/history/p88_metrics.md` 已校准）
- 回归发现（check-all 抓出）：首版把 `LowerStmt` 的两处计数递减（`nbreaks--` / `nloops--; nbreaks--`）
  只减计数不弹栈 → Vec 的 `push` 追加到旧行之后，`p40_break_continue` 输出错
  （`p40_break_continue: program output differs`）。修：递减处同时 `pop()`；复跑该夹具 MATCH。
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`limits_sync` 51 caps / 113 mirrors / 0 drift；
  `lang73-census` 24 行一致；`source_audit_gate` 572 H / 0 over baseline（清过 cache）
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**（修完 `LowerStmt` pop 后的重跑）
- 附带：切片④推送的 CI run **51690879217**（tip `d0ea6b75b`）**三 job 全绿**（ubuntu-gcc / ubuntu-clang-smoke / macos-clang 均 success）
- 剩余 D2：**84 处**（33 文件）

### D2 切片⑥·emit `EntryWriter` 的 header-plan 备忘 + dedupe 行 → `Vec`（红证）

- 红证（T-7）：`baseline: a2008b543`，夹具 `test/gates/d2_emit2_realloc.sh`
  - 命令：`sh test/gates/d2_emit2_realloc.sh`
  - 原始输出：`FAIL d2_emit2_realloc: emit realloc=10 (expected <= 7)`
  - 退出码：1
- 范围：`emit/EntryWriter.h.ct` 的 `plan_hdr_state`（`int *` + `plan_hdr_cap` 备忘）→ `Vec<int>`；
  `ct_spell_plan_add_mappro` 的局部去重行 `seen`（`const char **` + `seencap`/`nseen`）→
  `Vec<char *>`；判据：emit 域 clean `realloc(` ≤ 7（EmitWriters 7 留待最后一刀）。

### D2 切片⑥·emit `EntryWriter` 备忘 + dedupe/reach 行（绿证）

- 改动：`emit/EntryWriter.h.ct`：`int *plan_hdr_state; int plan_hdr_cap;` → `Vec<int> plan_hdr_state;`，
  `ct_plan_hdr_state` 改 `while (len < ninst) push(0)` + `set(i, 0)` 清零，读侧 `get(ii)`/写侧 `set(ii, v)`
  （`ct_plan_hdr_insts` 两处）；`ct_spell_plan_add_mappro` 的局部 `seen` → `Vec<char *>`、
  `reach` → `Vec<int>`（`push`/`get`/`set`/`len`，错误路径 `len>0 release()`）；该函数的
  `calloc`/`free` 全去 → source-audit H4 清零（574→571 的后半：H4 一条）。
- `sh test/gates/d2_emit2_realloc.sh` → `d2_emit2_realloc: OK (emit realloc=7)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 84 → **81**、free 527 → 516、void `*` 482 → 475
- seed 重签（128 .c + 130 .h，274696 行，11344 KB）；`check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194733 → **194729**，−4；
  `docs/history/p88_metrics.md` 已校准）
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`limits_sync` 51 caps / 113 mirrors / 0 drift；
  `lang73-census` 24 行一致；`source_audit_gate` **571 H / 0 over baseline**
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**
- 剩余 D2：**81 处**（32 文件；emit 域只剩 `EmitWriters` 7 处）

### D2 切片⑦·emit `EmitWriters` 收尾（红证）

- 红证（T-7）：`baseline: e3d240ade`，夹具 `test/gates/d2_emitw_realloc.sh`
  - 命令：`sh test/gates/d2_emitw_realloc.sh`
  - 原始输出：`FAIL d2_emitw_realloc: emit realloc=7 (expected 0)`
  - 退出码：1
- 范围：`emit/EmitWriters.h.ct` 的 `EmitHoistScratch.hoist_calls` / `stmt_hoists`、`EmitIntoScratch.into_nodes`
  → `Vec<int>`；`hoist.reach` 文本缓冲 → `Vec<char>`；`hoist_receiver_now` / `hoist_scan_seen` 的局部
  `chain` → 局部 `Vec<int>`；最后一处 `self->p` → `Vec<char>`；判据：**emit 域 clean `realloc(` = 0**。

### D2 切片⑦·emit `EmitWriters` 收尾（绿证）

- 改动：`emit/EmitterCore.type.ct`：`EmitHoistScratch.hoist_calls` / `stmt_hoists` / `reach`、
  `EmitIntoScratch.into_nodes` → `Vec<int>`（`*cap` 全去，`n*` 计数保留）；`emit/EmitWriters.h.ct`：
  三条 `ensure_*_capacity` 改 `push(0)` 循环，`hoist_receiver_now` / `hoist_scan_seen` 的局部
  `chain` 改局部 `Vec<int>`（`push`/`get`/`len`/`release`），`EmitBuf.p` 改 `Vec<char>`
  （`eb_put` 改 `push` 循环），`reach` 三处读改 `get`/`set`；
  `emit/DeclWriter.type.ct` / `ShellWriter.type.ct` 三处 reach 环改 `get`/`set`；
  `emit/EmitInvariant.type.ct` 的 `hoist_calls[i]` / `into_nodes[j]` 读数改 `get(i)`。
- 死镜像：`MAX_HOISTS` / `MAX_INTOS`（唯一使用者是旧 init 容量）从 `EmitWriters` 与权威
  `symbols/Limits.type.ct` 删除 → `limits_sync` **49 caps / 111 mirrors / 0 drift**。
- 语言面踩坑（记入卡）：Ct 的 `for` 初始化声明**出循环作用域仍可见**（`int hn = …` 写在循环体内
  却被判为函数作用域，循环外再用同类型 `hn` 报「borrowed view invalidated」）——本片把读取变量
  提到函数作用域规避；另 `Vec` 的 `get` 在嵌套调用之后再被借用读取会触发同一诊断，故先快照到
  第二个 `Vec` 再读。
- `sh test/gates/d2_emitw_realloc.sh` → `d2_emitw_realloc: OK (emit realloc=0)`
- `tools/gates/libc-ratchet-baseline.tsv` 收紧：realloc 81 → **74**、free 516 → 500、memcpy 87 → 86
- seed 重签（128 .c + 130 .h，274725 行，11356 KB）；`check-seed` 两轮逐字节（EXIT=0）
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194729 → **194758**，+29；
  `Emitter.h.ct` 1847 → 1848；`docs/history/p88_metrics.md` 已校准）
- `dogfood_metrics --check` OK；`type_cap_report --check` OK；`lang73-census` 重写；`source_audit_gate`
  571 H / 0 over baseline
- `bash selfhost/check-all.sh` → 首轮红（`306_adt_or_pattern` 生成 C 不警告自由；`p85/spike`、
  `p85/m0`、`p88/emit` 的语料哈希随动），根因见下条；修后见「切片⑦ 复核修正」。
- 剩余 D2：**74 处**（31 文件）；**emit 域已归零**（`realloc` 0）

### 切片⑦ 复核修正（check-all 抓出的真实回归）

首版把 `EmitBuf`（or-pattern 条件访问器的缓冲）改 `Vec<char>` 后，`306_adt_or_pattern` 生成的
`int r = (;` 是坏 C。定位过程（记录在案，避免重犯）：

1. 局部记录 `struct EmitBuf b;` 的 `Vec` 字段**不由声明清零**，而 record-drop（`use` trait 的
   vtable）会被编译器**隐式释放**，释放的是未初始化句柄 → 段错误；
2. 用 `memset` 清零会**连 vtable 指针一起清掉** → 通过 `b` 的 vtable 调用变成空指针；
3. 把装配改用自由函数 `or_buf_*` 后首版仍坏，因为 Ct 的 `for` 初始化声明**逃出循环作用域**
   （循环体里 `int hn = …` 在循环外仍可见/冲突），以及同类型变量重名触发「borrowed view
   invalidated」误报；
4. 最终形态：**文件级自由函数** `or_buf_add(Vec<char>*, …)` + `or_buf_signed(Vec<char>*, int)`
   （十进制由 `Vec` 逐位追加后就地反转，不用 `snprintf`、不用定长 `char[]`）装配到一个**局部
   `Vec<char>` 行**，最后 `InternNs::intern_len` 落文本；`EmitBuf` 结构体与 `EmitBufOps`
   trait 整体退役。
5. 结果：`306_adt_or_pattern` 生成的 C 恢复为
   `((_ct_match0.tag == 0) ? … : (_ct_match0.tag == 1) ? … : …)`；`check-seed` 两轮逐字节；
   `d2_emitw_realloc` emit=0；`libc-ratchet` realloc 74 / free 491 / void\* 472；
   `dogfood_metrics` OK（`fixed_buf`/`array_field` 回落到基线）；
   `source_audit_gate` 0 over baseline；`p88` 9/0（emitted 194881）。
6. **`bash selfhost/check-all.sh` → OK（17 hard gates green）**（修正后全量复跑）。

### D2 切片⑧·`symbols/Symbols` 单点 grower（红证，按 `symrows-private-helper` 裁决）

- 裁决（`battle/symrows-private-helper`，2026-12-25）：D2 在 `Symbols` 采**单点 grower**（`symbols` 域
  `realloc` 17 → 3），**不做**类型化 push；同时登记 LANG 债「companion 方法可单元私有 / helper 可收
  `self`」——**不得**把 17→3 写成「已容器化」。
- 红证（T-7）：`baseline: 5510c98f9`，夹具 `test/gates/d2_symbols_realloc.sh`
  - 命令：`sh test/gates/d2_symbols_realloc.sh`
  - 原始输出：`FAIL d2_symbols_realloc: symbols realloc=17 (expected <= 3)`
  - 退出码：1

### D2 切片⑧·`symbols` 单点 grower（绿证）

- 改动：`symbols/Symbols.type.ct` 14 处各自「倍增 + `realloc` + `memset`」块改调唯一
  `SymRows::rows_ensure`（语义：同倍增、同零填充、同 CAP_LIMIT/OOM 口径）；需要模板填充的两处
  （`MethodSig` 的 `g_msig_template`、`StructTmpl` 的 `g_structtmpl_template`）改为 grow 后按下标填。
- **`Symbols.h` 不动**：`module_check --externals --leaves Symbols` 仍 19 / cap 10，
  `ct_Vec_symbols__` 仍 0；**不做**类型化 push（`battle/symrows-private-helper` 裁决 + LANG 债）。
- `sh test/gates/d2_symbols_realloc.sh` → `symbols realloc=3`（本单元 1 + `SymbolsTypeText` 2）。
- `libc-ratchet`：`realloc` 全树 **74 → 60**；**登记例外**（`tools/gates/libc-ratchet-baseline.tsv`）：
  `Symbols.type.ct` 的 `void *` **15 → 29**——签名统一的 `rows_ensure(void **…)` 让 14 处转型收敛到
  1 处，代价是此单元多 14 个 `void *`；`realloc` 减少 14、`void *` 增加 14，属同一笔交易的记账。
- seed 重签（128 .c + 130 .h，274628 行，11360 KB）；`check-seed` 两轮逐字节（EXIT=0）。
- `sh test/ast/p88_metrics.sh <ct>` → **9 passed, 0 failed**（`emitted_after` 194881 → **194658**，−223）。
- `dogfood_metrics --check` OK；`limits_sync` 49/111/0；`type_cap_report` OK；`lang73-census` 重写；
  `source_audit_gate` 0 over baseline。
- **回归修正**：首版 `AdtReg::ensure` 误把 `nrows` 设成容量（原语义是「预分配 MAX_ADTS，`nrows` 仍计数」），
  导致 `ct_adt_find` 对空行 `strcmp(NULL)` 段错误 → 已修回原语义并重签。
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**
- 剩余 D2：**60 处**（30 文件）。

### D2 切片⑩·grammar `StmtSwitch` label/goto 行收敛（红→绿）

- 红证（T-7）：`baseline: 8af47125f`，夹具 `test/gates/d2_grammar3_realloc.sh`
  - 原始输出：`FAIL d2_grammar3_realloc: grammar realloc=23 (expected <= 22)`，退出码 1
- 改动：`grammar/StmtSwitch.type.ct` 的 `ensure_label_capacity` / `ensure_goto_capacity` 是同样八行
  写两遍，收敛为 `Stmt::ensure_label_rows`（`static` 类内助手，同文件内调用无前向声明问题）。
- 绿：`d2_grammar3_realloc: OK (grammar realloc=22)`（grammar 23 → 22；全树 60 → 59）。
  seed 重签 274617 行 + `check-seed` 两轮逐字节；p88 9/0（emitted 194658 → **194647**）；
  `libc-ratchet` OK（`StmtSwitch` 行 `realloc` 2 → 1）；dogfood/type_cap/limits/census/source_audit 全绿。
- 参照：切片⑧ 的 CI run `51741589244`（tip `8af47125f`）**三 job 全绿**（ubuntu-gcc / ubuntu-clang-smoke /
  macos-clang 均 success）。
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**；剩余 D2：**59 处**（30 文件）。
- 参照记录（切片⑨ 的教训）：`StmtMatch` 那类 `.type.ct` 单元**不能定义文件作用域函数**，
  且 companion `MatchGroupNs` 有 12 方法上限 —— 共用 grower 无合法落点，该单元 D2 到此为止。

### D2 切片⑫·`build/AmalgamWriter` 三个 grow 收敛（绿证，按 battle `d2-charstr-ratchet`）

- 红证（T-7）：`baseline: 9c05ea5f7`，夹具 `test/gates/d2_build_realloc.sh`
  - 原始输出：`FAIL d2_build_realloc: build realloc=10 (expected <= 9)`，退出码 1
- 裁决约束：共用 grower 取 **`int` 槽位基址**（`AmalgamWriterTextNs::amal_rows_grow(int *rows, …)`），
  调用点保留各自原有的类型转换 —— **不新增任何 `char *` 拼写**（本单元 285 不变，全树 6886 → 6869）。
- 改动：`Amal_buf::reserve`（4096 起）、`Amal_list::add`、指针列表 add、`Tr_item` 解析行 全部改调它。
- 绿：`d2_build_realloc: OK (build realloc=7)`（build 10 → 7；全树 59 → 56）。
  `libc-ratchet` 登记例外：本单元 `void *` 0 → 1（grower 的基址形参），`realloc` 4 → 1。
  seed 重签 274624 行 + `check-seed` 两轮逐字节；p88 9/0（emitted 194647 → 194653）；
  `charstr` 棘轮 OK（6869）；type_cap / dogfood / limits / census / source_audit 全绿。
- `bash selfhost/check-all.sh` → **OK（17 hard gates green）**
- 缺口 D2：**56 处**（30 文件）。

## D2 收口记录（DEV，2026-12-25）

**结果**：全树干净 `realloc(` 由 D2 开工时的 **95** 降到 **56**（30 文件）；已落地 **10** 个切片（⑨/⑪/⑬ 受阻未落地）：

| 切片 | 内容 | 提交 | 域计数 |
| --- | --- | --- | --- |
| ① | tir `TGraph` nodes/edges → `Vec<Tnode>`/`Vec<Tedge>` | `a33737a27` | 95 → 94 |
| ② | source `LineIndex.starts` → `Vec<int>`、lex `cbuf` → `Vec<char>` | `5c1ba9c16` | 94 → 91 |
| ③ | emit 三张 layout 状态表 → `Vec<int>` | `adb9d4b5f` | 91 → 88 |
| ④ | grammar `Mem2Writes` 两张边表 → `Vec<struct …>` | `d0ea6b75b` | 88 → 86 |
| ⑤ | lir `LowerLoops` 两张栈表 → `Vec<int>` | `a2008b543` | 86 → 84 |
| ⑥ | emit `EntryWriter` plan_hdr/seen/reach → `Vec` | `e3d240ade` | 84 → 81 |
| ⑦ | emit `EmitWriters`（emit 域归零） | `0693688b0` | 81 → 74 |
| ⑧ | symbols 域收敛到单点 grower（75 处 → 3） | `8af47125f` | 74 → 60 |
| ⑩ | grammar `StmtSwitch` label/goto 行收敛 | `27335d28b` | 60 → 59 |
| ⑫ | build `AmalgamWriter` 三个 grow 收敛（`char *` 反降 17） | `281cbd403` | 59 → 56 |

**结构性阻挡（三次实测受阻；2026-12-26 battle `sh195-d2-acceptance` 判 A：仅证明
三个特定设计会撞墙，未证明不存在落点，故不得据此豁免 D2）**：

1. **`.type.ct` 单元不能定义文件作用域函数**（`a .type.ct unit cannot define a function`）——
   切片⑨（`StmtMatch`）、⑪（`PkgLock`）撞此。
2. **companion / namespace 方法数 ≤ 12**（`type_cap_report`，D-067 B1-6）——
   切片⑨（`MatchGroupNs` 13）、⑪（`PkgLockNs` 13）同撞。
3. **`.h.ct` 里新增文件级 helper 会触发治理门禁**：`free_fn_check` 要求带
   `ct-free: <cat>` 标签，而带上之后 **source-audit H7** 又把「新增 pure/factory 标签」判红——
   切片⑬（`Parser`）撞此，除非把 H7 降级为「允许新增标签」，那是决策级改动。

**剩余 56 处的构成**：`StmtMatch` 6（受阻挡 1+2）、`Expr` 6（`.h.ct`，受阻挡 3）、
`PkgLock` 5（受 1+2）、`MapBuild` 5（`.h.ct`，受 3）、`Module`/`Sh`/`Parser` 等零散 34。
4 个受阻簇 **22 处仍是可增长的行/文本表，不是非容器化对象**；余 34 处中确有单次
`realloc` 文本块/`calloc` 首次扩容/`Sh.h.ct` 三个变参格式化器等候选非射程对象，但
是否属「大表」射程必须由 REQ/REV 逐条枚举裁定；在此之前 56 处全部计为未达标
（battle `sh195-d2-acceptance` A，2026-12-26）。

**结论（DEV 提案，已被 battle `sh195-d2-acceptance` 判 A 否决；仅留作历史）**：
D2 在现有语言与治理下已到收益边界——**三处结构性阻挡各对应一条 LANG/治理债**：

- LANG 债 A：companion 方法可声明为「本单元私有」（不出 header、不受 12 方法上限）；
- LANG 债 B：`.type.ct` 允许带 `ct-free` 标签的单元私有 helper；
- 治理债 C：`source_audit` H7 允许「有理由的」新增 ct-free 标签（与 H4/H5 的 baseline 机制对齐）。

两场既有 battle（`symrows-private-helper`、`d2-charstr-ratchet`）只裁 Symbols 单点 grower
与 `char *`/`void *` 形参，**未裁**三处阻挡；三条 LANG/治理债尚未立卡；
D2 验收口径**不得**据此改为「边界」——battle `sh195-d2-acceptance`（2026-12-26）判 A：
验收仍为 `realloc` 直调归零，56 处不达标，SH-195 当前窗不关闭；改口径须 REQ/REV 或
新 battle 逐条枚举（[D-108](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-108.md)）。`SH-194` pin 已由 57 收紧到
56（`StmtSwitch` realloc 2→1），只降不升，但仍只是「冻结存量」，不是 D2 达标。

## 复核（checker-sh195，2026-12-26）—— 未通过；卡保持 open

Checker（独立 subagent，HEAD `cb8911478`）结论：**D3 部分通过、D4 部分通过、D2 未通过**；
不建议关闭或标记为 verified。本席未改源码；本次只修复了 SH-230 引入的夹具接口回归。

- **D3**：`python3 tools/dogfood_metrics.py --print` 的 16 域 `snprintf=0`；
  `libc-ratchet`、`type_cap`、`charstr-ratchet`、`adt-signals` 与 `check-seed` 两轮
  逐字节均通过。但 D3 的 6 个夹具因 SH-230 把 ADT 表前置而失败（`d3_snprintf_zero`
  用 `NR>1`，其余按 `$1==domain` 取首行）；且无“命名输出逐字节”对比夹具。
- **D4**：`switch=0`，16 域满足；但 19 个 D4 夹具同因表序失败。`match` 共 75 处，
  63 处是 `match ((Enum){ ... })` 合成类型转换，payload ADT 仍 0 enum/0 arm；
  “判定核心 match 化”的验收口径未澄清。
- **D2**：`realloc(`=56/30 文件与收口记录一致；但收口记录称 12 切片、表内只列 10 个
  已落地提交（⑨/⑪/⑬ 受阻未落）；`SH-194` 基线 pin 合计 57、实测 56（`StmtSwitch`
  pin 2 对 1，切片⑩未收紧）；4 个受阻簇（StmtMatch 6、Expr 6、MapBuild 5、PkgLock 5，
  共 22 处）仍是可增长的行/文本表；三处阻挡中 `.type.ct` 禁自由函数与 12 方法帽是
  真实规则/门禁，但方法帽的 companion 仍有方法余量，“不可绕”未证明；H7 是政策限制；
  引用的两场 battle（`symrows-private-helper`、`d2-charstr-ratchet`）未裁决这三项；
  三条 LANG/治理债未见对应卡。卡顶验收与 master-schedule:133 仍写 realloc 归零；
  D2 收口记录单方面改写口径无 REQ/REV/battle 裁定。
- **check-all**：checker 启动后因耗时中止，未得完整绿；卡面引用的 D4 CI run
  `51335375405` 针对 `fbd642f21`，早于 D3 最终提交 `d88a7c500` 和 SH-230 `a297aab0e`。
- **本次修复（2026-12-26）**：SH-230 表序回归已修——新增 `--print-main`，31 个
  D3/D4 夹具改读，聚合 `sh195_metrics_consumers.sh` 32/32 并接入 `check-ast` gate 8
  （红 `5288e71c4` → 修 `0b585f9ff`）。该修复不改变 D2 未通过、D4 口径未澄清的结论。
- **后续**：D2 验收口径先由 REQ/REV 裁定；若以“三处阻挡不可绕”放宽，需新开 battle
  （现有两场不覆盖）；D4 需明确 `switch=0` 与真正 ADT `match` 化的边界；最终验收提交
  上重跑 `check-all`/目标夹具；卡保持 open。

## battle `sh195-d2-acceptance`（2026-12-26，判 A / ADR D-108）

battle 判 **A（严格归零）**：D2 验收维持 `realloc` 直调归零；当前 56 处不达标；
SH-195 当前窗不关闭。B（接受边界）按 §7.9 `rejected`，C 不采（事实已足以判 B 不成立）。

- 已修账：`tools/gates/libc-ratchet-baseline.tsv` 的 `StmtSwitch` realloc pin 2→1，
  pin 合计=56；本卡「12 个切片」改「10 已落地（⑨/⑪/⑬ 受阻）」；4 簇 22 处单列为
  可增长行/文本表；两场旧 battle 不再被引用为授权。
- 下一步：本窗下一批按每簇 1 切片实测 22 处可绕性（优先落 `StmtMatchNs`/`MatchArmNs`/
  `ExprNs`/`MapBuildNs` 方法余量与既有私有静态方法；`PkgLock` 在现有 12 方法内改
  grower）。实测绿则继续按 A 清零；实测红才立 LANG/治理债卡、开
  `battle/sh195-d2-residual` 并排窗。D2 口径若要改，须 REQ/REV 或新 battle。
- D3 命名逐字节专测、D4 ADT/match 口径仍待补；D3/D4 夹具已由 `--print-main` 修复
  （聚合 32/32）。

## D2 切片⑭·StmtMatch `PatGroup.binds` → `Vec<PatBind>`（2026-12-26，battle A 后首簇实测）

- 红证（T-7）：`baseline: 5a6bae56c`，`test/gates/d2_grammar4_realloc.sh`：
  `FAIL d2_grammar4_realloc: grammar realloc=22 (expected <= 21)`。
- 改动：`StmtMatch.type.ct` 的 `PatGroup.binds` 由裸数组 + 逐次 `realloc` 改为
  `Vec<PatBind>`；`pat_group_bind_add` 用 `push`，`pat_group_copy` 循环 `push`，
  `pat_group_clear` 用 `Vec.release`；`pat_group_copy` / `pat_groups_copy` /
  `pat_groups_append` 的 `src` 去 `const`（当前编译器对 `const struct` 指针上的
  Vec 方法报 `E-IR-103`；只改接收者限定，不改语义）。
- 绿：`grammar` realloc 22→21，全树 56→55；`libc-ratchet` OK（`realloc=55`；
  `StmtMatch` realloc pin 6→5，pin 合计=55）；`d2_grammar4_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 43/43；p88 `emitted_after` 194817→195156；
  seed 重签 128 `.c` + 130 `.h` / 275266 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **55**（4 簇 21 + 零散 34）；本切片只清掉 `PatGroup.binds` 1 处，
  验收仍为 `realloc` 直调归零，继续按 battle A 的每簇实测推进。

## D2 切片⑮·StmtMatch `PatCtx` 绑定列 → `Vec<char *>`（2026-12-26，battle A 第二切片）

- 红证（T-7）：`baseline: 7b44d97e1`，`test/gates/d2_grammar5_realloc.sh`：
  `FAIL d2_grammar5_realloc: grammar realloc=21 (expected <= 18)`。
- 改动：`StmtMatch.type.ct` 的 `PatCtx.bname/btype/bpath` 三个裸数组 + 逐次 `realloc`
  改 `Vec<char *>`；`pat_bind_finish` 用 `clear` 后 `push`，读取用 `get(i)`；reset
  用 `clear`；`g_pat.nbind/bcap` 删除。`Vec<const char *>` 当前不能实例化泛型
  （`type argument 'const char *' cannot instantiate a generic struct`），故用
  `Vec<char *>` + `(char *)` 转型；池仍拥有文本，`Vec` 元素释放为空操作。
- 绿：`grammar` realloc 21→18，全树 55→52；`libc-ratchet` OK（`realloc=52`；
  `StmtMatch` pin 5→2，pin 合计=52）；`d2_grammar5_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 44/44；p88 `emitted_after` 195156→195132；
  seed 重签 128 `.c` + 130 `.h` / 275242 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **52**（4 簇 18 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片⑯·Expr `TypeSpelling.qseg` → `Vec<char *>`（2026-12-26，battle A 第三切片）

- 红证（T-7）：`baseline: f54eebc10`，`test/gates/d2_grammar6_realloc.sh`：
  `FAIL d2_grammar6_realloc: grammar realloc=18 (expected <= 16)`。
- 改动：`TypeSpelling.qseg` 的裸数组 + `qsegcap` 改 `Vec<char *>`；
  `parse_qual_path` 的 `seg` 改 `Vec<char *> *`，用 `clear`/`push`/`get`；
  `expr_static_method_target` 同步接收 `Vec<char *> *seg`；`push` 处加
  `(char *)` 转型以消除 `-Wincompatible-pointer-types`（首版 2 条告警，已修）。
- 绿：`grammar` realloc 18→16，全树 52→50；`libc-ratchet` OK（`realloc=50`；
  `Expr.h.ct` pin 6→4，pin 合计=50）；`d2_grammar6_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 45/45；p88 `emitted_after` 195132→195106；
  `lang73-census` 按 `Expr.h.ct` 新行数重 pin；seed 重签 128 `.c` + 130 `.h` /
  275215 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **50**（4 簇 16 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片⑰·ExprModes `ucalls`/`ucall_lines` → `Vec`（2026-12-26，battle A 第四切片）

- 红证（T-7）：`baseline: 4a94e2b01`，`test/gates/d2_grammar7_realloc.sh`：
  `FAIL d2_grammar7_realloc: grammar realloc=16 (expected <= 14)`。
- 改动：`ExprModes` 的 `ucalls`/`ucall_lines` 从 raw 数组 + `nucalls/ucallcap`
  改 `Vec<char *>` / `Vec<int>`；`Expr.h.ct` 候选列表改 `clear` 由 `Parser.h.ct`
  负责，detect 循环用 `len/get`，追加用 `push`；`Parser.h.ct` 的消费与 reset
  改 `ucalls.get(i)` / `ucall_lines.get(i)` / 两个 `clear`。
- 绿：`grammar` realloc 16→14，全树 50→48；`libc-ratchet` OK（`realloc=48`；
  `Expr.h.ct` pin 4→2，pin 合计=48）；`d2_grammar7_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 46/46；p88 `emitted_after` 195106→195096；
  `lang73-census` 按 `ExprCore`/`Expr.h.ct` 新行数重 pin；seed 重签
  128 `.c` + 130 `.h` / 275204 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **48**（4 簇 14 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片⑱·CallSite `arg_line`/`arg_col` → `Vec<int>`（2026-12-26，battle A 第五切片）

- 红证（T-7）：`baseline: 67e5d9615`，`test/gates/d2_grammar8_realloc.sh`：
  `FAIL d2_grammar8_realloc: grammar realloc=14 (expected <= 12)`。
- 改动：`CallSite.arg_line/arg_col` 的 raw 数组 + `argcap` 改 `Vec<int>`；
  `ensure_arg_capacity` 用 `set(need-1, 0)` 增长并保持原先零填语义；读取改
  `get(i)`；写入改 `set(i, v)`；`argcap` 判界改 `arg_line.len()`。因编译器对
  「临时量上的方法调用」报错，各函数内先绑定 `Vec<int> *arg_lines/arg_cols`
  局部指针，再调用 `len/get/set`（`Expr.h.ct` 4 处、`ExprTypes.h.ct` 2 处、
  `ExprAdtCtor.h.ct` 1 处函数）。
- 绿：`grammar` realloc 14→12，全树 48→46；`libc-ratchet` OK（`realloc=46`；
  `Expr.h.ct` pin 2→0，pin 合计=46）；`d2_grammar8_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 47/47；p88 `emitted_after` 195096→195089；
  `lang73-census` 重 pin；`MAX_ARG_POS` 随 Vec 化退休（Expr.h.ct 镜像与
  Limits 权威定义同删，limits_sync 48 caps/110 mirrors）；seed 重签
  128 `.c` + 130 `.h` / 275195 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **46**（4 簇 12 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片⑲·PkgLock report `RecBuffer` → `Vec<PkgRec>`（2026-12-26，battle A 第六切片）

- 红证（T-7）：`baseline: 4c0681037`，`test/gates/d2_pkg_realloc.sh`：
  `FAIL d2_pkg_realloc: pkg realloc=12 (expected <= 11)`。
- 改动：`RecBuffer.buf` 的 raw 数组 + `cap` + `n` 改核心 `Vec<PkgRec>`；
  `PkgLockNs::pkgo_recs_ensure` 删除（方法数 12→11）；`PkgInstall` 的
  `report_append` 零填 PkgRec 后 `push`、`report.buf[i]` 改 `at(i)`、`report.n`
  改 `len()`，init/dispose/reset 用空 Vec/释放。`PkgRec` 的 Vec 元素释放为空操作
  （指针仍归 arena/命令作用域，与原 free 数组一致）。SH-126
  `pkg_layout_check` 的 `METHODS`/`LOCK_FUNCS` 同步去掉 `recs_ensure`/
  `pkgo_recs_ensure`（45→44 helpers），`--check`/selftest 绿。
- 绿：`pkg` realloc 12→11，全树 46→45；`libc-ratchet` OK（`realloc=45`；
  `PkgLock.type.ct` realloc pin 5→4，pin 合计=45）；`d2_pkg_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 48/48；p88 `emitted_after` 195088→195416
  （Vec<PkgRec> 实例化随单元发射）；`lang73-census` 重 pin；seed 重签
  128 `.c` + 130 `.h` / 275662 行，`check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **45**（4 簇 11 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片⑳·MapBind `params`/`uses`/`sizeofs` → `Vec`（2026-12-26，battle A 第七切片）

- 红证（T-7）：`baseline: 98cdf2481`，`test/gates/d2_grammar9_realloc.sh`：
  `FAIL d2_grammar9_realloc: grammar realloc=12 (expected <= 9)`。
- 改动：`MapBind.params`/`uses`/`sizeofs` 三列改 `Vec<char *>` / `Vec<int>` /
  `Vec<int>`；删 `pcap`；`ensure_params` 只 append 新槽（空串/0）；写入改 `set`，
  读取改 `get`；`MapBuild.h.ct` 的 `MAX_PARAMS` 镜像随最后使用消失删除
  （limits_sync 48 caps / 109 mirrors）；`EmitWriters`/`DeclWriter`/`EmitterQuery`
  的读取同步。
- 绿：`grammar` realloc 12→9，全树 45→42；`libc-ratchet` OK（`realloc=42`；
  `MapBuild.h.ct` realloc pin 5→2，pin 合计=42）；`d2_grammar9_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 49/49；p88 `emitted_after` 195416→195388；
  `MapBuild.h.ct` char* 68→66（用 `b->call` 承接 capture、去掉 `pv` 与首处
  `callbuf` 的 char* 声明；charstr-ratchet 6862 绿）；`lang73-census` 重 pin；
  seed 重签 128 `.c` + 130 `.h` / 275633 行，
  `check-seed` 两轮逐字节通过。
- 未关闭 D2：余 **42**（4 簇 8 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉑·MapTable `b` → `Vec<MapBind>`（2026-12-26，battle A 第八切片）

- 红证（T-7）：`baseline: 0e96e3d13`，`test/gates/d2_grammar10_realloc.sh`：
  `FAIL d2_grammar10_realloc: grammar realloc=9 (expected <= 8)`。
- 改动：`MapTable.b` 的 raw 数组 + `bcap` 改 `Vec<MapBind>`；`ensure_binds`
  只 push 零填行；MapBuild 的 `MAX_METHODS` 镜像删除（limits_sync 48 caps /
  108 mirrors）；`EmitWriters`/`DeclWriter`/`EntryWriter`/`Module`/`ExprBinding`/
  `Expr`/`TypeInfer` 的 `m->b[i]` 改 `m->b.at(i)`。因 Vec 方法不能在 `const`
  MapTable 上调，`map_row_live`/`ct_map_row_live` 接收者去 const；直接写
  `pm->b.at(bi)->shadowed` 用局部 `struct MapBind *row` 中转。
- 绿：`grammar` realloc 9→8，全树 42→41；`libc-ratchet` OK（`realloc=41`；
  `MapBuild.h.ct` realloc pin 2→1，pin 合计=41）；`d2_grammar10_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 50/50；p88 `emitted_after` 195388→195754；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 276140 行，
  `check-seed` 两轮逐字节通过；charstr 仍 6862。
- 未关闭 D2：余 **41**（4 簇 7 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉒·`ct_pkg_lock_roots` 的 lrows → `Vec<LockParsedRow>`（2026-12-26，battle A 第九切片）

- 红证（T-7）：`baseline: 27e2e6655`，`test/gates/d2_pkg2_realloc.sh`：
  `FAIL d2_pkg2_realloc: pkg realloc=11 (expected <= 10)`。
- 改动：`ct_pkg_lock_roots` 本地 `struct LockParsedRow *lrows` + `rowcap` 改
  `Vec<LockParsedRow> lrows`；`pkg_lockparsed_ensure` 改为 `Vec` 指针、只 append
  零填行；`row = lrows.at(nrow)`、`lrows[i]` 改 `lrows.at(i)`；删除 PkgLock
  一处 realloc（PkgLock 方法签名变，函数名保留）。
- 绿：`pkg` realloc 11→10，全树 41→40；`libc-ratchet` OK（`realloc=40`；
  `PkgLock.type.ct` realloc pin 4→3，pin 合计=40）；`d2_pkg2_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 51/51；p88 `emitted_after` 195754→196125；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 276653 行，
  `check-seed` 两轮逐字节通过；charstr 6862；pkg_layout 仍绿。
- 未关闭 D2：余 **40**（4 簇 6 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉓·`pkg_verify_lock` 的 LockRow 行块 → `Vec<LockRow>`（2026-12-26，battle A 第十切片）

- 红证（T-7）：`baseline: c7e631afb`，`test/gates/d2_pkg3_realloc.sh`：
  `FAIL d2_pkg3_realloc: pkg realloc=10 (expected <= 9)`。
- 改动：`pkg_lockrows_ensure` 改 `Vec<LockRow> *`、只 append 零填行；
  `pkg_verify_lock` 签名改 `Vec<LockRow> *rows`（去 `cap`），行填充先
  `row = rows->at(*nlock)` 再写字段，重复检查改读 `rows->at(i)`；三处调用方
  （`pkg_update` / `pkg_verify` / `PkgInstall`）本地 `lrows` 改 Vec、去
  `lockcap`/`lrows=NULL`；PkgInstall 的 `ipath` 直写经局部 `struct LockRow *lrow`
  中转（避免 `.at()` 直写）。
- 绿：`pkg` realloc 10→9，全树 40→39；`libc-ratchet` OK（`realloc=39`；
  `PkgLock.type.ct` realloc pin 3→2，pin 合计=39）；`d2_pkg3_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 52/52；p88 `emitted_after` 196125→196504；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 277174 行，
  `check-seed` 两轮逐字节通过；charstr 6862；pkg_layout 仍绿。
- 未关闭 D2：余 **39**（4 簇 5 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉔·roots/notes 与 cqueue → `Vec<char *>`（2026-12-26，battle A 第十一切片）

- 红证（T-7）：`baseline: 092cadec8`，`test/gates/d2_pkg4_realloc.sh`：
  `FAIL d2_pkg4_realloc: pkg realloc=9 (expected <= 8)`。
- 改动：`ct_pkg_lock_roots` 签名改 `Vec<char *> *roots/notes`（去 `rootcap`/
  `notecap`），`pkg_ptrrows_ensure` 删除，roots/notes 用 `set` 增长；Driver 的
  `char **roots/notes` 改 `Vec<char *>`、读用 `get`；PkgInstall 的 `cqueue` 也改
  `Vec<char *>`（同为 `pkg_ptrrows_ensure` 调用方）；PkgLock 的
  `MAX_PKG_DEPS` 镜像与 `pkg_layout_check.LOCK_FUNCS` 中 `pkg_ptrrows_ensure`
  同步删除（limits_sync 48 caps / 107 mirrors）。
- 绿：`pkg` realloc 9→8，全树 39→38；`libc-ratchet` OK（`realloc=38`；
  `PkgLock.type.ct` realloc pin 2→1，pin 合计=38）；`d2_pkg4_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 53/53；p88 `emitted_after` 196504→196500；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 277169 行，
  `check-seed` 两轮逐字节通过；charstr 6859；pkg_layout 绿。
- 未关闭 D2：余 **38**（4 簇 4 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉕·`LockBuffer` 文本 → `Vec<char>`（2026-12-26，battle A 第十二切片）

- 红证（T-7）：`baseline: d9eca9bc4`，`test/gates/d2_pkg5_realloc.sh`：
  `FAIL d2_pkg5_realloc: pkg realloc=8 (expected <= 7)`。
- 改动：`LockBuffer.buf` 的 `char *` + `cap` + `len` 改 `Vec<char>`（保留
  `rows`）；删除 `PkgLockNs::pkgo_lock_reserve` 与 PkgLock 的 `MAX_LOCK` 镜像
  （limits_sync 48/106）；新增 `PkgLockNs::pkgo_lock_append` 逐字符 append，
  PkgInstall 的 `lock_append`/最终 kept 文本都走它；写文件前才补 NUL，
  `fputs` 用 `buf.at(0)`。
- 中途试过在 PkgInstall 用 `Str` 视图避免 char*，但生成的 seed 因此依赖
  `Str.shim.h`，`check-seed` 失败；改为 PkgLock 侧 helper（PkgLock charstr 仍在
  42 pin 内），seed 恢复自包含。
- 绿：`pkg` realloc 8→7，全树 38→37；`libc-ratchet` OK（`realloc=37`；
  `PkgLock.type.ct` realloc pin 1→0，pin 合计=37）；`d2_pkg5_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 54/54；p88 `emitted_after` 196500→196461；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 277128 行，
  `check-seed` 两轮逐字节通过；charstr 6857；pkg_layout 33 个 pkgo_*；
  selftest 探针改用 `append_words`（原 `lock_reserve` 已删）。
- 未关闭 D2：余 **37**（4 簇 3 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉖·shared map table → `Vec<MapTable>`（2026-12-26，battle A 第十三切片）

- 红证（T-7）：`baseline: d1f8525f3`，`test/gates/d2_grammar11_realloc.sh`：
  `FAIL d2_grammar11_realloc: grammar realloc=8 (expected <= 7)`。
- 改动：`ParseTables.maps` 改 `Vec<MapTable>`，删除 `g_maps` 静态堆块；
  `ExprCore`/`MapBuild`/`EmitterCore`/`TypeCheck` 的绑定槽改 `Vec<MapTable> *`，
  三个 bind cast 同步；`MapBuild.ensure_maps` 只 push 零填行，MapBuild 的
  `MAX_MAPS` 镜像删除（limits_sync 48 caps / 105 mirrors）；所有
  `(*...maps)[i]` 读改 `->at(i)`；`MapTableNs::bind_at` 新增为宿主 helper
  （`MapTable` 是 row，直接加方法会被 type_cap 拒绝；types.tsv 登记为 host），
  避免在临时行上链式 `.b.at`；`ParseUnit`/`Expr`/`Stmt` 的基址读取改 `at(0)`，
  `EntryMap::map_at` 同步。
- 绿：`grammar` realloc 8→7，全树 37→36；`libc-ratchet` OK（`realloc=36`；
  `MapBuild.h.ct` realloc pin 1→0，pin 合计=36）；`d2_grammar11_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 55/55；p88 `emitted_after` 196461→196939；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 277879 行，
  `check-seed` 两轮逐字节通过；charstr 6857；type_cap 84 pinned 类型；新 host
  `program/MapTableNs` 已入 types.tsv。
- 未关闭 D2：余 **36**（4 簇 2 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉗·PatGroup 文本与 arm 文本 → `Vec<char>`（2026-12-26，battle A 第十四切片）

- 红证（T-7）：`baseline: 528896493`，`test/gates/d2_grammar12_realloc.sh`：
  `FAIL d2_grammar12_realloc: grammar realloc=7 (expected <= 6)`。
- 改动：`PatGroup.conds` / `sig` 与 `pat_arm_finish` / `pat_bind_merge` 的
  `out`/`enc` 由 `char *` + len/cap 改 `Vec<char>`（始终留尾 NUL）；
  `MatchGroupNs.pat_buf_put` 改逐字符 append（先 pop 旧 NUL，再补新 NUL）；删除
  StmtMatch 的 `CAP_LIMIT` 镜像（limits_sync 48 caps / 104 mirrors）；
  `pat_group_clear`/`pat_group_copy` 按 Vec 处理，不再 `free(conds/sig)`。
- 绿：`grammar` realloc 7→6，全树 36→35；`libc-ratchet` OK（`realloc=35`；
  `StmtMatch.type.ct` realloc pin 2→1，pin 合计=35）；`d2_grammar12_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 56/56；p88 `emitted_after` 196939→196946；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 277886 行，
  `check-seed` 两轮逐字节通过；charstr 6857→6841。
- 未关闭 D2：余 **35**（4 簇 1 + 零散 34）；验收仍为 `realloc` 直调归零。

## D2 切片㉘·`PatCtx.grp` 与 base/acc → `Vec<PatGroup>`（2026-12-26，battle A 第十五切片）

- 红证（T-7）：`baseline: 68bed5f7e`，`test/gates/d2_grammar13_realloc.sh`：
  `FAIL d2_grammar13_realloc: grammar realloc=6 (expected <= 5)`。
- 改动：`PatCtx.grp` 与 `pat_parse_one` 的 `base`/`acc` 由裸数组 + `ngrp`/
  `grpcap` 改 `Vec<PatGroup>`；`pat_groups_alloc`/`copy`/`append`/`clear`
  改 Vec 接口（`append` 复用 `copy` 逐行 push 空槽再 `pat_group_copy`），删除
  最后一处 `pat_groups_append` realloc；`pat_arm_finish`/`pat_bind_finish` 的
  基址与行指针用 `at` 局部化；`pat_parse_one` 末尾用 clear+copy 代替 Vec 赋值。
- 绿：`grammar` realloc 6→5，全树 35→34；`libc-ratchet` OK（`realloc=34`；
  `StmtMatch.type.ct` realloc pin 1→0，pin 合计=34）；`d2_grammar13_realloc.sh`
  OK；`sh195_metrics_consumers.sh` 57/57；p88 `emitted_after` 196946→197292；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 278370 行，
  `check-seed` 两轮逐字节通过；charstr 6841；type_cap 84 pinned。
- **4 簇 22 处全部清零**（StmtMatch 6、Expr 6、PkgLock 5、MapBuild 5）；
  D2 仍余 **34**（全部为零散，待 REQ/REV 逐条枚举裁定是否属大表射程）；验收
  仍为 `realloc` 直调归零。

## D2 切片㉙·direct-cycle 邻接表 → `Vec<int>`（2026-12-26，零散切片）

- 红证（T-7）：`baseline: 0a799f16b`，`test/gates/d2_semantics_realloc.sh`：
  `FAIL d2_semantics_realloc: semantics realloc=3 (expected <= 2)`。
- 改动：`build_checks_cycle_check` 的本地 `int *adj` + `adj_cap`/`grown` 改
  `Vec<int> adj`，`adj.push` 追加、读用下标、末尾释放；新增
  `BuildApiNs::release_int_vec` 辅助。直接写 `adj.release()` 会触发编译器在
  `ParseUnit.h.ct:109` 的**误报**（`g_ct_cname_buf` 与 adj 无关；换 `.get`/下标
  均不能消除，去掉 release 即消失），故以跨单元 helper 释放规避，并记录为
  待查的 LANG/编译器问题。
- 绿：`semantics` realloc 3→2，全树 34→33；`libc-ratchet` OK（`realloc=33`；
  `BuildChecks.type.ct` realloc pin 1→0，pin 合计=33）；`d2_semantics_realloc.sh`
  OK；`sh195_metrics_consumers.sh` 58/58；p88 `emitted_after` 197292→197328；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 278407 行，
  `check-seed` 两轮逐字节通过；charstr 6841；type_cap 84 pinned。
- 未关闭 D2：余 **33**（全部零散）；验收仍为 `realloc` 直调归零。

## D2 切片㉚·`OwnTable.own_base` → `Vec<int>`（2026-12-26，零散切片）

- 红证（T-7）：`baseline: 305dcea2d`，`test/gates/d2_semantics2_realloc.sh`：
  `FAIL d2_semantics2_realloc: semantics realloc=2 (expected <= 1)`。
- 改动：`OwnTable.own_base` 的 raw 数组 + `own_cap` 改 `Vec<int>`；
  `own_reserve` 只 append 零槽，`own_base`/`set_own_base` 改 `get`/`set`；
  删除 Memory 一处 realloc（无新增 helper；对象为进程单例，旧数组也无 dispose）。
- 绿：`semantics` realloc 2→1，全树 33→32；`libc-ratchet` OK（`realloc=32`；
  `Memory.type.ct` realloc pin 1→0，pin 合计=32）；`d2_semantics2_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 59/59；p88 `emitted_after` 197328→197321；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 278399 行，
  `check-seed` 两轮逐字节通过；charstr 6841；type_cap 84 pinned。
- 未关闭 D2：余 **32**（全部零散）；验收仍为 `realloc` 直调归零。

## D2 切片㉛·`StmtControl.labels`/`gotos` → `Vec<LabelRow>`（2026-12-26，零散切片）

- 红证（T-7）：`baseline: d6670789f`，`test/gates/d2_grammar14_realloc.sh`：
  `FAIL d2_grammar14_realloc: grammar realloc=5 (expected <= 4)`。
- 改动：`StmtControlHost` 的 `struct LabelRow *labels/gotos` + `labelcap`/
  `gotocap` 改 `Vec<LabelRow>`；`ensure_label_rows` 只 push 零填行；
  `label_find`/`StmtControl` 读改 `at`，`label_define`/`goto_define` 与
  `StmtDefer.defer_mark_block` 的写用局部 `LabelRow *row`；删除 `MAX_LABELS`
  的 Limits 权威与 StmtSwitch 镜像（limits_sync 47 caps / 103 mirrors）。
- 绿：`grammar` realloc 5→4，全树 32→31；`libc-ratchet` OK（`realloc=31`；
  `StmtSwitch.type.ct` realloc pin 1→0，pin 合计=31）；`d2_grammar14_realloc.sh`
  OK；`sh195_metrics_consumers.sh` 60/60；p88 `emitted_after` 197321→197674；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 278892 行，
  `check-seed` 两轮逐字节通过；charstr 6841；type_cap 84 pinned；
  `capacity-limits.md` 去掉 `MAX_LABELS`。
- 未关闭 D2：余 **31**（全部零散）；验收仍为 `realloc` 直调归零。

## D2 切片㉜·`ShaPaths.row` → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 5df79ffce`，`test/gates/d2_pkg6_realloc.sh`：
  `FAIL d2_pkg6_realloc: pkg realloc=7 (expected <= 6)`。
- 改动：`PkgStore` 的 `ShaPaths.row` 改 `Vec<char *>`；`sha_paths_add` 只
  `push`（保留 CAP_LIMIT 检查，push 失败释放 copy）；`sha_paths_free` 按元素
  free 后 release；`sha_paths_check`/`sha_sort`/`sha_dir_digest_mode` 改
  `get`/`set`；本地 `ShaPaths` 用 `memset` 置零；删除 `MAX_DIGEST_FILES` 的
  Limits 权威与 PkgStore 镜像（limits_sync 46 caps / 102 mirrors）。
- 绿：`pkg` realloc 7→6，全树 31→30；`libc-ratchet` OK（`realloc=30`；
  `PkgStore.type.ct` realloc pin 1→0，pin 合计=30）；`d2_pkg6_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 61/61；p88 `emitted_after` 197674→197657；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 278874 行，
  `check-seed` 两轮逐字节通过；charstr 6839；type_cap 84 pinned。
- D-83 A 档进度：StmtSwitch/PkgStore 已清，A 余 12；D2 未关闭。

## D2 切片㉝·`Diag.warns` → `Vec<Warn>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: e0a989724`，`test/gates/d2_diag_realloc.sh`：
  `FAIL d2_diag_realloc: diag realloc=1 (expected 0)`。
- 改动：`Diag.warns` 的 raw 数组 + `wcap` 改 `Vec<Warn>`；`grow_warns` 在
  需要时 push 一行动态零填 `Warn`（保留 `WARN_LIMIT` 检查）；各 `warns[i]` /
  `g_diag.warns[i]` 访问改 `at`，重置循环用局部 `Warn *w`；`release` 用
  Vec release；删除 `MAX_WARNINGS` 的 Limits 权威与 Diag 镜像
  （limits_sync 45 caps / 101 mirrors）。
- 绿：`diag` realloc 1→0，全树 29；`libc-ratchet` OK（`realloc=29`；
  `Diag.h.ct` realloc pin 1→0，pin 合计=29）；`d2_diag_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 62/62；p88 `emitted_after` 197657→198013；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 279368 行，
  `check-seed` 两轮逐字节通过；charstr 6839；type_cap 84 pinned。
- D-83 A 档进度：StmtSwitch/PkgStore/Diag 已清，A 余 11；D2 未关闭。

## D2 切片㉞·`DepList.spec` → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: a70461c4b`，`test/gates/d2_pkg7_realloc.sh`：
  `FAIL d2_pkg7_realloc: pkg realloc=6 (expected <= 5)`。
- 改动：`DepList.spec` 的 raw 数组 + `cap` 改 `Vec<char *>`；保留公开 API
  `pkg_deps_ensure`（`pkg_layout_check` / `ref1` 列名依赖），改为 push 零占位
  并保留 CAP_LIMIT；`pkg_deps_free` 与 meta 重读按 `spec.len()` free 后 release；
  新增 dep 用 `set(n, spec)`；PkgInstall/PkgLock 的 `spec[i]` 改 `get(i)`；
  Pkg/PkgInstall/PkgLock/PkgMeta 的本地 DepList 初始化改 `memset`；删除
  `MAX_PKG_DEPS` 权威/镜像（limits_sync 44 caps / 100 mirrors）。
- 绿：`pkg` realloc 6→5，全树 28；`libc-ratchet` OK（`realloc=28`；
  `PkgMeta.type.ct` realloc pin 1→0，pin 合计=28）；`d2_pkg7_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 63/63；p88 `emitted_after` 198013→197988；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 279342 行，
  `check-seed` 两轮逐字节通过；charstr 6838；type_cap 84 pinned。
- D-83 A 档进度：StmtSwitch/PkgStore/Diag/PkgMeta 已清，A 余 10；D2 未关闭。

## D2 切片㉟·index-verify `seen` 行表 → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: d7028af06`，`test/gates/d2_pkg8_realloc.sh`：
  `FAIL d2_pkg8_realloc: pkg realloc=5 (expected <= 4)`。
- 改动：`PkgCommandNs::pkg_index_verify` 的本地 `char **seen` + `cseen` 改
  `Vec<char *> seen` 并只 `push`；四个退出点改为 `seen.release()`；去重循环
  读改 `get`。本切片的本地 Vec release 未触发切片㉙ 记录的编译器误报（记录差异备查）。
- 绿：`pkg` realloc 5→4，全树 27；`libc-ratchet` OK（`realloc=27`；
  `Pkg.h.ct` realloc pin 2→1，pin 合计=27）；`d2_pkg8_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 64/64；p88 `emitted_after` 197988→198011；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 279365 行，
  `check-seed` 两轮逐字节通过；charstr 6837；type_cap 84 pinned。
- D-83 A 档进度：A 已清 5，A 余 9；D2 未关闭。

## D2 切片㊱·import 段表 → `Vec<TokView>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 421d67c73`，`test/gates/d2_grammar15_realloc.sh`：
  `FAIL d2_grammar15_realloc: grammar realloc=4 (expected <= 3)`。
- 改动：`ParseDeclOps::skip_import` 的本地 `TokView *seg` + `segcap` 改
  `Vec<TokView> seg`；每次填入行 `push`（保留 `TEXT_LIMIT` 段数上限）；读取改
  `at`；done 处 release。本切片本地 Vec release 未触发编译器误报。
- 绿：`grammar` realloc 4→3，全树 26；`libc-ratchet` OK（`realloc=26`；
  `Parser.h.ct` realloc pin 2→1，pin 合计=26）；`d2_grammar15_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 65/65；p88 `emitted_after` 198011→198364；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 279860 行，
  `check-seed` 两轮逐字节通过；charstr 6837；type_cap 84 pinned。
- D-83 A 档进度：A 已清 6，A 余 8；D2 未关闭。

## D2 切片㊲·index-refresh rows → `Vec<IndexRow>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 7d5c8bc94`，`test/gates/d2_pkg9_realloc.sh`：
  `FAIL d2_pkg9_realloc: pkg realloc=4 (expected <= 3)`。
- 改动：`pir_load_rows` 的 raw rows 数组 + `rows_cap` 改直接填调用者的
  `Vec<IndexRow>`；每个候选行用 `set(nrows, zeroed)` 占位、成功才 `nrows++`；
  `pir_sort_rows`/`pir_format_rows` 仍接基址（`rows.at(0)`，空表传 0）；失败
  路径 release；删除 `MAX_INDEX_ROWS` 权威/镜像（limits_sync 43 caps / 99
  mirrors）；调用者 `pkg_index_refresh` 改用 Vec 并在退出释放。
- 绿：`pkg` realloc 4→3，全树 25；`libc-ratchet` OK（`realloc=25`；
  `Pkg.h.ct` realloc pin 1→0，pin 合计=25）；`d2_pkg9_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 66/66；p88 `emitted_after` 198364→198715；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 280353 行，
  `check-seed` 两轮逐字节通过；charstr 6837；type_cap 84 pinned。
- D-83 A 档进度：A 已清 7，A 余 7；D2 未关闭。

## D2 切片㊳·`Parser.scratch.pend_fields` → `Vec<Field>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: d2f8bb5d4`，`test/gates/d2_grammar16_realloc.sh`：
  `FAIL d2_grammar16_realloc: grammar realloc=3 (expected <= 2)`。
- 改动：`Parser.scratch.pend_fields` 的 raw 数组 + `pendcap` 改 `Vec<Field>`；
  `parser_ensure_pend_fields` 用 push 零填行（保留 CAP_LIMIT）；登记处用局部
  `Field *f` 写，读点改 `at`；`main.ct` 的 `bind_parse` 传 `at(0)`（空表返回 0；
  Emitter 的该字段目前只存不读）；删除 `MAX_FIELDS` 权威/镜像
  （limits_sync 42 caps / 98 mirrors）。
- 绿：`grammar` realloc 3→2，全树 24；`libc-ratchet` OK（`realloc=24`；
  `Parser.h.ct` realloc pin 1→0，pin 合计=24）；`d2_grammar16_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 67/67；p88 `emitted_after` 198715→199059；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 280838 行，
  `check-seed` 两轮逐字节通过；charstr 6837；type_cap 84 pinned。
- D-83 A 档进度：A 已清 8，A 余 6；D2 未关闭。

## D2 切片㊴·调用边表 → `Vec<Call>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 5900fd543`，`test/gates/d2_grammar17_realloc.sh`：
  `FAIL d2_grammar17_realloc: grammar realloc=2 (expected <= 1)`。
- 改动：`Parser.tables.calls` 的 raw 数组 + `ncalls`/`callcap` 改 `Vec<Call> calls`
  + `ncalls`；`ExprTables.calls` 与 `EmitMapScratch.calls` 改 `Vec<Call> *`；
  `record_call` 用 `set(ncalls, zeroed)` + `at` 写行；`PuTables::call_at` 用
  `at(i)`；`EmitHeader` 用 `maps.calls->at(ci)`；`ct_expr_bind` 去掉 callcap
  参数（C ABI 内部入口同步）；`Parser` 不再 `calloc` 固定表；删除
  `MAX_CALLS` 的 Limits 权威与 Parser/ExprCallCheck 镜像
  （limits_sync 41 caps / 96 mirrors）。
- 绿：`grammar` realloc 2→1，全树 23；`libc-ratchet` OK（`realloc=23`；
  `ExprCallCheck.type.ct` realloc pin 1→0，pin 合计=23）；`d2_grammar17_realloc.sh`
  OK；`sh195_metrics_consumers.sh` 68/68；p88 `emitted_after` 199059→199395；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 281314 行，
  `check-seed` 两轮逐字节通过；charstr 6837；type_cap 84 pinned。
- D-83 A 档进度：A 已清 9，A 余 5；D2 未关闭。

## D2 切片㊵·`ImportTable.incdirs` → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 16147ef5b`，`test/gates/d2_build2_realloc.sh`：
  `FAIL d2_build2_realloc: build realloc=7 (expected <= 6)`。
- 改动：`ImportTable.incdirs` 的 `const char **` + `inccap` 改 `Vec<char *>`；
  `ensure_incdir_capacity` 用 push 零占位；`pkgroot_for` 参数改 `Vec<char *> *`；
  -I 赋值改 `set`；读取 char* 元素用 `get`（首轮误用 `at` 得到 `char **`，
  产生 7 条生成 C 警告并阻碍 p88 编译新编译器，已修正）；删除
  `MAX_INCDIRS` 的 Limits 权威与 Module 镜像（limits_sync 40 caps / 95 mirrors）。
- 绿：`build` realloc 7→6，全树 22；`libc-ratchet` OK（`realloc=22`；
  `Module.h.ct` realloc pin 当时未收紧（仍 4；切片㊶补降到 2，pin 合计=21））；`d2_build2_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 69/69；p88 `emitted_after` 199395→199370；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 281288 行，
  `check-seed` 两轮逐字节通过；charstr 6836；type_cap 84 pinned。
- D-83 A 档进度：A 已清 10，A 余 4；D2 未关闭。

## D2 切片㊶·`Unit.depu` → `Vec<int>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: c9a1706c3`，`test/gates/d2_build3_realloc.sh`：
  `FAIL d2_build3_realloc: build realloc=6 (expected <= 5)`。
- 改动：`Unit.depu` 的 raw `int *` 改 `Vec<int>`，`depcap` 保留给仍为文本块的
  `dep`；`ensure_unit_dep_capacity` 只增长 `dep`，不再 realloc `depu`；新增 dep 用
  `depu.set(ndep, d)`；各消费者改 `depu.get(...)`。`EntryWriter` 的
  `const struct Unit *uu` 改非 const（否则对 Vec 字段调用 `get` 触发
  E-IR-103）；消费者按 `.get` 取值。
- 绿：`build` realloc 6→5，全树 21；`libc-ratchet` OK（`realloc=21`，
  `Module.h.ct` realloc pin 4→2（补收切片㊵漏收的 4→3，再含本切片 3→2），
  pin 合计=21）；`d2_build3_realloc.sh` OK；`sh195_metrics_consumers.sh` 70/70；
  p88 `emitted_after` 199370→199363；`lang73-census` 重 pin；seed 重签 128 `.c` +
  130 `.h` / 281281 行，`check-seed` 两轮逐字节通过；charstr 6836；type_cap 84 pinned。
- D-83 A 档进度：A 已清 11，A 余 3；D2 未关闭。

## D2 切片㊷·generic 替换行 → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 762a0aec7`，`test/gates/d2_symbols2_realloc.sh`：
  `FAIL d2_symbols2_realloc: symbols realloc=3 (expected <= 2)`。
- 改动：删除 `TypeInstNs::text_rows_reserve`（仅 ShellWriter 调用；`rows_reserve`
  保留）；`EmitGeneric.gtparam`/`gtarg` 的 `const char **` + `gtcap`/`gtacap` 改
  `Vec<char *>`；ShellWriter 直接 `set`；`OwnHost.gtparam`/`gtarg` 改
  `Vec<char *> *`，OwnershipPlanner/EmitWriters 读取改 `get`。
- 绿：`symbols` realloc 3→2，全树 20；首轮 charstr-ratchet 报 ShellWriter
  char* 166 > 164（新增两处可省 cast），去掉对 `char *` 源字段的多余 cast 后
  charstr 6833 通过；`libc-ratchet` OK（`realloc=20`；`SymbolsTypeText.type.ct`
  realloc pin 2→1，pin 合计=20）；`d2_symbols2_realloc.sh` OK；
  `sh195_metrics_consumers.sh` 71/71；p88 `emitted_after` 199363→199303；
  `lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` / 281218 行，
  `check-seed` 两轮逐字节通过；limits 40/95；type_cap 84 pinned。
- D-83 A 档进度：A 已清 12，A 余 2；D2 未关闭。

## D2 切片㊸·类型参数字符串行池 → `Vec<char *>`（D-83 A 档，2026-12-26）

- 红证（T-7）：`baseline: 4883f489a`，`test/gates/d2_symbols3_realloc.sh`：
  `FAIL d2_symbols3_realloc: symbols realloc=2 (expected <= 1)`；聚合夹具 71→72。
- 改动：删除 `TypeInstNs::rows_reserve`（`realloc` 行池）；新增
  `rows_fill(Vec<char *> *, int)`（按 `MAX_STRUCT_TPARAMS` 起步逐行
  `calloc(MAX_TEXT)`，保留原初容量语义，不用 `realloc`）与
  `rows_free`（`source::TextNs::release` 释放行文本，再 `Vec.release()`）。
  `row_set`/`inst_split`/`impl_pat_split` 改收 `Vec<char *> *`；
  `Trait.tparam/bound/carg`、`StructDef.tparam`、`StructTmpl.tparam/bound`、
  `StructInst.carg/ctype`、`StructImpl.tparam/pat` 改 `Vec<char *>`；
  全部目标局部数组（Parser/Expr/Symbols 的 arg/ctype/tparam/bound/tn/pat/
  args/cargs/bn/bv/pargs/vals）改 `Vec<char *>`；消费者按 `.get`/`.set`/
  `.at(0)` 传参，无新增 `realloc`。
- 绿：`symbols` realloc 2→1（剩 `Symbols.type.ct` 的 B 档挂账点），全树
  `realloc` 20→**19**；`libc-ratchet` OK（`realloc=19`；`SymbolsTypeText`
  pin `realloc` 1→0，pin 合计=19）；`d2_symbols3_realloc.sh` OK；
  `sh195_metrics_consumers.sh` **72/72**；p88 `emitted_after`
  199303→**199563**；`lang73-census` 重 pin；seed 重签 128 `.c` + 130 `.h` /
  **281480** 行，`check-seed` 两轮逐字节通过；charstr 6830；limits
  40 caps/95 mirrors；type_cap 84 pinned。
- D-83 A 档进度：A 已清 **13**，A 余 **1**（`Module.h.ct` 的
  `UnitTable.units`）；D2 当前 19，D2 未关闭。

## D2 切片㊹·UnitTable.units → Vec（D-83 A 档全清，2026-12-26）

- 红证（T-7）：`baseline: b01bd7b9e`，`test/gates/d2_build4_realloc.sh`：
  `FAIL d2_build4_realloc: build realloc=5 (expected <= 4)`；聚合夹具 72→73。
- 改动：`UnitTable.units` 改为 `Vec<Unit> *`（D-037：导出结构体不能值嵌
  `Vec<Unit>`，需指针字段）；`ct_module_bind` 用 `calloc` 分配 Vec 句柄，
  `ensure_unit_capacity` 只向 Vec 追加零填 `Unit`，增长后
  `EmitBoundaryCfg::bind_units(units->at(0))`；删除 `ModuleUnits.units`
  缓存、`unitcap` 与 `MAX_UNITS`；所有 `unit_table.units[...]` 读取改
  `units->at(...)`，写点用局部 `struct Unit *`，`Unit.depu` 的嵌套
  `.get` 改局部行；基址传参改传 `units->at(0)`。编译模式不登记单元行，
  旧固定零数组让 `owner=0` 的探测读到零行；现保留一个零填 sentinel 行
  （`nunits` 仍 0）以保持该语义，并在 owner 相等性/头文件判断处补
  `owner < nunits` 边界。
- 绿：build realloc 5→4，全树 `realloc` 19→**18**（剩 4 处均非本切片）；
  D-83 A **14/14 已清，A 余 0**；`d2_build4_realloc.sh` OK；
  `libc-ratchet` `realloc=18`（Module pin 2→1，pin 合计=18）；
  `MAX_UNITS` 退休，limits **39 caps / 94 mirrors**；聚合 **73/73**；
  p88 `emitted_after` 199563→**199938**；`lang73-census` 重 pin；
  seed 重签 128 `.c` + 130 `.h` / **281995** 行，`check-seed` 两轮逐字节；
  charstr **6830**；type_cap 84 pinned。
- 主机环境限制（2026-12-27）：本机 `leaks --atExit` 在 developer mode
  disabled 下挂起（`leaks --atExit -- /usr/bin/true` 复现）；ASan/TSan 栈
  符号化也会挂起，临时 atos 超时包装可退出且保留错误类。受控
  `check-all`（隐藏 leaks + ASan/TSan atos 包装）中 l29b3 的 macOS leaks
  探针跳过，SH-151/TEST-35 的 leak 回退因 macOS ASan 不支持
  LeakSanitizer 而报 `LeakSanitizer found a leak`；用切片㊸旧编译器同环境
  复现同样失败（`/tmp/sh151-old-noleak.log`、`/tmp/test35-old-noleak.log`），
  非本切片回归。其余硬门禁通过；TSan 探针单独以 TSAN 包装
  `test34_tsan_negative.sh` 通过。**本机 `check-all` 未全绿；leak 探针
  未验证，交由 CI/主机修复后复核。**
- 宿主限制已由分支 CI 补验（2026-12-27）：对 `issue/sh195-d2-units`
  （`29c342818`）执行 `workflow_dispatch` run **51996075772**，`macos-clang`
  / `ubuntu-gcc` / `ubuntu-clang-smoke` 三作业全部 success；随后合并并
  push 到 main。本机仍受 `leaks`/developer mode 限制，故保留上述本地
  限制记录，leak/LSan 以 CI 为准。
- D-83 A 档全清；B/C 站点标签与 hybrid 门禁见下方切片㊺；D-84 已核定 18 处
  六组台账（豁免 4/随行 14），D2 按 A14 清 + 18 挂账收口，SH-195 整卡仍 open
  （D3/D4 未完成）。

## D2 切片㊺·B/C 站点标签 + hybrid libc-ratchet（A′，2026-12-27）

- 红证（T-7）：`baseline: fe2d2d487`，`4850b2cc8`；新增
  `test/gates/sh195_d2_tags.sh`，断言 `--selftest` 含 ct-d2 用例、默认门禁输出
  `d2-tags: OK (B=7 C=11)`、`--help` 声明 hybrid、pin 文件存在；接入真实 gate 8
  `selfhost/check-ast.sh`（仓库无任务文字所指的 `test/ast/check-ast.sh`）。红时
  selftest/help 无 ct-d2、默认输出无 d2-tags、pin 缺失，夹具失败。
- 实现：`tools/gates/libc_ratchet_check.py` 扩为 hybrid（原 libc Mode 3 棘轮 +
  D2 站点例外账）。新增独立站点扫描器（不复用 `free_fn_check.labels_for`）：
  调用行紧邻上方连续注释块唯一标签、无空行、类别精确 B/C、reason ≥8 Unicode
  字符、拒绝 TBD/TODO/`<`/`>`/第二个 `ct-d2:`/`realloc(`；字符串与行尾注释不算；
  多行块注释与 `/*`/`*`/`//` 规范化；0/2 标签、非法/短理由/占位、重复、游离、
  一行多 realloc 均红，错误带 `file:line`。新增
  `tools/gates/d2-tags-baseline.tsv`（16 单元，B=7/C=11），默认检查强制
  实际 B+C == 实际 clean realloc == libc realloc pin，两 pin 逐单元与合计一致；
  `--write-baseline` / 别名 `--write-d2-baseline` 是唯一同步写路径，原子同写两个
  pin，任一回涨拒绝；`--report` 追加每单元 B/C 与总数；`--selftest` 增加全部
  ct-d2 负例/正例（含 pin 回涨、同步收缩、两 pin 不一致、缺 pin、一行多 realloc），
  原 libc 6 用例不回归。
- 18 个站点标签（B7/C11，均只改注释）：B7 = Arena:217、LModule:493、
  TModule:559、TBuilder:506、Symbols:95、AmalgamWriter.h.ct:88、Module.h.ct:2792；
  C11 = PkgText.h.ct:169、Cache:127、LowerExpr:214、PkgInstall:1934、
  ModuleBoundary:493、TypeInitRewrite:377、Sh.h.ct:72/444/478、
  ParseSupport.h.ct:1810、PkgIndex:44。D-83 A 档不重引入；libc `realloc` 仍 18。
- census：实际 5 个 `.h.ct` 增行（判决 §3.1 的 4 文件表漏计 `build/Module.h.ct`；
  D-84 台账不单列 census 行）：AmalgamWriter 3053→3054、Module 4802→4803、
  PkgText 413→414、Sh 489→492、ParseSupport 2452→2453；其余不变，
  `lang73_census --check-expected` 通过。
- 绿：`python3 tools/gates/libc_ratchet_check.py .` → libc 行 + `d2-tags: OK
  (B=7 C=11)`；`--selftest` OK；`bash tools/check.sh libc-ratchet` OK；
  `sh test/gates/sh195_d2_tags.sh .` OK；`sh test/gates/sh194_libc_ratchet.sh` OK；
  `sh test/gates/sh194_libc_ratchet_wiring.sh .` OK（含 selftest/ct-d2 断言，
  run_gate 仍 11）；`bash tools/check.sh g1` OK（census 24 行）；charstr 6830；
  limits 39/94；type_cap 84；`sh195_metrics_consumers` 73/73；SH-230
  `dogfood-adt: OK (synthetic_match_cast=63 tag_elseif_chains=32
  tag_define_copies=2156 payload_adt_enums=0 payload_match_arms=0)`，pin 未重钉；
  p88 `emitted_after` **199938**（9/9）。seed 因生成 C 的源码行号注释变化重签：
  128 `.c` + 130 `.h` / 281995 行，`check-seed` 两轮逐字节通过；bootstrap 16 文件
  更新（内容仅行号注释与 MANIFEST；行数不变）。
- 主机限制：本机 `leaks --atExit` / ASan 符号化仍挂起（developer mode disabled），
  故未跑完整 `check-all`，不伪造绿；上述为受控/非 leak 定向结果。已由分支 CI
  run **52010003795** 补验：`macos-clang` / `ubuntu-gcc` / `ubuntu-clang-smoke`
  三作业 success，随后合并到 main。D-84（USER 批，2026-12-27）已吸收 D-109
  所需的 D-83 名单勘误与 18 处台账；D2 按 A14 清 + 18 挂账收口，SH-195 整卡仍
  open（D3/D4 未完成）。未修改 D-83 原文或 battle/ 文件。

## D3 命名输出逐字节夹具（2026-12-27）

- 背景：`checker-sh195` 复核指出 D3 缺“命名输出逐字节”专用夹具；D3 的
  `snprintf` 已归零（切片⑫），但单靠 `dogfood_metrics` 不能证明名称输出不变。
- 新增 `test/gates/sh195_d3_named_output.sh`：用当前 ct-ast 重发三个有 codegen golden
  的语料（`greeter` / `match_adt` / `functor`），仅将版本串规范为 `vX` 后与
  `test/goldens/codegen/*.c` **逐字节**比较；接入 `selfhost/check-ast.sh` gate 8。
- 结果：`sh195_d3_named_output: OK (3 golden corpora byte-identical)`；D3 的
  `snprintf=0` 与命名输出逐字节两项验收条件均具备证据。D4 验收口径另由
  battle `sh195-d4-caliber` 裁定。

## D4 口径：battle sh195-d4-caliber C′（D-109 已签，2026-12-27）

- 判决：**C′ 条件通过**——D4 分为 **D4a 源码形态**（`switch=0`、19 个 D4 夹具、
  行为/seed/p88 证据）与 **D4b 载荷 ADT/match 语义**（`synthetic_match_cast=63`、
  非合成构造 12（75−63）、`payload_adt_enums=0`、`payload_match_arms=0`）。
  C′ 的正式 ADR **D-109** 已由 REQ+EDITOR 签收（2026-12-27）。当前代码 HEAD
  `1b2db3cd4` 的 CI run **52042930985** 三平台（macos-clang / ubuntu-gcc /
  ubuntu-clang-smoke）均 success，D4a 的条件已满足并按 D-109 收口；D4b 由 LANG-80 跟踪。
  SH-195 当前窗 D2/D3/D4a 收口（整卡 status 由 REV 复核）。
- D4b 单一 carrier：**[LANG-80](../lang/lang-80-d4b-payload-adt-match.md)**
  （实施 owner = D-104 M2–M5 / LANG-79 owner；度量 owner = SH-230/tools；
  验收 = REQ+EDITOR；02-03 复核点）。D4b 不进入 SH-195 当前窗的必须完成集合，
  也不并入 D2 的 18 处 B/C 挂账。
- 事实修正：`match=75` 中 synthetic=63、非合成构造 **12**（不是 17 个 payload
  臂；`payload_match_arms=0`）。SH-230 pin 保持 `63/32/2156/0/0`，不重钉。
- D3 独立前置已补齐：`test/gates/sh195_d3_named_output.sh` 已入 gate 8，三份 codegen
  golden 逐字节相同（`sh195_d3_named_output: OK`）；D3 的 `snprintf=0` + 命名逐字节
  两项具备证据。收口证据：D-109 REQ+EDITOR 已签；当前代码 HEAD CI `52042930985` 三平台 success；
  D4b carrier LANG-80 已登记；D3 夹具已补。
- 证据：`battle/sh195-d4-caliber/{claim,counter,verify,verdict}.md`；
  当前 HEAD CI 以 GitHub 最终 run 的 headSha/conclusion 为准。

## 复核（checker-sh195 / REV，2026-12-27）—— 通过，verified

复核对象：main HEAD `a38eeb719`（代码 HEAD `1b2db3cd4`；`a38eeb719` 仅文档变更）。
独立重跑与核对结果：

- **D2**：`bash tools/check.sh libc-ratchet` → `libc-ratchet: OK (131 units, Mode 3; ... snprintf=0 ... realloc=18 ...)`，并输出 `d2-tags: OK (B=7 C=11)`；`sh test/gates/sh195_d2_tags.sh .`、`sh test/gates/sh194_libc_ratchet_wiring.sh .`、`bash tools/check.sh g1`（`census: matches the recorded table (24 rows)`）全绿。`ct-d2` 站点 18 个（B7/C11）与 D-84 六组台账（豁免 4 / 随行 14）一致；D-84（USER 2026-12-27）与 D-109（REQ+EDITOR）已落，D2 按 D-83/D-84 的「A14 清 + 18 挂账」口径收口。
- **D3**：`python3 tools/dogfood_metrics.py --print` 16 域 `snprintf=0`；用 seed 构建的 `ct-ast` 运行 `sh test/gates/sh195_d3_named_output.sh /tmp/ct-ast-sh195 .` → `sh195_d3_named_output: OK (3 golden corpora byte-identical)`；该夹具已接 `selfhost/check-ast.sh` gate 8（`:10317`，与 `sh195_metrics_consumers`、`sh195_d2_tags` 同段）；`sh test/ast/p88_metrics.sh` → 9 passed / 0 failed；`bash selfhost/check-seed.sh` 两轮逐字节 OK。
- **D4**：16 域 `switch=0`；`match=75` = 合成 cast 63 + 非合成构造 12；`payload_adt_enums=0`、`payload_match_arms=0`；SH-230 pin `63/32/2156/0/0` 未重钉。`sh test/gates/sh195_metrics_consumers.sh .` → 73 fixtures OK（含 19 个 D4 夹具）；D4a 按 battle `sh195-d4-caliber` C′ / D-109 收口，D4b 由 [LANG-80](../lang/lang-80-d4b-payload-adt-match.md) 承接，未冒充语义完成。
- **D-109 / carrier**：D-109 文件头记录 `REQ（D-109 复核签收，2026-12-27）` 与 EDITOR 签收；battle `sh195-d2-tags`、`sh195-d4-caliber` 均 `closed` 并指向 D-109；LANG-80 已登记实施/度量 owner、目标与 02-03 复核点。
- **当前代码 HEAD CI**：`gh run view 52042930985` → headSha `1b2db3cd4`、conclusion `success`，`macos-clang` / `ubuntu-gcc` / `ubuntu-clang-smoke` 三 job success；日志含 `check-all: OK (19 hard gates green)`、`d2-tags: OK (B=7 C=11)`、`sh195_metrics_consumers: OK (73 fixtures)`、`sh195_d3_named_output: OK (3 golden corpora byte-identical)`。main `a38eeb719` 只改文档，不改变代码 HEAD。
- **排期/卡**：`docs/planning/master-schedule.md:133` 已写 D2/D3/D4a 收口、D4b 由 LANG-80 承接；卡顶 D4 验收已按 D-109 补 D4a/D4b 分层。

**结论**：当前窗 D2 / D3 / D4a **通过**，SH-195 置 **verified**；D4b 不进当前窗，留 LANG-80 后续追踪。无硬阻断。

文书勘误（2026-12-27 已修，不影响门禁）：D-109 与卡面的 D-83 计数改为「显式 B6+C10 + 漏列 2 处 = 18（机器标签 B7/C11）」；`docs/planning/task-dispatch-2026-12-13.md:42` 的 D-83 行已补 D-109 勘误指针。

## D4a Expr 簇（2026-01-02，D-136 批清分片）

按 D-136 / D-131 分片（≤5 条决策链/片，禁 sweep）将 `grammar/Expr.h.ct`
的 42 条 if/else-if 判定链（68 处 `else if`）机械改为 `match` 语句（整数
主语 `1` + 守卫保留原条件顺序；无 else 支保留空 `_` 臂），源码形态改动、
行为不变。

- 红→绿切片（红提交 → 绿提交，rebase 到 M4 后 sha）：`46666a8f7`→`ae51a6e94`、
  `3a3ecc1a0`→`9241fe24e`、`66cae8a94`→`0719350c6`、
  `5860e5d9b`→`5b44d8d9f`、`266751da6`→`f6691b64e`、
  `a8d650f11`→`2eb3f3edd`、`9396b2f7c`→`c4e82396a`、
  `88a8e37f4`→`4fca74037`、`026d40e0b`→`e26887bcc`；
  rebase 合并 M4 后的 seed 重签见 `67beffe01`。
- 夹具：`test/gates/d4_expr_elseif.sh`（`Expr.h.ct` 剩余 `else if` 上限
  68→62→57→51→34→24→18→11→2→0，终态 0；已入 D4 夹具聚合）。
- 绿证：`sh test/gates/d4_expr_elseif.sh .` → `OK (else-if=0 <= 0)`；
  `bash selfhost/check-seed.sh` → OK（129 `.c` + 131 `.h`，两轮逐字节）；
  `emitted_after` 137020→137728（含 M4 合并）；`lang73-census` 重 pin（Expr.h.ct 8218→8353 行）；
  `bash tools/check.sh ratchets` 全绿；`dogfood_metrics --print-main` grammar 域
  `switch=0`、`match` 8→50、`synthetic_match_cast` 未增（51）。
- CI run 锚点补记（CLANG-PAREN-FIX / D-63 裁定）：本片 CI 红为发射器 match 守卫
  双层括号（`if ((cond))` → clang `-Wparentheses-equality`）所致、非本片引入；随
  CLANG-PAREN-FIX（`a75aa6e83`+`a96987053`）收口，统一 run `53308511211`
  （head `a96987053`）：clang 面目标项全绿（macos `check-warnings: 781 ok, 0 failed`；
  clang-smoke `L0 suite` success），run 整体仍 red 为他域既有门禁遗留（逐项归因见
  `issues/ci/clang-paren-fix.md` 处置段）。

## D3S strcmp→Str::eq 池（2027-01-02，D-136 域片；MISC 收口核账）

六片按域分片（`docs/planning/dev-queue.tsv` 行序；每片独立红→绿→独立 commit，
≤5 条/片禁 sweep；SH-194 libc-ratchet 只降不增）：

| 片 | 域 | 计划站点（行） | 实测 Mode 3 干净行站点 |
| --- | --- | ---: | ---: |
| `SH195-D3S-GRAMMAR` | grammar | 454 | 454 |
| `SH195-D3S-EMIT` | emit 256 + build 101 | 357 | 356（`Emitter.h.ct:1584` 为注释行，计划按 raw grep 计 1） |
| `SH195-D3S-SYMSEM` | symbols 85 + semantics 80 | 165 | 165 |
| `SH195-D3S-PKGCLI` | pkg 111 + cli 74 | 185 | 185 |
| `SH195-D3S-IR` | tir 54 + lir 54 | 108 | 108 |
| `SH195-D3S-MISC` | source 3 + lib/core 6 | 9 | 9 |
| **合计** | | **1,278** | **1,277**（selfhost 1,271 + lib/core 6） |

**MISC 片（本席，2027-01-02）**

- 范围：`selfhost/ct-ast/source/Intern.h.ct` 3 处 + `lib/core/Vec.h.ct` 6 处；`lib/core/Str.h.ct`
  新增 `pub static int eq(Str a, Str b)`（视图字节等值，`ct_str_compare_n == 0`，不调用 libc
  `strcmp`）。
- DAG 注记：`Vec.h.ct` 在内置层加载序中先于 `Str.h.ct`，不能反向依赖 `Str::eq`；6 处
  `Map<char *, V>` 键比较改为同块内联无符号字节比较（行为同 `strcmp(...) == 0`），并把该
  注释从“按 strcmp”改为“按内容比对”。compiler 源（`source/Intern.h.ct`）走 `Str::eq(Str::from_char_str(...), ...)`。
- 红证（T-7，baseline 归档复跑）：`baseline: 9bf1a66ee`，夹具 `test/gates/sh195_d3s_misc.sh`
  - 命令：`sh test/gates/sh195_d3s_misc.sh .`
  - 原始输出：`FAIL sh195_d3s_misc: source/Intern.h.ct still has 3 clean strcmp calls; lib/core/Vec.h.ct still has 6 clean strcmp calls; lib/core/Str.h.ct is missing \`pub static int eq(Str a, Str b)\`; source/Intern.h.ct does not use Str::eq at the 3 converted sites`
  - 退出码：1
- 绿证：`sh test/gates/sh195_d3s_misc.sh .` → `sh195_d3s_misc: OK (source strcmp=0, lib/core strcmp=0, Str::eq in place)`；
  夹具接入 `selfhost/check-ast.sh` gate 8（与 SH-195 D2/D3 夹具同段）。
- 行为验证：临时夹具 `Map<char *, int>` put/get/has/remove/from + `Str::eq` 正反例 build+cc 退出码 0；
  `bash tools/check.sh ratchets` 全绿（charstr 6821、libc `strcmp=1439`、d2 B7/C11、ADT、trait-name）、
  `bash tools/check.sh fmt-lock`（1962 canonical）、`g0/g1/g2/g4/g6/g7/g8/g9` 全绿。
- seed：`gen-seed.sh` 重签（含 `+bootstrap/ct-ast/Str.shim.h`；`ct_runtime.c` 新增
  `ct_Str_eq`/`ct_Str_from_char_str` 与 String drop，编译器单元因 liveness 带
  `extern ct_String_Drop_drop`；`gen-seed.sh` 的 lib/core shim 复制条件补 `ct_runtime.c`
  引用分支，否则无 `Str.c` 时 `Str.shim.h` 被删后 seed 构建会缺头）。
  合并前 baseline 上 `CFLAGS="-Wall -Wextra -std=c99 -O2" bash selfhost/check-seed.sh` →
  OK（129 .c + 132 .h，两轮逐字节，负例红）；rebase 到 D4A-Expr（`fe765901f`）后与 `Expr.h.ct`
  重签 seed 组合为 **129 .c + 132 .h / 152,443 行**，独立 round1 重发与 `bootstrap/ct-ast`
  逐字节一致。
  **rebase 环境注记**：上游 D4A-Expr 的 seed `bootstrap/ct-ast/Expr.c` 含 27 条
  `-Wparentheses-equality`（`if ((kind == 0))` 等，来自 W1 域 `grammar/Expr.h.ct` 的 match 降级），
  使合并后 HEAD 的默认 `check-seed.sh` / `check-warnings.sh` 在「warning-free」步报红；本 MISC
  片未改 W1 源文件，留 W1/CI-HEAD-FIX 处理，不在本片就地改他域模块。
- golden 重 pin（新增 `Str::eq` 进入 `Str` 单元使发射序列号 + Str 表项变化，行为不变）：
  `test/goldens/ast/38_error_try.c`（+5：`ct_Str_eq` 原型/定义）、
  `test/goldens/ast/sh130/multi/{emit.c,ct_runtime.c}`、`single/emit.c`（序列号 9017→9195）、
  `test/goldens/codegen/{greeter,match_adt}.c`（同序列号 + match_adt 表项）；
  `sh test/gates/sh195_d3_named_output.sh <ct> .` → `3 golden corpora byte-identical`；
  `bash selfhost/check-goldens-ast.sh <wrapped-ct>` → `check-goldens-ast: 33/33`、`check-emit-goldens: 4/4`。
- `bash tools/check.sh ratchets` 后 libc pin 只改 `source/Intern.h.ct` strcmp 3 → 0 一行
  （不扫别文件历史收缩）。

**全池收口核账（1,272 vs SH-194 基线 1,442 差额登记）**

- SH-194 基线（Mode 3，注释/字面量剥离后调用点）：**1,442** 个 `strcmp(`。
- 计划分片口径按**行**计：**1,272** 行（= grammar 454 + emit 256 + build 101 + symbols 85 +
  semantics 80 + pkg 111 + cli 74 + tir 54 + lir 54 + source 3；不含 `lib/core` 6 行，后者在
  SH-194 扫描域外，单独计入 MISC 片）。
- 差额登记：`1,442 − 1,272 = 170`。拆解：
  - 同一源码行多处 `strcmp`（多为 `||` 链/多分支并列），调用点数 > 行数，贡献 **171**；
  - 计划行数中 `emit/Emitter.h.ct:1584` 是注释行（raw grep 命中，Mode 3 干净口径不算），
    计划行数多计 1，故按计划口径差额为 `171 − 1 = 170`；
  - 按 Mode 3 干净口径实测行站点为 1,271（selfhost）+ 6（lib/core）= 1,277，对应
    `1,442 − 1,271 = 171`。
- 收口后 SH-194 域剩余 `strcmp` 应仅剩这 1,442 中的未转换部分（五域片全部合入后归零）；
  `libc-ratchet-baseline.tsv` 随各片只降不升（MISC 片把 `source/Intern.h.ct` 3 → 0）。
## D4a Parser 簇（2026-01-02，D-136 批清分片）

按 D-136 / D-131 分片（≤5 条决策链/片，禁 sweep）将 `grammar/Parser.h.ct`
的 30 条 if/else-if 判定链（54 处 `else if`，D-14 口径记 52 处为分析期计数）
机械改为 `match` 语句（整数主语 `1` + 守卫保留原条件顺序；无 else 支保留空
`_` 臂；Ct match 守卫不接受分组括号处按臂拆分），源码形态改动、行为不变。

- 红→绿切片（红提交 → 绿提交，rebase 到 D3S-MISC 后 sha）：
  `4c650f002`→`27f50e7fd`、`1d7706a4d`→`af1bc91b5`、
  `bf96a415e`→`b035abe16`、`d0d89fa00`→`60636c89f`、
  `02df3a94c`→`d68c6bfeb`、`16fc348e9`→`9fa9f79a9`。
- 夹具：`test/gates/d4_parser_elseif.sh`（`Parser.h.ct` 剩余 `else if` 上限
  54→37→31→24→13→5→0，终态 0；已入 D4 夹具聚合，消费者 75 fixtures）。
- 绿证：`sh test/gates/d4_parser_elseif.sh .` → `OK (Parser.h.ct else-if=0 <= 0)`；
  `bash selfhost/check-seed.sh` → OK（129 `.c` + 132 `.h`，两轮逐字节）；
  `emitted_after`（rebase 后）138629；`lang73-census` 重 pin（Parser.h.ct 7575→7746 行）；
  `bash tools/check.sh ratchets` 全绿；`dogfood_metrics --check` / `g1` 绿；
  `dogfood_metrics --print-main` grammar 域 `switch=0`、`match` 50→80。
- CI run 锚点补记（CLANG-PAREN-FIX / D-63 裁定）：本片 CI 红为发射器 match 守卫
  双层括号所致、非本片引入；随 CLANG-PAREN-FIX 收口，统一 run `53308511211`
  （head `a96987053`）：clang 面目标项全绿（macos `check-warnings: 781 ok, 0 failed`；
  clang-smoke `L0 suite` success），run 整体仍 red 为他域既有门禁遗留（逐项归因见
  `issues/ci/clang-paren-fix.md` 处置段）。

## D2 Symbols 域（SH195-D2-SYMBOLS，2027-01-02，D-136 批清分片）

- 队列行所写「Symbols 15 处 27 增长点」是 2026-12-14 分析期旧数；2026-12-27 D-84 已按
  「A14 清 + 18 挂账」收口 D2（详见上文 D2 挂账台账附表与切片⑧/㊸/㊺）。
- HEAD 复核（`c6fd99e28`）：`selfhost/ct-ast/symbols/` 干净 `realloc(` 仅 **1** 处，
  即 `symbols/Symbols.type.ct:100` 的 `SymRows::rows_ensure` 私有 grower（`:99` 带
  `ct-d2: B` 标签，D-84 ③ 行池机制，留 M 线 / S8 sym 重构）；D-045 保留的 6 个 row
  裸数组不动；原 14 处直调（含 SymbolsTypeText 行池）已在切片⑧/㊸ 收进统一 grower /
  `Vec<char *>`。`semantics/` 仅 `TypeInitRewrite.type.ct:325` 的 `ct-d2: C` 字节缓冲
  （D-84 ⑤ D3/Str 线）。**D-83 A 档元素数组剩余 0**，本片无源码改动。
- 验证：`sh test/gates/d2_symbols_realloc.sh .` / `d2_symbols2_realloc.sh` /
  `d2_symbols3_realloc.sh` 全 OK（symbols realloc=1）；`bash tools/check.sh libc-ratchet`
  → `realloc=17`、`d2-tags: OK (B=7 C=10)`。
- 顺手修门禁夹具陈旧断言：`test/gates/sh195_d2_tags.sh` 仍期望 `B=7 C=11`，而 SH-190
  `efd6f872d` 已把 `source/Sh.h.ct` 的 C 3→2 并同步 pin 到 C=10，仅夹具字面量漏改，使
  HEAD 的 gate 8 既有红。红证：`sh test/gates/sh195_d2_tags.sh .` rc=1
  `FAIL sh195d2tags: default gate output lacks 'd2-tags: OK (B=7 C=11)'`；
  改后绿：`sh195_d2_tags: OK`。
- 门禁：`g0/g1/g2/g4/g6/g8/g9`、`ratchets`、`fmt-lock`、`ws-scope --task SH195-D2-SYMBOLS`
  全绿；纯文档 + 夹具断言同步，未改编译器源码，无需 seed/golden 重签。
- 计划线核注：D-136 队列 D2 行（SYMBOLS 15 / EMIT 7 / 余量约 72）沿用 12-14 旧数；D-84
  已核定 18 挂账（实跑 SH-190 后 17 = B7/C10），D2 战役收口行应以 D-84 台账为准复核。
## D4a Stmt/StmtMatch 簇（2026-01-02，D-136 批清分片）

按 D-136 / D-131 分片（≤5 条决策链/片，禁 sweep）将 `grammar/Stmt.h.ct`
的 23 条 if/else-if 判定链（43 处 `else if`，D-14 口径记 43 处）
机械改为 `match` 语句（整数主语 `1` + 守卫保留原条件顺序；无 else 支保留
空 `_` 臂；Ct match 守卫不接受分组括号处把条件提取为局部布尔）；源码形态
改动、行为不变。

- 红→绿切片（红提交 → 绿提交，rebase 到 D2-SYMBOLS 后 sha）：
  `73a9915bb`→`7e8997756`、`8314b664d`→`26d79820b`、
  `ce350121f`→`454e580bd`、`dec63fb53`→`ec9cfbcaf`、
  `5b8472bd8`→`fe76c3ddc`。
- 夹具：`test/gates/d4_stmt_elseif.sh`（`Stmt.h.ct` 剩余 `else if` 上限
  43→30→23→11→4→0，终态 0；已入 D4 夹具聚合，消费者 76 fixtures）。
- 绿证：`sh test/gates/d4_stmt_elseif.sh .` → `OK (Stmt.h.ct else-if=0 <= 0)`；
  `bash selfhost/check-seed.sh` → OK（129 `.c` + 132 `.h`，两轮逐字节）；
  `emitted_after`（rebase 后随片重算）138701→138992；`lang73-census` 重 pin（Stmt.h.ct 4482→4582 行）；
  `bash tools/check.sh ratchets` 全绿（`tag_elseif_chains` 28→25，只降）；
  `dogfood_metrics --check` 绿；`dogfood_metrics --print-main` grammar 域
  `switch=0`、`match` 80→103。
- CI run 锚点补记（CLANG-PAREN-FIX / D-63 裁定）：本片 CI 红为发射器 match 守卫
  双层括号所致、非本片引入；随 CLANG-PAREN-FIX 收口，统一 run `53308511211`
  （head `a96987053`）：clang 面目标项全绿（macos `check-warnings: 781 ok, 0 failed`；
  clang-smoke `L0 suite` success），run 整体仍 red 为他域既有门禁遗留（逐项归因见
  `issues/ci/clang-paren-fix.md` 处置段）。

## D3 grammar 域核账（SH195-D3-GRAMMAR，2027-01-02，D-136 批清分片）

- 队列行所写「grammar 簇 snprintf 135 处」是 2026-12-14 分析期旧数；D3 已在切片⑤–⑫
  （`grammar` 135→0）与 2026-12-27 D3 收口完成（详见上文 D3 切片⑫与 D3 命名输出逐字节夹具）。
- HEAD 复核：`python3 tools/dogfood_metrics.py --print-main` grammar 域 `snprintf=0`
  （16 域全 0）；`grep -rn 'snprintf(' selfhost/ct-ast/grammar` 仅命中注释与字符串字面量。
  **本片无源码改动**。
- 验证：`sh test/gates/d3_grammar_snprintf{,2,3,4}.sh .` 全 OK（grammar snprintf=0）；
  `sh test/gates/d3_snprintf_zero.sh .` → `d3_snprintf_zero: OK (all 16 domains snprintf=0)`；
  `sh test/gates/d3_plain_copy.sh .` / `d3_formatted_copy.sh .` / `d3_dead_wrappers.sh .` /
  `d3_diag_snprintf.sh .` 全 OK；`sh selfhost/seed-ct.sh build /tmp/ct-ast-sh195` 后
  `sh test/gates/sh195_d3_named_output.sh /tmp/ct-ast-sh195 .` →
  `sh195_d3_named_output: OK (3 golden corpora byte-identical)`。
- 门禁：`bash tools/check.sh ratchets` 绿（charstr/libc/d2-tags/ADT/trait-name；
  libc `snprintf=0`）；`dogfood_metrics --check` 绿；`g0/g1/g2/g4/g6/g8/g9` 绿；
  `ws-scope --task SH195-D3-GRAMMAR` → OK（W1，0 changed）。
- 纯文档 + 台账，未改编译器源码，无需 seed/golden 重签。

## D3 StmtMatch/Parser 域核账（SH195-D3-PM，2027-01-02，D-136 批清分片）

- 队列行所写「D3：StmtMatch 43 + Parser 29 处」是 2026-12-14 分析期旧数；D3 的
  `StmtMatch`（切片⑥ 39 处消息缓冲 + 后续 22 处本地缓冲）与 `Parser`（切片④ 10+处）
  的 `snprintf` 均已在 D3 切片④–⑫ 清零，且 2026-12-27 D3 收口已完成（见上文 D3
  切片⑫与命名输出逐字节夹具）。
- HEAD 复核：`python3 tools/dogfood_metrics.py --print-main` 16 域 `snprintf=0`
  （grammar 域亦 0）；`grep -c 'snprintf('` 对
  `selfhost/ct-ast/grammar/StmtMatch.type.ct` 与 `selfhost/ct-ast/grammar/Parser.h.ct`
  均为 0（raw grep 仅命中两处注释：`StmtMatch.type.ct:1789`、`Parser.h.ct:4709`）。
  **本片无源码改动**。
- 验证：`sh test/gates/d3_grammar_snprintf{,2,3,4}.sh .` 全 OK（grammar snprintf=0）；
  `sh test/gates/d3_snprintf_zero.sh .` → `d3_snprintf_zero: OK (all 16 domains snprintf=0)`；
  `sh test/gates/d3_plain_copy.sh .` / `d3_formatted_copy.sh .` / `d3_dead_wrappers.sh .` /
  `d3_diag_snprintf.sh .` 全 OK。
- 门禁：`bash tools/check.sh ratchets` 绿（charstr/libc/d2-tags/ADT/trait-name；
  libc `snprintf=0`、`realloc=17`、`d2-tags: OK (B=7 C=10)`）；`dogfood_metrics --check` 绿；
  `fmt-lock` OK（1962 .ct canonical）；`g0/g1/g2/g4/g6/g8/g9` 绿；
  `DEV_LOOP_TASK_ID=SH195-D3-PM bash tools/check.sh ws-scope` → OK（W1，0 changed）。
- 纯文档 + 台账，未改编译器源码，无需 seed/golden 重签。

## D3S grammar 域（SH195-D3S-GRAMMAR，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/grammar/**` 28 个单元 454 行 / 538 个 Mode 3 干净调用点；
  `strcmp(a, b) == 0` / `!= 0` 机械改为
  `Str::eq(Str::from_char_str(a), Str::from_char_str(b))` / `!Str::eq(...)`；
  注释/字面量中的 `strcmp` 不动，语义按 NUL 终止字节比较保持不变。
- 红证（T-7）：`test/gates/sh195_d3s_grammar.sh`（已接入 `selfhost/check-ast.sh` gate 8）；
  rebase 后提交对 `a89f0eeeb`（原 `d2fa0195f`）→ `0444de95e`（原 `83a5a7e3c`）。
  - 原始输出：`FAIL sh195_d3s_grammar: grammar still has 454 clean strcmp lines (538 calls)`
  - 退出码：1
- 绿证：`sh test/gates/sh195_d3s_grammar.sh .` →
  `sh195_d3s_grammar: OK (grammar clean strcmp lines=0, calls=0)`；
  `bash selfhost/check-seed.sh` → OK（129 `.c` + 132 `.h` / 153,382 行，两轮逐字节）；
  `sh test/gates/sh195_d3_named_output.sh /tmp/ct-ast-sh195 .` →
  `3 golden corpora byte-identical`；`sh test/ast/p88_metrics.sh /tmp/ct-ast-sh195` →
  `9 passed, 0 failed`。
- 棘轮：`tools/gates/libc-ratchet-baseline.tsv` 仅 grammar 28 行 strcmp 清零（539→0，
  只降不升），其余列不动；`bash tools/check.sh ratchets` 全绿（strcmp=901）。
- 门禁：`fmt-lock`（1962 canonical）、`lang73_census --check-expected`（24 rows）、
  `g0/g1/g2/g4/g6/g7/g8/g9`、`ws-scope --task SH195-D3S-GRAMMAR`（W1，58 changed）全绿。
## D3S Symbols + Semantics 域（SH195-D3S-SYMSEM，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/symbols/**` 8 行源（92 个干净调用点）+ `selfhost/ct-ast/semantics/**`
  80 行源（83 个干净调用点），合计 **165 行 / 175 处** `strcmp` 全部改
  `Str::eq(Str::from_char_str(...), Str::from_char_str(...))`；`== 0` / `!= 0` / `!strcmp`
  三种形态分别映射为 `Str::eq` / `!Str::eq` / `Str::eq`，比较语义逐字节等价、行为不变。
- 红证（T-7，baseline 归档复跑）：`baseline: e6bce1e16`，夹具 `test/gates/sh195_d3s_symsem.sh`
  - 命令：`sh test/gates/sh195_d3s_symsem.sh .`
  - 原始输出：`FAIL sh195_d3s_symsem: symbols/ still has 92 clean strcmp calls; semantics/ still has 83 clean strcmp calls; symbols/ Str::eq calls = 0 (expected 92); semantics/ Str::eq calls = 0 (expected 83)`
  - 退出码：1
- 绿证：`sh test/gates/sh195_d3s_symsem.sh .` → `sh195_d3s_symsem: OK (symbols strcmp=0 Str::eq=92, semantics strcmp=0 Str::eq=83)`；
  夹具接入 `selfhost/check-ast.sh` gate 8（紧随 D3S-MISC 片）。
- 棘轮：`tools/gates/libc-ratchet-baseline.tsv` 仅收缩本片 8 个文件的 `strcmp` 列
  （BuildChecks 13→0、Memory 12→0、OwnershipPlanner 16→0、TraitSlot 5→0、TypeInfer 28→0、
  TypeInitRewrite 9→0、Symbols 75→0、SymbolsTypeText 17→0）；不扫别文件历史收缩。
  `bash tools/check.sh ratchets` → 全绿（libc `strcmp=1264`、`d2-tags B=7 C=10` 等）；
  `fmt-lock` OK（1962 .ct canonical）；`g0/g1/g2/g4/g6/g8/g9` 绿。
- seed：用 HEAD 提交的 seed 编译器重签当前源（含并行的 D4a Stmt 域改动），变更仅
  `BuildChecks.c / Memory.c / OwnershipPlanner.c / Symbols.c / SymbolsTypeText.c / TraitSlot.c /
  TypeInfer.c / TypeInitRewrite.c` + `MANIFEST.sha256`；`sh195_d3_named_output` → 3 golden
  corpora byte-identical。
- 门禁：`bash tools/check.sh ws-scope --task SH195-D3S-SYMSEM` → OK（W2，8 module-owned）。

## D4a Emit/EmitWriters 簇（SH195-D4A-EMIT，2027-01-02，D-136 批清分片）

按 D-136 / D-131 分片（≤5 条决策链/片，禁 sweep）把 `emit/EmitWriters.h.ct`
的 58 条 if/else-if 决策链（代码 `else if` 117 处；另有 2 处 C 字符串字面量
`"else if ("` 非判定链）机械改为 `match` 语句（整数主语 `1` + 守卫保留原条件
顺序；无 else 支保留空 `_` 臂；源码形态改动、行为不变）。

- 红→绿切片（红提交 → 绿提交）：`165794ba8`→`4ad1c4f2e`、
  `99b6ff96f`→`7330d17b7`、`d4b7fd2da`→`65d6d2115`、
  `58eab3907`→`c4f9d3c28`、`6fab3762e`→`2792074f3`、
  `ab431991c`→`cbb11879b`、`c9e94feda`→`e54e54b74`、
  `27b1e4048`→`bfdc8e9cb`、`b32d2951e`→`626b55c47`、
  `50440f598`→`ddc70f52d`、`a0ff28823`→`4fe2ba892`、
  `eb3ba3685`→`0c99445cd`。
- 夹具：`test/gates/d4_emit_elseif.sh`（剥离注释/字符串/字符字面量后统计
  代码 `else if`，上限 117→111→91→62→49→44→38→32→26→21→16→12→0；
  已入 D4 夹具聚合，消费者 77 fixtures）。
- 守卫适配（行为等价）：两处 `*s == '\\' && *(s + 1)` 写作 `s[1]`（match 守卫
  解析限制）；5 条含分组括号布尔子式的链（`cv2`/`fi`/`bm2`/`has`/`mm2` 判定）
  按等价无分组臂拆分，保留原短路求值顺序与重复库调用次数。
- 绿证：`sh test/gates/d4_emit_elseif.sh .` → `OK (else-if=0 <= 0)`；
  `bash selfhost/check-seed.sh`：seed manifest/round 1/round 2（129 `.c` + 132 `.h`
  / 154,447 行，两轮逐字节）OK；**warning-free 步 FAIL 属在途继承问题**——
  match 守卫发射 `if ((cond))` 触发 clang `-Wparentheses-equality`，基线
  （D4a Expr/Stmt/Parser 之后、本任务之前）即已红，留 W1/CI-HEAD-FIX 统一修；
  本片转换增加同类守卫但未改发射器。`emitted_after` 138992→140057；
  `lang73-census` 重 pin（EmitWriters.h.ct 9213→9422 行）；
  `dogfood_metrics --check` 绿。
- 门禁：`ratchets`（tag_elseif_chains 25→13）、`fmt-lock`（1962 canonical）、
  `g0/g1/g2/g4/g6/g8/g9` 绿；`ws-scope --task SH195-D4A-EMIT` → OK
  （W4，0 module-owned）；`gh` 三平台 CI 以本次推送 run 为准。

## D4a2 grammar + lex 域（SH195-D4A2-GRAMMAR，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/grammar/**` 余簇 121 链 + `selfhost/ct-ast/lex/**` 3 链，
  按 D-119 ≤5 链/片分 16 切片（红→绿成对提交，`de408a65c`…`dfe724268`），机械改为
  `match (1)` 语句（整数主语 + 守卫保持原顺序；无 else 支保留空 `_` 臂），源码形态
  改动、行为不变。终态 grammar/lex `else if` = 0/0。
- 夹具：`test/gates/d4_grammar_elseif.sh`（阈值 109/3→0/0）已接入
  `selfhost/check-ast.sh` gate 8；`sh test/gates/sh195_metrics_consumers.sh .` →
  `OK (78 fixtures)`。
- 守卫修复（种子可编译）：D4a2 转换后 `match` 守卫中的分组括号不被冻结 seed 编译器
  接受（红证：seed 编译当前源报 `selfhost/ct-ast/lex/Lexer.type.ct:319:39: error:
  expected a parameter name`，rc=1）；按既有口径把条件提取为局部变量、去分组括号，
  并对 `ExprStaticType.type.ct` 的 `self->e->wire.sym->adt()->...` 链抽取
  `struct AdtTable *w11_adt` 局部（7 个 grammar/lex 源文件；其中 `ExprStaticType`
  改后 seed 编译器可解析并通过语义检查，源码形态、行为不变）。
- 绿证：`sh test/gates/d4_grammar_elseif.sh .` →
  `d4_grammar_elseif: OK (grammar else-if=0 <= 0; lex else-if=0 <= 0)`；
  `bash selfhost/check-seed.sh` → `OK (129 .c + 132 .h, two rebuild rounds
  byte-identical, hand-edit negative red)`（重签 129 `.c` + 132 `.h` / 155,720 行）；
  `sh test/gates/sh195_d3_named_output.sh /tmp/ctbuild/ct-new .` →
  `3 golden corpora byte-identical`；`sh test/ast/p88_metrics.sh` 重 pin
  `emitted_after` 140057→141330 后 9 passed / 0 failed；`tools/dogfood_metrics.py --check`
  OK（grammar/lex 域 `switch=0`，`match` 增量、`synthetic_match_cast` 未增）。
- 重 pin：`tools/gates/lang73-census.tsv` 语法域 5 行 `.h.ct` 行数（随 D4a2
  变化；rebase 合并窗再收 `emit/EmitWriters.h.ct` 9213→9422）；
  `docs/history/p88_metrics.md` header `emitted_after=141330`（合并窗实测）。
- 门禁：`g0/g1/g2/g4/g6/g7/g8/g9`、`ratchets`（charstr 6816 / libc strcmp=726
  realloc=17 snprintf=0；d2-tags B=7 C=10）、`fmt-lock`（1962 canonical）、
  `ws-scope` 全绿（域 W1）。
- 同批修：解掉 `7c94ae706` 误提交的冲突标记（`selfhost/check-ast.sh` 与卡面保留
  D3S-GRAMMAR + D3S-SYMSEM 两段），恢复 gate 8 可执行。
- CI run 锚点补记（CLANG-PAREN-FIX / D-63 裁定）：本片 CI 红为发射器 match 守卫
  双层括号所致、非本片引入；随 CLANG-PAREN-FIX 收口，统一 run `53308511211`
  （head `a96987053`）：clang 面目标项全绿（macos `check-warnings: 781 ok, 0 failed`；
  clang-smoke `L0 suite` success），run 整体仍 red 为他域既有门禁遗留（逐项归因见
  `issues/ci/clang-paren-fix.md` 处置段）。

## D3 战役收口（SH195-D3，2027-01-02，D-136 批清分片）

- 队列行所写「余量散簇约 62 处」与 `SH195-D3-GRAMMAR`（grammar 135）/`SH195-D3-PM`
  （StmtMatch 43 + Parser 29）同为 2026-12-14 分析期旧数；D3 的 `snprintf` 已在切片
  ①–⑫ 清零（2026-12-27 收口，命名输出逐字节夹具 `test/gates/sh195_d3_named_output.sh`
  入 `check-ast` gate 8），HEAD 复核 `dogfood_metrics --print-main` 16 域 `snprintf=0`，
  `libc-ratchet` 亦 `snprintf=0`。本行无源码改动。
- `strcmp` 池（SH-194 基线 1,442）分片补录已在队列行 `SH195-D3S-*`（GRAMMAR/EMIT/
  SYMSEM/PKGCLI/IR/MISC）；已收口 GRAMMAR/SYMSEM/MISC，余量按 Mode 3 干净调用点实测
  726：emit 273 + build 104、pkg 137 + cli 79、tir 75 + lir 58，分别由 `SH195-D3S-EMIT`
  （W4）、`SH195-D3S-PKGCLI`（W6）、`SH195-D3S-IR`（W3）承接，**不在此处 sweep**。
- 验证：`sh test/gates/d3_snprintf_zero.sh .` → `d3_snprintf_zero: OK (all 16 domains
  snprintf=0)`；`d3_grammar_snprintf{,2,3,4}.sh` / `d3_emit_snprintf{,2}.sh` /
  `d3_lir_snprintf.sh` / `d3_plain_copy.sh` / `d3_formatted_copy.sh` / `d3_dead_wrappers.sh` /
  `d3_diag_snprintf.sh` 全 OK；`sh selfhost/seed-ct.sh build /tmp/ct-ast-sh195` 后
  `sh test/gates/sh195_d3_named_output.sh /tmp/ct-ast-sh195 .` → `3 golden corpora
  byte-identical`。
- 门禁：`bash tools/check.sh ratchets` 全绿（charstr 6816 / libc `strcmp=726`、
  `realloc=17`、`snprintf=0`；d2-tags B=7 C=10；ADT/trait-name 绿）、`dogfood_metrics
  --check` 绿、`fmt-lock` 绿；`g0/g1/g2/g4/g6/g8/g9`、`ws-scope` 全绿。
- 纯文档 + 台账，未改编译器源码，无需 seed/golden 重签。

## D4a2 emit 簇前半（SH195-D4A2-EMIT-A，2027-01-02，D-136 批清分片）

- 范围（A 片 8 单元）：`emit/DeclWriter.type.ct`、`emit/EmitHeader.type.ct`、
  `emit/EmitInvariant.type.ct`、`emit/Emitter.h.ct`、`emit/EmitterCore.type.ct`、
  `emit/EmitterText.type.ct`、`emit/EmitterTry.type.ct`、`emit/Init.type.ct`；
  剥离注释/字符串/字符字面量后 **65 处 code `else if`（40 条判定链）** 全部机械改为
  `match (1)` 语句（整数主语 `1` + 守卫保留原条件顺序；无 else 支保留空 `_` 臂；
  grouping 守卫按等价提取局部布尔，如 EmitHeader 大写化链的 `not_alnum`）。源码形态
  改动、行为不变。
- 07:35 普查 258 处口径校正：该数含 `emit/EmitWriters.h.ct` 已由 SH195-D4A-EMIT
  （`0c99445cd` 等）收口的 119 处原始命中（117 code else-if + 2 字符串字面量）。
  SH195-D4A-EMIT 之后 emit 余簇原始命中 **141** 处、code 口径 **135** 处；A/B 按
  剩余单元分片：A = 上述 8 单元 code 65（raw 66；`EmitHeader.type.ct` 的
  `"else if"` 字符串字面量 1 处非判定链登记跳过）；B = `EntryWriter.h.ct` 19 +
  `LirPrint.type.ct` 21（raw 24，3 处非判定链）+ `ShellWriter.type.ct` 30 = code 70，
  由下一任务 `SH195-D4A2-EMIT-B` 承接，不在本片 sweep。
- 红→绿切片（≤5 链/片，红提交 → 绿提交，共 14 片；阈值 60→55→51→46→41→36→34→23→18→14→10→7→3→0，切片 8 为 1 链 11 处）：
  切片 1–7 覆盖 Init(1)/EmitterTry(2)/EmitterText(2)/EmitterCore(2)/Emitter.h(3)/
  EmitInvariant(4)/DeclWriter(17)，切片 8–14 覆盖 EmitHeader(34，含 1 条 11 臂链)。
  切片 6 后补一条括号修正提交 `34d61957d`（外层 `match` 多一右括号；seed 编译红证
  `selfhost/ct-ast/emit/DeclWriter.type.ct:1688:17: error: expected a method name`
  rc=1，修后编译通过）。
- 夹具：新增 `test/gates/d4_emit2_elseif.sh`（剥离注释/字面量后统计 A 片 8 单元 code
  `else if`，阈值 60→46→41→36→34→23→18→14→10→7→3→0；接入 `selfhost/check-ast.sh`
  gate 8）；终态 `sh test/gates/d4_emit2_elseif.sh .` → `OK (emit-A else-if=0 <= 0)`。
  `sh test/gates/sh195_metrics_consumers.sh .` 收录该夹具。
- 编译/seed：`bash selfhost/gen-seed.sh` 重签 **130 .c + 133 .h / 156,757 行**；
  `bash selfhost/check-seed.sh` → round 1 / round 2 两轮逐字节一致、负例（手改/符号链/
  FIFO/目录/隐藏文件/额外文件）全过；**warning-free 步 FAIL（1 failure）**属在途继承
  问题：match 守卫降级为 `if ((cond))` 触发 clang `-Wparentheses-equality`，基线
  （EmitWriters/Expr/Stmt/Parser 等既有 match 链）即有 153 处同类告警，本片转换增加同类
  告警但未改发射器，留 CI-HEAD-FIX 统一处理（与 D4a Emit/Grammar 记录同口径）。
- census/p88 重 pin：`tools/gates/lang73-census.tsv` 的 `emit/Emitter.h.ct` 行数
  1845→1851（wc 1844→1850）；`docs/history/p88_metrics.md` 头部 `emitter_after`
  1844→1850、`emitted_after` 141684→142339；`bash test/ast/p88_metrics.sh <new-seed-ct>`
  → `9 passed, 0 failed`。
- 门禁：`bash tools/check.sh ratchets` 全绿（charstr 6816、libc `strcmp=726` `realloc=17`
  `snprintf=0`、d2-tags B=7 C=10、ADT/trait-name 绿）；`fmt-lock`（1963 canonical）、
  `g0/g1/g2/g4/g6/g8/g9`、`ws-scope`（域 W4，64 changed，0 module-owned）全绿。

## D4a2 symbols + semantics 域（SH195-D4A2-SYMSEM，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/symbols/**` 2 文件（`Symbols.type.ct` 2 链 2 处、
  `SymbolsTypeText.type.ct` 12 链 33 处）+ `selfhost/ct-ast/semantics/**` 4 文件
  （`BuildChecks.type.ct` 5 链 5 处、`OwnershipPlanner.type.ct` 9 链 12 处、
  `TypeInfer.type.ct` 3 链 6 处、`TypeInitRewrite.type.ct` 4 链 5 处），
  code `else if` 合计 **63 处 / 32 条决策链**，按 D-136 / D-131 ≤5 链/片分 9 片
  机械改为 `match (1)` 语句（整数主语 + 守卫保持原条件顺序；无 else 支保留空 `_` 臂；
  含分组括号的守卫按既有口径提取局部布尔 `w11_*`），源码形态改动、行为不变。
- 红→绿切片（红提交 → 绿提交，共 9 片；阈值 58→48→40→28→23→17→11→4→0）：
  `acdbf8b60`→`2954eb6d1`、`f354a6b29`→`c20834b85`、`8a7f89dc5`→`c57d327ac`、
  `dcc44cf6e`→`9452696f9`、`1a33e1b94`→`8900dda88`、`21199e267`→`09660fc2c`、
  `cb00e2d43`→`d4a9f8166`、`6f8a54ecf`→`9eb71d5f1`、`860d7f71d`→`31537282a`。
- 夹具：新增 `test/gates/d4_symsem_elseif.sh`（剥离注释/字符串/字符字面量后统计 6
  单元 code `else if`，阈值 58→…→0；接入 `selfhost/check-ast.sh` gate 8）；
  终态 `sh test/gates/d4_symsem_elseif.sh .` → `OK (symsem else-if=0 <= 0)`；
  `sh test/gates/sh195_metrics_consumers.sh .` → `OK (80 fixtures)`。
- 编译/seed：`bash selfhost/gen-seed.sh` 重签 **130 .c + 133 .h / 157,294 行**；
  `bash selfhost/check-seed.sh` → **round 1 / round 2 两轮逐字节一致**，负例（手改 seed、
  符号链、FIFO、目录、隐藏文件、额外文件）全过；**warning-free 步 FAIL（1 failure）**
  属在途继承问题：既有 match 守卫降级 `if ((cond))` 触发 clang
  `-Wparentheses-equality`（EmitWriters/Stmt/Expr/EmitHeader 等既有链；本片 6 文件
  零新增告警），留 CI-HEAD-FIX 统一处理（与 D4a Emit/Grammar/emit-A 记录同口径）。
- p88：`bash test/ast/p88_metrics.sh /tmp/ct-ast-sh195-new` → `emitted C 47736 -> 142876`，
  重 pin `docs/history/p88_metrics.md` 的 `emitted_after` 142339→142876 后
  **9 passed, 0 failed**；`sh test/gates/sh195_d3_named_output.sh /tmp/ct-ast-sh195-new .`
  → `OK (3 golden corpora byte-identical)`；`lang73_census --check-expected` → OK（25 rows）。
- 门禁：`bash tools/check.sh ratchets` 全绿（charstr 6816、libc `strcmp=726` `realloc=17`
  `snprintf=0`、d2-tags B=7 C=10、ADT/trait-name 绿）；`fmt-lock` OK（1963 canonical）；
  `g0/g1/g2/g4/g6/g8/g9` 全绿；`ws-scope --task SH195-D4A2-SYMSEM` OK（W2）；
  **g7 红**因 `check-warnings.sh` 继承同一批 match 守卫告警（在途 CI-HEAD-FIX，非本片引入）；
  `dogfood_metrics.py --check` 报 `domain lint has no pinned baseline` 亦属继承基线问题
  （未改 lint 域）。

## D3S tir + lir 域（SH195-D3S-IR，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/tir/**` 3 个单元 75 处 + `selfhost/ct-ast/lir/**` 8 个单元
  58 处，合计 **11 文件 / 133 处 Mode 3 干净调用点**；`strcmp(a, b) == 0` / `!= 0`
  机械改为 `Str::eq(Str::from_char_str(a), Str::from_char_str(b))` / `!Str::eq(...)`，
  NUL 终止字节比较语义逐字节等价、行为不变（队列行 54+54 为分析期按行旧数，实测
  tir 54 代码行 / 75 调用点、lir 54 行 / 58 调用点）。
- 红证（T-7）：`baseline: 2e0a7c37d`，夹具 `test/gates/sh195_d3s_ir.sh`（已接入
  `selfhost/check-ast.sh` gate 8）。
  - 命令：`sh test/gates/sh195_d3s_ir.sh .`
  - 原始输出：`FAIL sh195_d3s_ir: tir/ still has 75 clean strcmp calls; lir/ still has 58 clean strcmp calls; tir/ Str::eq calls = 0 (expected 75); lir/ Str::eq calls = 0 (expected 58)`
  - 退出码：1
- 绿证：`sh test/gates/sh195_d3s_ir.sh .` → `sh195_d3s_ir: OK (tir strcmp=0 Str::eq=75, lir strcmp=0 Str::eq=58)`；
  `sh test/gates/sh195_d3_named_output.sh .temp/ct-d3sir .` → `3 golden corpora byte-identical`；
  `sh test/ast/p88_metrics.sh .temp/ct-d3sir` → `9 passed, 0 failed`。
- 棘轮：`tools/gates/libc-ratchet-baseline.tsv` 仅收缩本片 11 个文件的 `strcmp` 列
  （TBuilder 53→0、TGraph 15→0、TModule 7→0、LModule 2→0、LirExpect 12→0、Lower 4→0、
  LowerExpr 18→0、LowerSession 2→0、LowerStmt 5→0、LowerTypes 11→0、LwCleanupWalk 4→0），
  其余列/行不动；`bash tools/check.sh ratchets` 全绿（libc `strcmp=593`、d2-tags B=7 C=10 等）。
- seed：`bash selfhost/gen-seed.sh` 重签（130 `.c` + 133 `.h` / 157,294 行，仅本片 11 个
  发射单元 + `MANIFEST.sha256` 变更）；`bash selfhost/check-seed.sh` 的 manifest / 两轮
  逐字节 / 负例全 OK，仅 warning-free 步因在途继承的 W4 域 `emit/DeclWriter.type.ct:1881`
  `-Wparentheses-equality` 报红（本片未改该域文件，留 W4/CI-HEAD-FIX）。
- 门禁：`fmt-lock` OK（1963 `.ct` canonical）；`ws-scope --task SH195-D3S-IR` → OK
  （W3，11 module-owned）。`dogfood_metrics --check` 报 `domain lint has no pinned baseline`
  为在途既有红（本片未触 lint 域）。

## D4a2 tir + lir 域（SH195-D4A2-IR，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/tir/**` 3 文件 17 处（TGraph 3 链 12 处、TBuilder 1 链 1 处、
  Verifier 2 链 4 处）+ `selfhost/ct-ast/lir/**` 4 文件 45 处（LirExpect 3 链 11 处、
  LowerExpr 7 链 9 处、LowerStmt 7 链 8 处、LowerTypes 14 链 17 处），合计 **62 处
  else-if / 38 条决策链**（队列行 45+17 与实测一致）。按 D-136 / D-131 ≤5 链/片分 8 片
  机械改为 `match (1)` 语句（整数主语 + 守卫保持原条件顺序；无 else 支保留空 `_` 臂；
  含分组括号守卫按等价无分组臂拆分，保留原短路求值顺序），源码形态改动、行为不变。
- 红→绿切片（红提交 → 绿提交，共 8 片，阈值 tir 4→0 / lir 45→34→29→22→16→11→5→0）：
  `e45103a08`→`e3dd70065`、`fb6b40868`→`aa1b3862a`、`2a799b74a`→`a982fa957`、
  `c3a417331`→`88ac6e7e8`、`175b83892`→`a50e19856`、`5c9cc6fab`→`0188ffa91`、
  `ab941fdf5`→`0a534a685`、`4695a24c8`→`d27a063f7`。
- 夹具：新增 `test/gates/d4_ir_elseif.sh`（剥离注释/字符串/字符字面量后统计 tir/lir
  code `else if`；接入 `selfhost/check-ast.sh` gate 8）；终态
  `sh test/gates/d4_ir_elseif.sh .` → `OK (tir else-if=0 <= 0; lir else-if=0 <= 0)`；
  `sh195_metrics_consumers.sh` 自动收录该夹具。
- 编译/seed：`CT_BOOTSTRAP_CT` 方式重签 seed（**130 .c + 133 .h / 157,905 行**，仅 tir/lir
  与行号受影响的 19 文件 + `MANIFEST.sha256` 变更）；`bash selfhost/check-seed.sh`
  manifest / round 1 / round 2 / 负例全 OK，仅 warning-free 步因在途继承的 W4 域
  `emit/DeclWriter.type.ct:1881` `-Wparentheses-equality` 报红（本片未改该域文件，
  留 W4/CI-HEAD-FIX）。
- 重 pin：`tools/gates/lang73-census.tsv` `tir/TGraph.h.ct` 548→559；
  `docs/history/p88_metrics.md` 头部 `emitted_after` 142876→143487（新版编译器单次
  `build --emit-c` 实测 143,487 行）。
- 门禁：`bash tools/check.sh ratchets` 全绿（charstr 6816、libc `strcmp=593`
  `realloc=17` `snprintf=0`、d2-tags B=7 C=10、ADT/trait-name 绿）；`fmt-lock` OK
  （1963 canonical）；`g0/g1/g2/g4/g6/g8/g9` 全绿；
  `DEV_LOOP_TASK_ID=SH195-D4A2-IR bash tools/check.sh ws-scope` → OK（W3，2 changed，
  0 module-owned）；`dogfood_metrics.py --check` 仍报在途 `lint` 域无 pin 基线
  （本片未触 lint 域）。

## D2 EmitWriters 域核账（SH195-D2-EMIT，2027-01-02，D-136 批清分片）

- 队列行所写「D2：EmitWriters 7 处」是 2026-12-14 分析期旧数；该 7 处已在 D2 切片⑦
  （`0693688b0`，见上文「D2 切片⑦·emit `EmitWriters` 收尾」红/绿证）全部转为
  `Vec<int>` / `Vec<char>`，`EmitWriters.h.ct` 的 `MAX_HOISTS` / `MAX_INTOS` 死镜像同批退休；
  2026-12-27 D-84 又按「A14 清 + 18 挂账」收口 D2（18 处挂账均在 emit 域外）。
- HEAD 复核：`grep -rn 'realloc' selfhost/ct-ast/emit` 仅命中注释与分配器名称字符串
  （`Emitter.h.ct:948` `alloc_r = "realloc"`）；`tools/gates/libc-ratchet-baseline.tsv`
  中 emit 域 16 个单元 `realloc` 列全为 0，`test/gates/d2_emitw_realloc.sh` 实测
  **emit realloc=0**。build 域剩 4 处（`AmalgamWriter`/`Module` B 2 +
  `Cache`/`ModuleBoundary` C 2），均为 D-84 挂账站点，不在本片射程。**本片无源码改动**。
- 验证：`sh test/gates/d2_emitw_realloc.sh` → `d2_emitw_realloc: OK (emit realloc=0)`；
  `bash tools/check.sh ratchets` 全绿（charstr 6816、libc `strcmp=593` `strlen=389`
  `memcpy=83` `memcmp=28` `snprintf=0` `malloc=64` `realloc=17` `free=345` `void *=417`、
  d2-tags B=7 C=10、ADT、trait-name）；`fmt-lock` OK（1963 canonical）；
  `DEV_LOOP_TASK_ID=SH195-D2-EMIT bash tools/check.sh ws-scope` → OK（W4，1 changed，
  0 module-owned，changed 为他席共享区文档，不在本任务提交集合）。
- 纯文档 + 台账，未改编译器源码，无需 seed/golden 重签。

## D3S emit + build 域（SH195-D3S-EMIT，2027-01-02，D-136 批清分片）

- 范围：`selfhost/ct-ast/emit/**` 12 个单元 273 处 + `selfhost/ct-ast/build/**` 3 个单元
  104 处，合计 **15 文件 / 377 处 Mode 3 干净调用点**（356 代码行；队列行 256+101 为
  分析期按行旧数）。其中 371 处 `strcmp(a, b) == 0` / `!= 0` 机械改为
  `Str::eq(Str::from_char_str(a), Str::from_char_str(b))` / `!Str::eq(...)`；
  emit 域 `EmitHeader.type.ct` 6 处排序比较 `strcmp(a, b) > 0` 改为
  `str_compare(Str::from_char_str(a), Str::from_char_str(b)) > 0`（`str_compare` 与
  `strcmp` 同为无符号字节序，-1/0/1 与负/零/正等价），行为不变。
- 红证（T-7）：`baseline: e36190fff`（红提交 `f5ef92f62`），夹具
  `test/gates/sh195_d3s_emit.sh`（已接入 `selfhost/check-ast.sh` gate 8）。
  - 命令：`sh test/gates/sh195_d3s_emit.sh .`
  - 原始输出：`FAIL sh195_d3s_emit: emit/ still has 273 clean strcmp calls; build/ still has 104 clean strcmp calls; emit/ Str::eq calls = 0 (expected 267); build/ Str::eq calls = 0 (expected 104); emit/ str_compare calls = 0 (expected 6)`
  - 退出码：1
- 绿证：`sh test/gates/sh195_d3s_emit.sh .` →
  `sh195_d3s_emit: OK (emit strcmp=0 Str::eq=267 str_compare=6; build strcmp=0 Str::eq=104)`；
  `sh test/gates/sh195_d3_named_output.sh .temp/ct-d3semit .` →
  `3 golden corpora byte-identical`。
- 棘轮：`tools/gates/libc-ratchet-baseline.tsv` 仅收缩本片 15 个文件的 `strcmp` 列清零；
  `bash tools/check.sh ratchets` 全绿（libc `strcmp=216`、d2-tags B=7 C=10 等）；
  `fmt-lock` OK（1963 canonical）；`DEV_LOOP_TASK_ID=SH195-D3S-EMIT bash tools/check.sh ws-scope`
  → OK（W4）。`sh selfhost/seed-ct.sh build .temp/ct-d3semit` rc=0。
- seed：`bash selfhost/gen-seed.sh` 重签 130 `.c` + 133 `.h` / 157,910 行；
  `bash selfhost/check-seed.sh` 的 manifest / 两轮逐字节 / 负例 OK（运行超时前落日志），
  仅 warning-free 步因在途继承的 `emit/DeclWriter.type.ct:1881` `-Wparentheses-equality`
  报红（本片未改该行，留 W4/CI-HEAD-FIX）。
- **流程事故登记**：本片转换在提交前被并发席位的 `docs(gov): CT-GOV-1 批A`（`3760d6e84`）
  以宽范围 add 扫入其提交（同批含本片源码 15 文件、`libc-ratchet-baseline.tsv` 与重签 seed）。
  该提交已推送，按「不改写已推历史」保留；本段为 D3S-EMIT 的交付记录，红提交 `f5ef92f62`
  仍在 HEAD 祖先中。后续席位须遵守只 `git add` 本任务文件，禁止 `git add -A` 代提交他席 WIP。

## D4a2 emit 簇后半（SH195-D4A2-EMIT-B，2027-01-02，D-136 批清分片）

- 范围（B 片 3 单元）：`selfhost/ct-ast/emit/EntryWriter.h.ct` 19 处 / 10 链、
  `selfhost/ct-ast/emit/LirPrint.type.ct` 21 处 / 18 链（另有 3 处 `"else if ("`
  字符串字面量非判定链，登记跳过）、`selfhost/ct-ast/emit/ShellWriter.type.ct`
  30 处 / 19 链，合计 **70 处 code else-if / 47 条决策链**；按 D-136 / D-131 ≤5 链/片
  机械改为 `match (1)` 语句（整数主语 + 守卫保持原条件顺序；无 else 支保留空 `_` 臂；
  含分组括号的守卫按等价提取局部 bool：LirPrint `vptr_loop`、ShellWriter
  `row_inst_hdr`/`row_type_opaque`/`row_global_vis`），源码形态改动、行为不变。
- 红→绿切片（红提交 → 绿提交，共 10 片；阈值 61→51→46→41→34→27→18→12→6→0）：
  `b93ed432b`→`4ec3092d6`、`ac1605a90`→`6a27a4825`、`4498b4506`→`5046478fb`、
  `6f56e889c`→`21e112f1d`、`89ac04115`→`5c53853a3`、`29245dc9a`→`fe4a77427`、
  `ca88381b9`→`8b2360cca`、`4f7c04c59`→`02091538d`、`e9017fe07`→`b29fcc1da`、
  `02697b696`→`90ec47df0`。
- 夹具：新增 `test/gates/d4_emit3_elseif.sh`（剥离注释/字符串/字符字面量后统计三单元
  code `else if`，阈值 61→…→0；接入 `selfhost/check-ast.sh` gate 8）；
  终态 `sh test/gates/d4_emit3_elseif.sh .` → `OK (emit-B else-if=0 <= 0)`；
  `sh test/gates/sh195_metrics_consumers.sh .` → `OK (82 fixtures)`。
- 编译/seed：`bash selfhost/gen-seed.sh` 重签 **130 .c + 133 .h / 158,659 行**；
  `bash selfhost/check-seed.sh` 的 manifest / round 1 / round 2 / 负例全 OK，
  仅 warning-free 步为在途继承红（`emit/DeclWriter.type.ct:1881`
  `-Wparentheses-equality`，本片未改该行）。
- 重 pin：`tools/gates/lang73-census.tsv` `emit/EntryWriter.h.ct` 2473→2515；
  `docs/history/p88_metrics.md` `emitted_after` 143487→144238（rebase 合并
  SH126-S11-GB1 后复算）；`bash test/ast/p88_metrics.sh .temp/ct-sh195b-merge`
  → `9 passed, 0 failed`（emitted C 47736 -> 144238）。
- 门禁：`bash tools/check.sh ratchets` 全绿（charstr 6816、libc `strcmp=216`
  `realloc=17` `snprintf=0`、d2-tags B=7 C=10、ADT/trait-name 绿）；`fmt-lock` OK
  （1951 canonical）；`g0/g1/g2/g4/g6/g8/g9` 全绿；
  `DEV_LOOP_TASK_ID=SH195-D4A2-EMIT-B bash tools/check.sh ws-scope` → OK（W4）；
  `sh test/gates/sh195_d3_named_output.sh .temp/ct-sh195b .` →
  `3 golden corpora byte-identical`；`dogfood_metrics.py --check` 仍报在途 `lint`
  域无 pin 基线（本片未触 lint 域）。
