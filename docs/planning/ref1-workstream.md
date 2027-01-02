# REF-1 — selfhost 重构 W0–W6（完成，带登记例外；W9–W12 已移出 REF-2）

> **状态：REF-1 完成（带登记例外，2026-12-07，用户选 A）**：W0 已收口；W1「P0 交付」、W2「P1 交付」、W3「P2 交付」、W4「P3 交付」、W5「P4 交付」（记录式，2026-12-05）已达成；W6 判「G1 交付」（记录式，2026-12-06）；R6-2c（build deps 11→4）S1–S6 已交付、R6-2d 尾项已交付（2026-12-07）。**登记例外**：[D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 把 `Symbols` 生成头外部函数签为 **112 只降不升**（D-045 的 10 是 REF-2 终局）；[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) 把 `--two-instance` 的完成证据限定为 **25 行类型夹具**（真 `*_new` 双实例归 REF-2）。**W9–W12 与 E5-8 已移出 REF-1**，由 [REF-2 / v1.3.4 计划](ref2-v134-plan.md) 承接；**REF-2 W12（2026-12-07）已清偿两条例外**（Symbols 10、30/6 真双实例、全量 DoD 绿），REF-1 的历史完成口径不回改。
> **REF-1 是维护工作流，不占 phase、不 bump 版本；完成时版本 `1.3.3`（HEAD `c4918eecc`）；REF-2 收口版本 `1.3.4`。**
> **性质**：REF-1 是 selfhost 重构（方案 P0–P5 的波门），不是新语言特性批；不改用户语法、C ABI、诊断码。
> **Owner**：REQ（工作流口径/版本）· ARCH（方案/ADR/边界）· DEV（实现）· VERIFY（红证/验收）·
> EDITOR（范围/证据）· REV（golden/终局复核）。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `REF-1`（无 phase 号、不占 MINOR） |
| 目标 | 按 [REF-1 方案](selfhost-refactor-plan.md) 完成 14 个一级模块、真实类型清单（无空壳）、叶子不透明、颗粒度棘轮与四类直读归零；W6 判「G1 交付」；R6-2c/R6-2d 完成；D-052/D-053 登记例外 |
| 范围 | W0 治理 → W1 P0 → W2 P1 → W3 P2 → W4 P3 → W5 P4 → W6 P5；对应方案 P0–P5。G1 后的 W9–W12 已移出，归 [REF-2](ref2-v134-plan.md) |
| 非目标 | 不新增用户语法/语言特性；不改 `--lib` 契约面；不做完整 IR/优化器；不重开 SH-134；不做宿主不透明化；本阶段不设文件大小门禁；真双实例与 Symbols 10 归 REF-2 |
| 交付物 | 14 模块与 `module.toml`、`types.tsv`（真实清单，总数记录）、`source/lex/ast` 四类型与三入口、`semantics` 独立、`Symbols` 拆分、`emit`/`lir` 归位、`build`/`cli` 收口、三套 J-1 脚本、J-5/J-7 证据、G1/R6-2c/R6-2d 报告 |
| 任务清单 | §2（S0–S6 波门；W9–W12 已移出 REF-2） |
| 退出判据 | E5-1…E5-7（E5-8 已移出 REF-2） |
| 版本 | **不 bump**；完成时 `1.3.3`；归 `v1-PH-3` 第三阶段维护工作流，不新增 phase/版本 |
| 已知风险 | R5-1…R5-5（§7） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置版本 | `v1.3.1` 已发布（tag → `2d444630f`）；`v1.3.2` 已发布（`f6c3c331f`）；`v1.3.3` 已发布（tag → `e7cfb33f5`）；`v1-PH-3` 已收口 | 已满足 |
| 决策 | [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md)（D1–D4 + G1 澄清）已 accepted；[D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md)（P2 机械 call-site 例外）记录式 accepted；[D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md)（R5-4 后移 W6）记录式 accepted；[D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md)/[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)（REF-1 登记例外）记录式 accepted | 已满足（D-046/D-047/用户自然人补签待） |
| 治理物 | [J-1 spec](ref1-j1-spec.md) · [J-8/J-11/J-12](ref1-governance.md) · 卡/账本/roadmap | 已落，签收待补 |
| 编号 | 归 `v1-PH-3` 第三阶段；不新增 phase | 已改 |
| 版本 | **不 bump**；完成时 1.3.3；不需要 V-1 偏离 | 已确认 |
| 回退 | 一模块/一函数一提交；`git revert` 单批回滚；不重钉 seed（发版时统一重钉） | 设计 |

## 2 任务（波门）

> S0–S6 是**波门**（该波的收口与证据），不是整波实现；波内实现按[路线 §3](selfhost-refactor-roadmap.md)
> 的 `R<wave>-*` 逐项切分，一项一交付、一验收、一提交、可单独回滚。路线 §3 的逐行 `effort` 尚未补齐，
> W1 开工前由 REQ 补列；未补不得开工。

| 任务 | 波 | 交付 | 验收（摘要） | 体力 | no-test / 红证 |
| --- | --- | --- | --- | --- | --- |
| S0 | W0 | 五份治理物（D-040 / J-1 / J-8 / J-11 / J-12）+ 卡 + 账本行 + roadmap 行 | 文档存在、`g1` 识别、`check-docs` 绿；J-12 W0 行签齐 | S | `no-test: 纯文档治理，无可执行行为（T-7 例外，需 EDITOR/REVIEW 签）` |
| S1 | W1 P0 | `program` 抽出；`emit` 去 `frontend::module`；`module.toml` + 递归 `module_check`；`fn_size` 前缀/直读脚本 | 方案 §4 P0 的 6 条命令；E5-2 | M | 已交付（2026-12-05；D-041/D-042/D-043） |
| S2 | W2 P1 | `SourceFile`/`Span`/`Pos`/`LineIndex`、`TokenStream`、`NodeRef`；`Lexer`/`Arena` 对外面 | J-5 三件；直读 ≤8,400；E5-3 | M | 已交付（2026-12-05；D-044/D-045） |
| S3 | W3 P2 | `Expr`/`Parser`/`Stmt` 拆分；`semantics` 独立；`chk_*`/`Memory` 拔出 | J-7 三件；直读 ≤7,000；E5-4 | M | 已交付（2026-12-05，记录式；D-046；J-12 W3 行） |
| S4 | W4 P3 | `Symbols`/`TBuilder`/`TModule` 拆分；`Diag` 会话化；调用形落位 | 直读 ≤5,500；`check-seed` 两轮；E5-5 | M | 红证按 R4-*；REVIEW 通过（E5-5）；**W4「P3 交付」（记录式，2026-12-05）** |
| S5 | W5 P4 | `lw_expr_body`/`em_expr_mcall` 拆分；`Emitter`/`Lower` 拆分；`g_lir_out` 归零 | 直读 ≤3,000；goldens；E5-6 | M | 红证按 R5-*；**W5「P4 交付」（记录式，2026-12-05）；R5-4 后移 W6（D-047）** |
| S6 | W6 P5 | `Driver::run` 拆分；`build` 只做编排；G1 判定；R6-2c/R6-2d 尾项 | 直读 = 0；类型 ≤12/12；函数 ≤250；E5-7 | M | 红证按 R6-*；**G1 交付（2026-12-06）；R6-2c S1–S6 完成、R6-2d 完成（2026-12-07）；D-052/D-053 例外** |

### 2.1 G1 后尾波 W9–W12（已移出，归 REF-2）

> W9–W12（替代 SH-126 B3 的 ADR、22 registry / 真双实例、74 入口 / 2,014 调用迁移、收口）
> 已于 2026-12-07 整体移出 REF-1，归 [REF-2 / v1.3.4 计划](ref2-v134-plan.md)；本卡不再持有
> 这些任务，也不把它们作为 REF-1 的退出判据。REF-1 的未达项由
> [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md)（Symbols 112 只降不升）与 [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)
> （`--two-instance` 25 行夹具）登记为例外，REF-2 承接 10 与真双实例的终局。

## 3 退出判据

| ID | 断言 | 验收命令/证据 |
| --- | --- | --- |
| E5-1 | W0 治理齐备：D1–D4 + G1 澄清签收；J-1/J-4/J-8/J-11/J-12 在案；卡与账本行可被门禁识别 | `tools/check.sh g1`；`python3 test/docs/check-docs.py`；五份文档存在；J-12 W0 行签齐 |
| E5-2 | W1「P0 交付」：`emit` 对 `frontend::module` import = 0；`program` 抽出；递归 `module_check` 绿（D-043 的 pinned baseline）；本波类型 ≤40 字段、`Module` 方法 ≤50 | 方案 §4 P0 六条命令；`layering_check.py --reverse-deps`；`module_check.py --check --recursive --baseline` |
| E5-3 | W2「P1 交付」：四类型 + 三入口落位；`Lexer`/`Arena` 不透明；J-5 三件齐；本波函数 ≤500、类型 ≤30 | `direct_read_check.py --check --max 8400`；J-5 探针；`module_check.py --opaque --leaves Lexer,Arena` |
| E5-4 | W3「P2 交付」：`Expr`/`Parser`/`Stmt` 拆分；`semantics` 不 import emit/LIR；J-7 三组绿；类型 ≤20/25、函数 ≤400 | J-7 三件套；`grep -rn 'import backend::emit\|import backend::lir' selfhost/ct-ast/semantics` = 0；`--max 7000` |
| E5-5 | W4「P3 交付」：`Symbols` ≤15 字段且对外 ≤10 方法；`TBuilder`/`TModule` ≤15 字段；本波函数 ≤300 | `module_check.py --opaque --leaves Symbols`；`--max 5500`；`check-seed` 两轮 |
| E5-6 | W5「P4 交付」：`g_lir_out` = 0；`Emitter`/`Lower` ≤12 字段；三个巨函数 ≤250；本波类型 ≤12/15 | `grep -rn 'g_lir_out' selfhost/ct-ast \| wc -l` = 0；`fn_size.py --all --max 250`；`--max 3000` |
| E5-7 | W6「G1 交付」：E5-7 命令列六项 + 反向 import 绿；14 模块/真实类型清单（无空壳）；类型 ≤12/12；函数 ≤250；直读 = 0；命名只写「G1 交付」 | `module_check.py --check --recursive` + `--types`（清单真实、无空壳） + `--limits --fields 12 --methods 12`；`direct_read_check.py --check --expect 0`；`check-all.sh`；`check-seed.sh` 两轮 |

> **E5-8 已移出（2026-12-07）**：原「G1 后尾波 W9–W12」判据整体移出 REF-1，
> 归 [REF-2 / v1.3.4 计划](ref2-v134-plan.md) 的 E6-1…E6-4；REF-1 的退出判据只保留
> E5-1…E5-7。D-052 的 Symbols 112 与 D-053 的 25 行夹具是**登记例外**，不改 E5-7 命令列。
> **2026-12-07 W12 更新**：E6-1…E6-4 已全部通过（REF-2 完成）；D-052/D-053 例外已清偿，
> E5-7 的 6/5/10、30/6 真双实例与 Full DoD 均绿。见 [W12 报告](ref2-w12-report.md)。

### 3.1 判据对照（每条至少两处引用）

| 判据 | 覆盖波 | 验收位置 | 签收 |
| --- | --- | --- | --- |
| E5-1 | W0 | §5 五项状态 + J-12 W0 行 | EDITOR / REQ / REVIEW |
| E5-2 | W1 | §2 S1 + 方案 §4 P0 | VERIFY / EDITOR |
| E5-3 | W2 | §2 S2 + J-5 | VERIFY / REVIEW |
| E5-4 | W3 | §2 S3 + J-7 | VERIFY / REVIEW |
| E5-5 | W4 | §2 S4 + `check-seed` | VERIFY / EDITOR |
| E5-6 | W5 | §2 S5 + `g_lir_out` | VERIFY / REVIEW |
| E5-7 | W6 | §2 S6 + §6 G1 | VERIFY / EDITOR / REQ |

> 一条任务只对应一条退出判据（T-5）；任一判据未过不得开下一波。
> E5-8（W9–W12）已移出，判据见 [REF-2](ref2-v134-plan.md) §4。

> **REF-1 完成口径（EDITOR/REQ 记录式，2026-12-07；用户选 A）**：REF-1 判
> **「完成（带登记例外）」**：E5-1…E5-7 按记录式证据成立（E5-7 六项 + 反向 import 0）；
> [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 把 `Symbols` 生成头外部函数签为 **112 只降不升**
> （D-045 的 10 归 REF-2 W11/W12），[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) 把 `--two-instance`
> 的完成证据限定为 **25 行类型夹具**（真 `*_new` 双实例归 REF-2 W10）。**不写「全量 DoD
> 全绿」、不写「重构完成」**：例外是登记债，不是已达成项；E5-8/W9–W12 移出 REF-1。
> 时点：HEAD `c4918eecc`，版本 `1.3.3`，不 bump/tag/push。用户 2026-12-07 选择 A
> （签收例外完成 REF-1）。

> **E5-6 口径（EDITOR/REQ 记录式，2026-12-05）**：E5-6 的 `fn_size.py --all --max 250`
> 是 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) §4 与 [路线 §2.2](selfhost-refactor-roadmap.md) 的
> **W6 全量终局口径**；W5 按路线 §2.2「本波触及对象」判。实测：基线 `ff1d13a2a` 有
> **29** 个 >250，W5 结清 4 个（R5-1 的 `lw_expr_body`/`em_expr_mcall`、R5-3 的
> `lw_pw_expr`/`lw_pw_stmt`），HEAD `44bcc4514` 余 **25** 个清单外存量，全部归 W6。
> 因此 E5-6 在 W5 判**通过**（三个目标巨函数 ≤250 + 本波类型 ≤12/15 + `g_lir_out` = 0），
> 但 `--all --max 250` 字面仍 rc=1，**不作 W5 回归**、也不写成已绿。REV 报告 §6 的
> 「27 个存量」是漏扣 R5-1 两个的计数，实测 25；口径与结论不变。

> **E5-7 判定口径（REV/EDITOR/REQ 记录式，2026-12-06；完成前时点记录）**：E5-7 按本行**命令列的六项
> + 反向 import** 判定，HEAD `3f7fbe48b` 全部 rc=0：14 目录/14 `module.toml`、
> 111 单元/14 模块/0 环、`types.tsv` 308 行/无空壳、`--limits 12/12` 零违规、
> 2,125 函数 ≤250、四类直读 0、`check_revdep --expect 0 --no-whitelist` observed=0。
> **R6-2c（build deps 11→4）不属于 [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) D2 的 G1 四项**
> （14 目录 + 每模块 `module.toml` + 无反向 import + 旧目录消失），它是路线 R6-2
> 的 P5 后续，转 [R6-2c 独立立项](ref1-r6-2c-project.md)；因此 **G1 交付成立，
> 但 R6-2c 未做、不签「P5 交付」、不声称收口**（本段为 2026-12-06 时点；
> R6-2c 已于 2026-12-07 交付，见下段）。方案 §2.4 的 `--exports`
> 与 §2.2 的 `--two-instance` 不在 E5-7 命令列，登记为 G1 后债，不写成
> 「全量 DoD 全绿」。见 [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)。

> **R6-2c 收口口径（REV/EDITOR/REQ/REVIEW 记录式，2026-12-07；完成前时点记录）**：R6-2c 的 S1–S6
> 已交付：`build/module.toml` deps == 4（`program/semantics/emit/lir`），
> `build/Module.h.ct` 不再 import 或限定引用 ast/source/diag/symbols/lex/grammar/tir，
> `ParseBoundary` 迁入 `semantics`；红/绿父子 6/6、红树 6/6 rc=1，seed 120 `.c` +
> 122 `.h` 两轮、check-all 10 道、REF-1 150/0、IR 87/0、J-7 3/3。
> **REF-1 仍只写「G1 交付 + R6-2c 完成」**：方案 §2.4 的 `--exports`（rc=1）、
> §2.2 的 `--two-instance`（未实现）、D-045 的叶子方法计数、D-040 D1 的单元/代码行/
> 单单元参考数（123 / 92,375 / 35 个 >800 单元）未纳入 E5-7 命令列且参考数未达，
> 因此**不写「重构完成」、不签「P5 交付」、不声称收口**。见
> [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)。

> **R6-2d 收口口径（DEV 交付，2026-12-07；完成前时点记录）**：补齐 full DoD 的三个可执行尾项：
> `--opaque` 现在计 impl + `use` trait 方法（`Lexer` 6/6、`Arena` 5/5、`Symbols` 9/10，
> 负例在 `--selftest`）；`ArenaOps` 8→5；`--exports` 改为读 `module.toml` 的窄
> `exports`（facade 类型或 `prefix_*` pub 函数族，每模块 ≤3，首 facade 方法 ≤10），
> 14 份声明收窄、Module 12→10 方法；`--two-instance` 实现，25 个 behavior 类型全有
> `test/ast/two_instance/<Type>.ct` 夹具。
> **仍不写「重构完成」**：D-045 §4 的**生成头外部函数**（`Lexer` 43 / `Arena` 16 /
> `Symbols` 202）仍是 W3 规模调用点迁移债；`--two-instance` 的 singleton host 只能取
> 两个同进程句柄，真双实例构造是设计债；D-040 D1 的 123 单元 / 92,374 代码行 / 35 个
> >800 单元按 D1.3 只记录、不设门禁。版本仍 **1.3.2**，不 bump/tag/push。

## 4 W0 五项状态（2026-12-04）

| 项 | 交付物 | 状态 |
| --- | --- | --- |
| R0-1 | [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md)（D1–D4，盖用户 2026-12-04 批准事实） | ✅ 已落；EDITOR 落盘待签 |
| R0-2 | [ref1-j1-spec](ref1-j1-spec.md)（三脚本规格 + J-4 迁移面） | ✅ 已落；VERIFY 复算待签 |
| R0-3 | [ref1-governance](ref1-governance.md)（J-8 / J-11 / J-12） | ✅ 已落；EDITOR 签收待补 |
| R0-4 | 本工作流 + 账本行 + roadmap 行（W0 已收口（2026-12-04）） | ✅ 已落；REQ 已签收 |
| R0-5 | G1 判定点澄清（§6，与 D-040 §3 同文） | ✅ 已落；EDITOR 签字待补 |

> W0 已收口，W1「P0 交付」、W2「P1 交付」、W3「P2 交付」、W4「P3 交付」（均记录式）已达成；本工作流不声称任何 wave 收口，只声称 **「REF-1 完成（带登记例外）」**（G1 交付 + R6-2c 完成 + R6-2d 完成；D-052/D-053 例外），不声称「全量 DoD 全绿」或「重构完成」。

## 5 版本口径（2026-12-05 修正；2026-12-07 完成时点更新）

- REF-1 是**维护工作流，不是 feature phase**，因此**不 bump 任何版本**；
- 完成时版本为 `1.3.3`（`v1.3.2` 已发布 `f6c3c331f`；`v1.3.3` 已发布 tag → `e7cfb33f5`）；
  `1.3.3` 是 LANG-54 patch，不是 REF-1 的 bump；
- REF-1 归 `v1-PH-3` 第三阶段维护工作流；不新增 phase、不 bump 版本；
- `v1-PH-4` 冻结记录保留，但 REF-1 不涉及后续 MINOR；
- 删除 `ref1-skip-1.4.0` 偏离；REF-1 不需要 V-1 版本偏离。
- 2026-12-07：R6-2c 完成；版本仍 **1.3.2**；只写「G1 交付 + R6-2c 完成」，
  不写「重构完成」，不签「P5 交付」（完成前时点记录）。
- 2026-12-07：R6-2d 完成 `--opaque` 方法计数、ArenaOps 8→5、`--exports` 语义与
  `--two-instance`；版本仍 **1.3.2**；生成头外部函数与 singleton 双实例债如实保留，
  仍不写「重构完成」（完成前时点记录）。
- 2026-12-07：**REF-1 完成（带登记例外，用户选 A）**；完成时版本 **1.3.3**；
  [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 签 Symbols 112 只降不升、[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)
  签 `--two-instance` 25 行夹具；W9–W12/E5-8 移出至 [REF-2 / v1.3.4](ref2-v134-plan.md)；
  仍不写「全量 DoD 全绿」/「重构完成」，不 bump/tag/push。

## 6 G1 判定点澄清（R0-5）

- **判定时点：P5 末（W6 收口前）**。G1 = 14 个一级模块目录全部落位 + 每个模块 `module.toml` +
  无反向 import + 旧目录消失；不是 P0/P1 就宣告。
- **G1 只能写「G1 交付」**。判定通过前不得写「G1 完成/验收通过/重构完成」；P0–P4 只能写
  「P0 交付」…「P4 交付」。
- **「重构完成」更严格**：方案 §2 全部门禁绿 + 14 模块 + 真实类型清单（无空壳） + 直读 = 0 + 类型 ≤12/12 +
  函数 ≤250 才可使用；G1 交付 ≠ 重构完成。
- **2026-12-07 完成前口径**：R6-2c 完成后，G1 四项与 E5-7 命令列均绿，但方案 §2 的
  `--exports`/`--two-instance`、叶子方法计数、单元/代码行/单单元参考数未纳入或未绿；
  只写「G1 交付 + R6-2c 完成」，不写「重构完成」。
- **2026-12-07 R6-2d 完成前口径**：`--exports`、`--two-instance`、`--opaque` 方法计数均已实现并
  绿；但 D-045 的生成头外部函数计数与 singleton host 的真双实例构造仍是设计债，
  D1 参考数只记录。不写「重构完成」，不签「P5 交付」。
- **2026-12-07 REF-1 完成口径**：G1 交付 + R6-2c 完成 + R6-2d 完成；D-045 的
  Symbols 10 与真双实例由 [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md)/[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)
  登记为例外，归 [REF-2](ref2-v134-plan.md)。REF-1 可写「完成（带登记例外）」；
  **「重构完成」仍不写**（全量 DoD 未全绿，例外是登记债）。
- 判定输入：J-1 三套命令 + J-12 签收行；口头确认/卡面备注/提交正文不能替代。

## 7 风险

| # | 风险 | 缓解 |
| --- | --- | --- |
| R5-1 | 先搬目录后拆类型，巨型对象换个位置继续长 | 每波前置「拆分完成」；超本波上限不得进迁移清单 |
| R5-2 | 生成 C/golden 漂移被整批重钉 | 逐条差异清单 + REV 签收；P0/P1 以逐字节不变为前提 |
| R5-3 | 单写者冲突（`Expr`/`Emitter`/`Module`） | 波内冻结；同一文件同一时刻一个写者 |
| R5-4 | 门禁计数与文档计数漂移 | 同步 6 处计数；`check-docs` 作为每批必跑 |
| R5-5 | 治理项未签就开工 | R0-1 未签不开 W1；J-12 缺签即未完成 |

## 8 不做什么

- 不在本阶段设文件大小门禁；不按行数硬切文件（D-040 D1）。
- 不做宿主不透明化；不把叶子完成写成不透明化完成（D-040 D3）。
- 不把 P2 扩散到 emit/LIR 的发射/降级行为；[D-046](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-046.md) 只允许 8 文件机械 call-site；不把 G2 31 写成承诺（D-040 D2/D4）。
- 不用空壳模块、转发层或 `// TODO` 换位置；不为收口放宽阈值。
- 不为 REF-1 bump 任何版本；版本保持 1.3.2，W6 只判「G1 交付」。

## 9 开卡与冻结记录

> 以下为按日期追加的历史记录；其中「未达成/未开工/未收口」均为**当日时点**，
> 最终口径见文首、§3「REF-1 完成口径」与 §5（2026-12-07 完成，带 D-052/D-053 登记例外）。

- 2026-12-04：`v1.3.1` 发布后按所有者“按你的意见来”开卡；REF-1 由工作代号收进 phase，
  编号：REF-1 归 `v1-PH-3` 第三阶段；不新增 phase。
- 2026-12-05：W3「P2 交付」（记录式）；B1 由 D-046 的 8 文件机械 call-site 例外闭合，B2/B3 见 [W3 整改轮报告](ref1-w3-remedy.md)；D-046 的 ARCH/EDITOR 记录签收与用户补签待。
- 2026-12-05：W4 REVIEW 复核：E5-5 机械判据通过；**W4「P3 交付」（记录式）**——VERIFY/EDITOR/REQ 按证据记录，T-7 映射落库、回滚 6/6、R4-2 口径改 635；用户/自然人补签待，不写「W4 收口」。见 [W4 报告](ref1-w4-report.md)、[回滚演练](ref1-w4-rollback.md)、[W4 REV](../reviews/2026-12-05-ref1-w4-rev.md)。
- 2026-12-05：W5 REVIEW 复核：E5-6 机械判据通过（巨函数 891→106 / 660→27、`Emitter` 12/14、`LowerSession` 6、`g_lir_out` 0、types 282、直读 2,261/3,000；J-7 3/3、LIR 87/0、check-all 10 道）；**「P4 交付」不签**——R5-4 未做且属 D-040 D4.1/D4.2 的 P4 范围、HEAD 无 D-047，T-7 的 R5-2/R5-3 `baseline` 为旧链（映射 3/3 待 J-12 接受），E5-6 `--all` 字面红，VERIFY/EDITOR/REQ/ARCH 与回滚未齐。只写「P4 部分交付」。见 [W5 报告](ref1-w5-report.md)、[W5 REV](../reviews/2026-12-05-ref1-w5-rev.md)、[T-7 映射](ref1-w5-t7-baseline-map.tsv)。
- 2026-12-06：W6 继续（worktree `wt-ref1w6b`，基线 `15b14d33d`）：R6-2a（`load_unit` 448→171、`br_options` 367→122）、R6-2b（`Module` 50→12 方法）、R6-DOD（`->sup->` 2,261→0，`CallSite` 容量 2048→4096）、`emit_impls` 532→193 交付；**G1 交付仍未达成**（19 模块/1 cycle、284 类型、49 项类型超限、21 个函数 >250；R6-2c 的 build 依赖收口、14 目录迁移、108 类型与 module cycle 未做）。版本仍 1.3.1，不写「收口」，见 [W6 报告](ref1-w6-report.md)。
- 2026-12-05：W5 整改轮：**W5「P4 交付」（记录式）**——[D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) 把 R5-4 后移 W6 的 R6-4a（R6-4 前结清），W5 的 R5-4 豁免；T-7 映射由 J-12 接受（父子 3/3、红树 3/3 rc=1）；E5-6 口径按「本波触及对象」，`--all` 字面余 25 个存量归 W6（基线 29 − W5 结清 4）；单批回滚 3/3（[回滚演练](ref1-w5-rollback.md)）；VERIFY/EDITOR/REQ 按证据记录。不写「W5 收口」，用户/自然人补签待。
- 2026-12-04：W0 五项治理物落盘；本工作流只记录 W0 已收口（2026-12-04），W0 签收（EDITOR/REQ/VERIFY；REVIEW 已于 2026-12-04 签）与
  V-1 deviation 签字仍待补。
- 2026-12-06：W6 继续（worktree `wt-ref1w6c`，基线 `f95d90c32`）：R6-types 类型口径审计——`kind=row` 按 `types.tsv` 豁免、`--limits` 只约束 value/session/host，超限 49→13；**108 与 284 的口径冲突落 [D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md)（proposed，REQ/EDITOR 待裁定）**。R6-cycle 断环：`Verifier` 按 TIR/LIR checkpoint 拆为 `backend/verify/Verifier.h.ct`（tir）与 `backend/lir/LirExpect.type.ct`（lir），8 条环 pin 撤除，`--check --recursive` **1→0 cycle**（109 单元）；D-049 proposed。**G1 交付仍未达成**（`--tree` 红：19 个 module.toml / 旧目录仍在；284 类型；13 项类型超限；21 个函数 >250；R6-2c 与 14 目录迁移未做）。版本仍 1.3.1，不写「收口」，见 [W6c 报告](ref1-w6c-report.md)。
- 2026-12-06：W6d（worktree `wt-ref1w6d`，基线 `cc48bdff5`）：[D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) 与
  [D-049](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-049.md) 记录式签收。D-048 REQ 裁定选 **B**：①`.ct` 单元数 108–109；
  ②`types.tsv` 284 行如实钉（只降不升棘轮），108 不再当作声明行数；EDITOR 确认 `kind=row`
  字段与方法一并豁免、`rows` 仍受 `--types` 校验。D-049 EDITOR/REQ 确认按 checkpoint 拆分
  （`Verifier`→tir、`LirExpect`→lir）不改变 14 模块集合。**G1 交付仍未达成**；版本仍 1.3.1。
- 2026-12-06：W6d（worktree `wt-ref1w6d`，基线 `cc48bdff5`）：[D-048](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-048.md) 选 **B**
  （108 为 `.ct` 单元数、`types.tsv` 284 如实钉）与 [D-049](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-049.md) 记录式签收；
  **19 份 module.toml / 4 个旧阶段目录物理迁移为 14 个模块目录**（108 `.h.ct` + `main.ct`，93 条
  namespace、1,148 条旧 import/限定引用重写，`--tree` 绿）；`pkg_index_refresh` 450→≤250。
  **G1 交付仍未达成**：R6-2c 未开工、函数 >250 余 20 个、13 条类型超限未拆；版本仍 1.3.1，
  见 [W6d 报告](ref1-w6d-report.md)。
- 2026-12-06：W6e（worktree `wt-ref1w6e`，基线 `00a62ebc0`）：R6-fn 第一批——11 个
  >250 函数逐函数红→绿降到 ≤250（`pp_qual`/`pp_call`/`template_expand`/`parse_foreach`/
  `top_decl`/`tb_stmt`/`lw_stmt_decl`/`parse_decl_node`/`parse_match`/`parse_match_expr`/
  `tc_maybe_box`）；check-all 10 道、check-ast 1845、seed 两轮、goldens 25/25·4/4、
  pkg 165、security 10、sanitizer 711、REF-1 129、J-7 3/3、docs 全绿。**G1 交付仍未达成**：
  R6-2c 未开工（build deps 仍 11；`Module` 6,581 行对 10 个其它模块均有活引用）、函数
  >250 余 9 个、13 条类型超限未拆、反向 import 未处理；版本仍 1.3.1，见
  [W6e 报告](ref1-w6e-report.md)。
- 2026-12-06：W6f（worktree `wt-ref1w6f`，基线 `18eef2940`）：R6-fn 收口——余下 9 个
  >250 函数逐函数红→绿降到 ≤250，`fn_size --all --max 250` 全树 **0** 个超限
  （2,086 函数）；`test/ref1` 21 passed（新增 9 条 T-7 夹具）、seed 重新生成并两轮逐字节。
  **G1 交付仍未达成**：13 条类型超限 / 8 类型未拆、反向 import（grammar→semantics 55、
  lir/tir→grammar 2）未处理、R6-2c 未开工（build deps 仍 11，独立方案见
  [R6-2c 立项方案](ref1-r6-2c-project.md)）；版本仍 1.3.1，见 [W6f 报告](ref1-w6f-report.md)。
- 2026-12-06：W6g（worktree `wt-ref1w6g`，基线 `f69d112ef`）：**D-050**（REQ/EDITOR
  记录式）把 E5-7 类型门禁改为「真实清单 + 无空壳 + 行为类型 ≤12/12」，撤掉 108 与
  284 只降不升两个总数硬门（108 只留作 `.ct` 单元容量口径）；**R6-types** 把 13 条/
  8 类型（TokenStream/Lexer/Emitter/Memory/Expr/Stmt/Parser/ParseSupport）拆到
  `--limits --fields 12 --methods 12` 零违规，`types.tsv` 284→301（新增记录全部有真实
  消费者）；**R6-revdep（部分）** 把 trait-slot/overload 拼写下沉到
  `semantics/TraitSlot.type.ct`，`lir/tir → grammar` 2→0，`grammar → semantics` 55 条
  仍是独立债；**R6-2c 未开工**，`build` deps 仍 11，无假依赖。门禁：check-all 10 道、
  check-ast 1845/0/6、seed 两轮（107 .c + 109 .h）、goldens 25/25·4/4、pkg 165、
  security 10、sanitizer 711、REF-1 141、J-7 3/3、docs 全绿。**G1 交付仍未达成**；
  版本仍 1.3.1，见 [W6g 报告](ref1-w6g-report.md)。
- 2026-12-06：W7（worktree `wt-ref1w6h`，基线 `15e8f1926`）：**R6-revdep**
  把 `grammar → semantics` 从“未登记的 55 条”变成“可复核的 31 条”：删 19 条死
  import、把 5 个单元的 `type_key_text` 改走 `symbols::type_key_text_low`（其中 4
  个删掉 `TypeCheck` import，`Parser` 因 `ct_parse_bind` 的 cast 保留）、删
  `ExprBinding` 多余的 `TypeCheck`；净减 24 条（五类 55→31，含 `TraitSlot` 的
  总数 56→32）。新增 `tools/ref1-revdep-whitelist.tsv` +
  `tools/layering_check.py` 的白名单/stale 判定 + `test/ref1/check_revdep.py`
  夹具；`grammar → semantics` 进入 `FORBIDDEN`，新反向 import 与 stale 行都红。
  [D-051](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-051.md)（proposed）记录 31 条为“显式承认、只降不升”的债，
  拆除计划 R6-revdep-2（`mem_path` 纯数据入口）与 R6-invert-checker。**R6-2c 未开工**：
  `build` deps 仍 11，`Module.h.ct` 6,581 行对 7 个非目标模块有 1,024 处限定引用，
  不改 deps 造假。**E5-7 反向 import 项仍红，G1 交付仍未达成**；版本仍 1.3.1，
  见 [W7 报告](ref1-w7-report.md)。
- 2026-12-06：W8（worktree `wt-ref1w6i`，基线 `fa7fa95c5`）：**R6-revdep-2 归零**——
  `grammar -> semantics` 的 31 条反向 import 全部拆除（`check_revdep --expect 0
  --no-whitelist` observed=0，白名单清空）：unit path 改为 `ps_path()` 纯数据
  （491 处 `mem_path` 归零），解析期语义调用改走 grammar 自有的 `ct_PsSem`
  函数指针入口，由 `semantics/ParseEntry.h.ct` 绑定、`main.ct` 注入；`chk_*`
  判定面随实现归到 `grammar/TypeChk.type.ct`，`TraitSlot` 的 4 处调用走入口。
  `types.tsv` 301→308。**R6-2c 未开工**：`build` deps 仍 11，`Module.h.ct`
  6,584 行、954 处非目标模块引用；不改 deps 造假。E5-7 机械判据（模块/无环/
  类型清单/≤12/12/函数 ≤250/四类直读 0/无反向 import）全绿，但
  **G1 交付仍不成立**（R6-2c 未做）；版本仍 1.3.1，见
  [W8 报告](ref1-w8-report.md)。
- 2026-12-06：W6/G1 独立复核（REV/REVIEW/EDITOR 记录式，HEAD `3f7fbe48b`）：
  E5-7 六项 + 反向 import 归零全部复跑为绿（`types.tsv` 308、2,125 函数 ≤250、
  四类直读 0、`check_revdep --no-whitelist` 0/0/0/0）；check-all 10 道、
  seed 108 `.c` + 110 `.h` 两轮、goldens 25/25·4/4、REF-1 142/0、J-7 3/3、
  docs/g1/g6/g8 全绿。**「G1 交付」（记录式）按 D-040 D2 四项成立**；
  **R6-2c 不属 G1 必要条件，转 P5 后续独立立项；R6-2c 未做，P5 交付不签。**
  （上条 W8 的「G1 仍不成立」是按 R6-2c 口径的自述；本条按 D-040 D2 纠正。）
  [D-051](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-051.md) 改 accepted（记录式），白名单机制保留为空表守卫。
  `--exports`/`--two-instance` 不在 E5-7 命令列，登记为 G1 后债。版本仍
  1.3.1，不 bump/tag/push；用户/自然人补签待。见
  [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)。
- 2026-12-06：R6-2c **S1 交付**（worktree `wt-r6s1`，基线 `f6c3c331f`，版本 `1.3.2`）：
  parse 会话移入 `grammar/ParseUnit.h.ct`（内部持 Lexer/Parser/ParseSupport/
  Symbols/Arena，`parse_unit(path, opts, out_program)` 只回 `Program` 纯数据），
  `build/ParseBoundary.h.ct` 是唯一适配层；`Module.h.ct` 6,789 → 6,380 行，
  `lex::` 107→0、`grammar::` 58→0、`symbols::` 315→226。红 `f99062763` →
  实现 `34080d786`。check-all 10 道、check-ast 1845、seed 两轮（110 `.c` +
  112 `.h`）、goldens 25/25·4/4、pkg 165、security 10、sanitizer 711、
  REF-1 143/0、J-7 3/3、docs 绿。S2–S6 未开工，**R6-2c 未收口**；
  deps 仍 11，无假依赖。见 [S1 记录](ref1-r6-2c-project.md#5-s1-交付记录2026-12-06)。
- 2026-12-06：R6-2c **S2 交付**（worktree `wt-r6s2`，基线 `aa85098b5`，版本 `1.3.2`）：
  语义会话边移入 `semantics/CheckEntry.type.ct`（内部持 TypeCheck/Memory，纯数据
  入口 + `ct_check_entry_reset(opts) -> ct_CheckPoint` 检查点），
  `build/CheckBoundary.type.ct` 是唯一适配层；`Module.h.ct` 6,396 → 6,398 行，
  `semantics::` 19→0、`TypeCheck`/`Memory` 各 3→0、`ty`/`mem` 两字段删除，
  `ModuleBoundary` 两条死 semantics import 清零。红 `c9cf3fbd6` → 实现
  `b10d3df0b`。check-all 10 道、check-ast 1845、seed 两轮（112 `.c` + 114 `.h`）、
  goldens 25/25·4/4、pkg 166、security 10、sanitizer 711、
  J-7 3/3、check-semantics 24、REF-1 144/0、docs 绿。S3–S6 未开工，**R6-2c 未收口**；
  deps 仍 11，无假依赖。见 [S2 记录](ref1-r6-2c-project.md#6-s2-交付记录2026-12-06)。
- 2026-12-06：R6-2c **S3 交付**（worktree `wt-r6s3`，基线 `489b336b8`，版本 `1.3.2`）：
  shell/map/model 规划与发射边移入 `emit/EmitEntry.h.ct`（计划上下文 +
  约 1,814 行规划体 + `ct_emit_entry_*` 发射面），`build/EmitBoundary.type.ct`
  是唯一适配层；`Module.h.ct` 6,398 → 4,580 行，`emit::` 47→0、`Emitter` 0、
  `symbols::` 233→81 次（226→77 行），`lir::` 80→19 行（S4 再归零）。
  红 `b8316cb42` → 实现 `679bc23e7`。check-all 10 道、check-ast 1845、
  seed 两轮（114 `.c` + 116 `.h`）、goldens 25/25·4/4、pkg 166、security 10、
  sanitizer 711、REF-1 145/0、J-7 3/3、IR 87、check-semantics 24、docs 绿。
  S4–S6 未开工，**R6-2c 未收口**；deps 仍 11，无假依赖。
  见 [S3 记录](ref1-r6-2c-project.md#7-s3-交付记录2026-12-06)。
- 2026-12-06：R6-2c **S4 交付**（worktree `wt-r6s3`，基线 `679bc23e7`，版本 `1.3.2`）：
  lower 会话边移入 `lir/LowerEntry.type.ct`（lower 开关 / 单单元 build+verify /
  LModule plan 元数据），`build/LowerBoundary.type.ct` 是唯一适配层；
  `Module.h.ct` 4,580 → 4,578 行，`lir::` 20→0（19 行直连 → 16 次边界调用）。
  红 `da2f6f60b` → 实现 `562449f17`。check-all 10 道、check-ast 1845、
  seed 两轮（116 `.c` + 118 `.h`）、goldens 25/25·4/4、pkg 166、security 10、
  sanitizer 711、REF-1 145/0、J-7 3/3、IR 87、check-semantics 24、docs 绿。
  S5–S6 未开工，**R6-2c 未收口**；deps 仍 11，无假依赖。
  见 [S4 记录](ref1-r6-2c-project.md#8-s4-交付记录2026-12-06)。
- 2026-12-07：R6-2c **S1–S6 收口**（worktree `wt-ref1done`，分支 `issue/ref1done`，
  复核 HEAD `e00b8ba3f`，版本 `1.3.2`）：`build/module.toml` deps 11→4
  （`program/semantics/emit/lir`），`build/Module.h.ct` 去 ast/source/diag/symbols/
  lex/grammar/tir 直连，`ParseBoundary` 迁入 `semantics`；S1–S6 红/绿父子 6/6、
  红树 6/6 rc=1；seed 120 `.c` + 122 `.h` 两轮、check-all 10 道、REF-1 150/0、
  IR 87/0、J-7 3/3、docs/g0/g1/g6/g8/g9 绿。**R6-2c 完成；REF-1 只写
  「G1 交付 + R6-2c 完成」，不写「重构完成」、不签「P5 交付」、不声称收口**；
  `--exports`/`--two-instance`、叶子方法计数、单元/代码行/单单元参考数如实登记为
  未纳入/未过项。版本仍 1.3.2，不 bump/tag/push。见
  [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)。
- 2026-12-07：**REF-1 完成（带登记例外，用户选 A）**（worktree `wt-ref2plan`，分支
  `issue/ref2plan`，完成时 HEAD `c4918eecc`，版本 `1.3.3`）：G1 交付（2026-12-06）+
  R6-2c 完成 + R6-2d 完成已记录；[D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 把 `Symbols` 生成头
  外部函数签为 **112 只降不升**（Lexer 6 / Arena 5 已达标；10 归 REF-2），
  [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) 把 `--two-instance` 的完成证据限定为 **25 行类型夹具**
  （真 `*_new` 双实例归 REF-2 W10）。**W9–W12 与 E5-8 移出 REF-1**，归
  [REF-2 / v1.3.4 计划](ref2-v134-plan.md)；REF-1 只写「完成（带登记例外）」，
  **不写「全量 DoD 全绿」/「重构完成」**。版本 1.3.3 不变，不 bump/tag/push。
  证据：`--externals` Lexer 6 / Arena 5 / Symbols 112（登记例外）；`--opaque` 6/1/9；
  `--two-instance` 25/25；`test/ref1/run.sh` 154/1（唯一红为 D-052 例外）；
  check-docs/g0/g1/g6/g8 绿。
- 2026-12-07：**REF-2 W12 收口**（worktree `wt-r2w12`，分支 `issue/r2w12`，版本 **1.3.4**）：
  D-052 例外移除（`Symbols` 10、baseline 10、cap+只降不升）；D-053 真双实例按 30 行 /
  6 个 `symbols_new` 构造夹具判定；`--externals` 6/5/10、`--two-instance` 30、
  `--opaque` 6/1/0、`--types` 333、`--tree` 14、`--check --recursive` 0 cycle、
  `--limits 12/12`、`direct_read 0`、`fn_size --all --max 250` 0 违规。
  **REF-1 的两条登记例外已清偿**；REF-1 仍按完成时的「带登记例外」记录，
  不改写历史。全量门禁与 DoD 证据见 [REF-2 W12 报告](ref2-w12-report.md)。
- 冻结：任务清单（§2）与退出判据（§3）开卡即冻结；任一改动按 6.6 T-6 走变更，不得中途放宽。
