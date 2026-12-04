---
phase-id: v1-PH-5
version-minor: 5
---

# v1-PH-5 — REF-1：selfhost 重构 W0–W6（计划收口 v1.5.0）

> **状态：W0 已收口（2026-12-04）**（2026-12-04 开卡；W0 五项治理物已落，REVIEW、VERIFY、EDITOR、REQ 已于 2026-12-04 签收；
> **W1「P0 交付」已达成（2026-12-05）**，本卡不产生任何源码/版本移动）。
> **当前版本仍 `1.3.1`**；W6 收口才到 `1.5.0`，且需先签 §5 的 V-1 deviation。
> **性质**：REF-1 的施工 phase（方案 P0–P5 的波门），不是新语言特性批；不改用户语法、C ABI、诊断码。
> **Owner**：REQ（phase 口径/版本）· ARCH（方案/ADR/边界）· DEV（实现）· VERIFY（红证/验收）·
> EDITOR（范围/证据）· REV（golden/终局复核）。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 编号 | `v1-PH-5`（`MINOR = 5` ↔ `v1.5.0`；`1.4.0` 空位见 §5） |
| 目标 | 按 [REF-1 方案](../../planning/selfhost-refactor-plan.md) 完成 14 个一级模块、108 个类型节点、叶子不透明、颗粒度棘轮与四类直读归零；W6 判「G1 交付」 |
| 范围 | W0 治理 → W1 P0 → W2 P1 → W3 P2 → W4 P3 → W5 P4 → W6 P5；对应方案 P0–P5 |
| 非目标 | 不新增用户语法/语言特性；不改 `--lib` 契约面；不做完整 IR/优化器；不重开 SH-134；不做宿主不透明化；本阶段不设文件大小门禁 |
| 交付物 | 14 模块与 `module.toml`、`types.tsv`（108）、`source/lex/ast` 四类型与三入口、`semantics` 独立、`Symbols` 拆分、`emit`/`lir` 归位、`build`/`cli` 收口、三套 J-1 脚本、J-5/J-7 证据、全量 DoD 报告 |
| 任务清单 | §2（S0–S6 波门；波内任务见[路线 §3](../../planning/selfhost-refactor-roadmap.md)） |
| 退出判据 | E5-1…E5-7（§3） |
| version-minor | 5 |
| 已知风险 | R5-1…R5-5（§7） |

## 1 入口

| 闸 | 内容 | 现状 |
| --- | --- | --- |
| 前置版本 | `v1.3.1` 已发布（tag → `2d444630f`）；`v1-PH-3` 已收口 | 已满足 |
| 决策 | [D-040](../../decisions/D-040.md)（D1–D4 + G1 澄清）已 accepted | 已满足 |
| 治理物 | [J-1 spec](../../planning/ref1-j1-spec.md) · [J-8/J-11/J-12](../../planning/ref1-governance.md) · 卡/账本/roadmap | 已落，签收待补 |
| 编号 | 账本 `v1-PH-5` / `v1.5.0`；`v1-PH-4` 冻结不复用 | 已落 |
| 版本缺口 | `1.4.0` 空位 + V-1 待签 deviation | **未签**（不阻塞 W1，阻塞 W6 收口） |
| 回退 | 一模块/一函数一提交；`git revert` 单批回滚；不重钉 seed（发版时统一重钉） | 设计 |

## 2 任务（波门）

> S0–S6 是**波门**（该波的收口与证据），不是整波实现；波内实现按[路线 §3](../../planning/selfhost-refactor-roadmap.md)
> 的 `R<wave>-*` 逐项切分，一项一交付、一验收、一提交、可单独回滚。路线 §3 的逐行 `effort` 尚未补齐，
> W1 开工前由 REQ 补列；未补不得开工。

| 任务 | 波 | 交付 | 验收（摘要） | 体力 | no-test / 红证 |
| --- | --- | --- | --- | --- | --- |
| S0 | W0 | 五份治理物（D-040 / J-1 / J-8 / J-11 / J-12）+ 卡 + 账本行 + roadmap 行 | 文档存在、`g1` 识别、`check-docs` 绿；J-12 W0 行签齐 | S | `no-test: 纯文档治理，无可执行行为（T-7 例外，需 EDITOR/REVIEW 签）` |
| S1 | W1 P0 | `program` 抽出；`emit` 去 `frontend::module`；`module.toml` + 递归 `module_check`；`fn_size` 前缀/直读脚本 | 方案 §4 P0 的 6 条命令；E5-2 | M | 已交付（2026-12-05；D-041/D-042/D-043） |
| S2 | W2 P1 | `SourceFile`/`Span`/`Pos`/`LineIndex`、`TokenStream`、`NodeRef`；`Lexer`/`Arena` 对外面 | J-5 三件；直读 ≤8,400；E5-3 | M | 红证按 R2-* |
| S3 | W3 P2 | `Expr`/`Parser`/`Stmt` 拆分；`semantics` 独立；`chk_*`/`Memory` 拔出 | J-7 三件；直读 ≤7,000；E5-4 | M | 红证按 R3-* |
| S4 | W4 P3 | `Symbols`/`TBuilder`/`TModule` 拆分；`Diag` 会话化；调用形落位 | 直读 ≤5,500；`check-seed` 两轮；E5-5 | M | 红证按 R4-* |
| S5 | W5 P4 | `lw_expr_body`/`em_expr_mcall` 拆分；`Emitter`/`Lower` 拆分；`g_lir_out` 归零 | 直读 ≤3,000；goldens；E5-6 | M | 红证按 R5-* |
| S6 | W6 P5 | `Driver::run` 拆分；`build` 只做编排；全量 DoD；G1 判定 | 直读 = 0；类型 ≤12/12；函数 ≤250；E5-7 | M | 红证按 R6-* |

## 3 退出判据

| ID | 断言 | 验收命令/证据 |
| --- | --- | --- |
| E5-1 | W0 治理齐备：D1–D4 + G1 澄清签收；J-1/J-4/J-8/J-11/J-12 在案；卡与账本行可被门禁识别 | `tools/check.sh g1`；`python3 test/docs/check-docs.py`；五份文档存在；J-12 W0 行签齐 |
| E5-2 | W1「P0 交付」：`emit` 对 `frontend::module` import = 0；`program` 抽出；递归 `module_check` 绿（D-043 的 pinned baseline）；本波类型 ≤40 字段、`Module` 方法 ≤50 | 方案 §4 P0 六条命令；`layering_check.py --reverse-deps`；`module_check.py --check --recursive --baseline` |
| E5-3 | W2「P1 交付」：四类型 + 三入口落位；`Lexer`/`Arena` 不透明；J-5 三件齐；本波函数 ≤500、类型 ≤30 | `direct_read_check.py --check --max 8400`；J-5 探针；`module_check.py --opaque --leaves Lexer,Arena` |
| E5-4 | W3「P2 交付」：`Expr`/`Parser`/`Stmt` 拆分；`semantics` 不 import emit/LIR；J-7 三组绿；类型 ≤20/25、函数 ≤400 | J-7 三件套；`grep -rn 'import backend::emit\|import backend::lir' selfhost/ct-ast/semantics` = 0；`--max 7000` |
| E5-5 | W4「P3 交付」：`Symbols` ≤15 字段且对外 ≤10 方法；`TBuilder`/`TModule` ≤15 字段；本波函数 ≤300 | `module_check.py --opaque --leaves Symbols`；`--max 5500`；`check-seed` 两轮 |
| E5-6 | W5「P4 交付」：`g_lir_out` = 0；`Emitter`/`Lower` ≤12 字段；三个巨函数 ≤250；本波类型 ≤12/15 | `grep -rn 'g_lir_out' selfhost/ct-ast \| wc -l` = 0；`fn_size.py --all --max 250`；`--max 3000` |
| E5-7 | W6「P5 交付 + G1 交付」：全量 DoD 绿；14 模块/108 类型；类型 ≤12/12；函数 ≤250；直读 = 0；命名只写「G1 交付」 | `module_check.py --check --recursive` + `--types --expect 108`；`direct_read_check.py --check --expect 0`；`check-all.sh`；`check-seed.sh` 两轮 |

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

## 4 W0 五项状态（2026-12-04）

| 项 | 交付物 | 状态 |
| --- | --- | --- |
| R0-1 | [D-040](../../decisions/D-040.md)（D1–D4，盖用户 2026-12-04 批准事实） | ✅ 已落；EDITOR 落盘待签 |
| R0-2 | [ref1-j1-spec](../../planning/ref1-j1-spec.md)（三脚本规格 + J-4 迁移面） | ✅ 已落；VERIFY 复算待签 |
| R0-3 | [ref1-governance](../../planning/ref1-governance.md)（J-8 / J-11 / J-12） | ✅ 已落；EDITOR 签收待补 |
| R0-4 | 本卡 + 账本行 + roadmap 行（W0 已收口（2026-12-04）） | ✅ 已落；REQ 已签收 |
| R0-5 | G1 判定点澄清（§6，与 D-040 §3 同文） | ✅ 已落；EDITOR 签字待补 |

> W0 已收口，W1「P0 交付」已达成；本卡不声称任何 wave 收口，也不声称 G1/重构完成。

## 5 版本窗口：1.4.0 空位与待签 deviation

- **现状**：`v1-PH-4` 已冻结，其范围全部并入 `v1-PH-3` 第二阶段（patch `v1.3.1`）；`1.4.0` 不会发布。
- **编号**：PN-3/PN-7 允许空号；本卡取 `n=5`（不复用、不回填 `v1-PH-4`），收口版本 `v1.5.0`
  （PN-2：`MINOR == n`）。
- **Gap（V-1）**：V-1 要求「MINOR 相对上一 phase **恰好 +1**」；上一交付版本是 `v1.3.1`（MINOR=3），
  本卡收口 `v1.5.0`（MINOR=5）在**发布序列**上是 +2（跳过 `1.4.0`）。PN-2 的卡片侧仍要求 `MINOR=5`。
- **待签 deviation（未生效，不得据以收口）**：

      deviation: ref1-skip-1.4.0
        日期: 2026-12-04（草案，待用户签字）
        条款: §6.7 V-1
        现状: v1-PH-4 冻结且 1.4.0 不发布；v1-PH-5 → v1.5.0，发布序列 1.3.1 → 1.5.0。
        理由: v1-PH-4 的全部范围已并入 v1.3.1；回填 1.4.0 会伪造版本或复用已冻结的 phase 号（PN-3/PN-7）。
        收敛: 1.4.0 记为历史空位（不补发）；从 v1-PH-5 起 MINOR = n；W6 在 CHANGELOG / version-log
              记「1.4.0 未发布（v1-PH-4 冻结）」。
        签字: 待用户签字（未签前不生效）

- **未签后果**：W6 不得 bump `1.5.0`、不得宣告 phase 收口；W0/W1 不受影响（V-1 只在版本移动时判）。
  签字后由 REQ 把本块登记到 `AGENTS.md` §0.3 并删去“待签”。

## 6 G1 判定点澄清（R0-5）

- **判定时点：P5 末（W6 收口前）**。G1 = 14 个一级模块目录全部落位 + 每个模块 `module.toml` +
  无反向 import + 旧目录消失；不是 P0/P1 就宣告。
- **G1 只能写「G1 交付」**。判定通过前不得写「G1 完成/验收通过/重构完成」；P0–P4 只能写
  「P0 交付」…「P4 交付」。
- **「重构完成」更严格**：方案 §2 全部门禁绿 + 14 模块 + 108 类型 + 直读 = 0 + 类型 ≤12/12 +
  函数 ≤250 才可使用；G1 交付 ≠ 重构完成。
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
- 不把 P2 扩散到 emit/LIR；不把 G2 31 写成承诺（D-040 D2/D4）。
- 不用空壳模块、转发层或 `// TODO` 换位置；不为收口放宽阈值。
- 不在版本 dev 未签时 bump `1.5.0`；W1「P0 交付」已达成。

## 9 开卡与冻结记录

- 2026-12-04：`v1.3.1` 发布后按所有者“按你的意见来”开卡；REF-1 由工作代号收进 phase，
  编号 `v1-PH-5`（`v1-PH-4` 冻结、不复用），`version-minor: 5`，计划收口 `v1.5.0`。
- 2026-12-04：W0 五项治理物落盘；本卡只记录 W0 已收口（2026-12-04），W0 签收（EDITOR/REQ/VERIFY；REVIEW 已于 2026-12-04 签）与
  V-1 deviation 签字仍待补。
- 冻结：任务清单（§2）与退出判据（§3）开卡即冻结；任一改动按 6.6 T-6 走变更，不得中途放宽。
