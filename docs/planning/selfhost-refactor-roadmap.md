# selfhost 重构路线与任务排期（REF-1）

| 项 | 值 |
| --- | --- |
| 席位 | REQ（路线与排期；不替代方案，不改方案 D1–D4） |
| 性质 | 施工路线；把方案 P0–P5 拆成可排期、可签收的任务 |
| 前置 | `v1.3.1` 已发布（tag `v1.3.1` → `2d444630f`，[v1-PH-3 卡](../phases/v1-PH-3/card.md) 已收口）；REF-1 的 W0 治理项仍未做 |
| 依据 | [统一方案](selfhost-refactor-plan.md) · [判决书](../../battle/selfhost-refactor-1/verdict.md) · [证据集](../../battle/selfhost-refactor-1/verify.json) · [模块切分](../design/2026-12-04-selfhost-module-map.md) · [颗粒度](../design/2026-12-04-selfhost-module-granularity.md) · [代码评审](../reviews/2026-12-04-selfhost-oo-review.md) |
| 所有者决定 | **文件大小本阶段不设门禁**（2026-12-04：改造完成后再评估）；本阶段只锁类型、函数、方法体的颗粒度 |
| 不占位 | 不占版本位、不占 phase 号；phase 卡编号由 REQ 在开卡时分配 |

## 0 一句话

**先拆后搬**：每个 wave 先把该波所属的巨型类型与巨型函数拆到本波上限，再迁移；不允许把 70 字段的类型、910 行的函数整体搬进新模块。颗粒度是主线，不是收尾。

## 1 路线图

| Wave | 对应 | 主题 | 关键交付 | 退出判据 | 依赖 |
| --- | --- | --- | --- | --- | --- |
| W0 | 治理 | 预算与判据签收、卡面对账、REF-1 开卡 | D1–D4 + G1 澄清签收；J-1/J-4/J-8/J-11/J-12 在案 | 五份治理物齐备 | `v1.3.1` 已发布 |
| W1 | P0 | 程序模型与门禁基础设施 | `program` 抽出（不含 `Boundary`，见 D-041）；`emit` 不再 import `frontend::module`；`module.toml`；递归 `module_check` | 「P0 交付」；本波类型 ≤40 字段 | W0 |
| W2 | P1 | 基础类型与叶子入口 | `SourceFile`/`Span`/`Pos`/`LineIndex`、`TokenStream`、`NodeRef`；`Lexer`/`Arena` 不透明 | 「P1 交付」；J-5 三件；本波函数 ≤500 | W1 |
| W3 | P2 | 语义边界 + **巨型类型拆分主战场** | `Expr`/`Parser`/`Stmt` 拆分；`semantics` 独立；J-7 三件套 | 「P2 交付」；本波类型 ≤20 字段/≤25 方法；函数 ≤400 | W2 |
| W4 | P3 | 符号、影子 IR、诊断 | `Symbols`/`TBuilder`/`TModule` 拆分；`Diag` 会话化；调用形落位 | 「P3 交付」；本波类型 ≤15 字段；函数 ≤300 | W3 |
| W5 | P4 | LIR / 发射 + **巨型函数拆分主战场** | `lw_expr_body` 910、`em_expr_mcall` 663 拆分；`Emitter` 拆分；`g_lir_out` 归零 | 「P4 交付」；本波类型 ≤12 字段/≤15 方法；函数 ≤250 | W4 |
| W6 | P5 | 构建/CLI/包与收口 | `Driver::run` 868 拆分；`build` 只做编排；全量 DoD | 「G1 交付」（记录式 2026-12-06）；类型 ≤12/12；函数 ≤250；R6-2c 转 P5 后续 | W5 |

> W3 与 W5 是颗粒度的两个主战场：W3 拆类型，W5 拆函数体。W1/W2/W4/W6 不允许把难题往后推。

## 2 颗粒度门禁

### 2.1 三条硬规则

1. **先拆后搬**：迁移任务的前置里必须有一条“拆分完成”；拆分未过，迁移不得开工。
2. **超标不搬**：类型字段/方法数或函数体超过本波上限的，不得进入该波迁移清单；先在原模块拆，再搬。
3. **新增从紧**：本阶段新增行为类型 ≤10 字段、≤12 方法；新增函数 ≤200 行。存量超标类型按所属 wave 拆，不得新增超标类型。

### 2.2 阈值棘轮

| 阶段 | 存量类型字段 | 存量类型方法 | 函数/方法体 | 新增类型 | 新增函数 |
| --- | ---: | ---: | ---: | --- | --- |
| 基线 | 73（`Emitter`） | 97（`Expr`） | 910（`lw_expr_body`） | — | — |
| W1 | ≤40 | ≤50 | ≤600 | ≤10 字段/≤12 方法 | ≤200 |
| W2 | ≤30 | ≤40 | ≤500 | ≤10/≤12 | ≤200 |
| W3 | ≤20 | ≤25 | ≤400 | ≤10/≤12 | ≤200 |
| W4 | ≤15 | ≤20 | ≤300 | ≤10/≤12 | ≤200 |
| W5 | ≤12 | ≤15 | ≤250 | ≤10/≤12 | ≤200 |
| W6 | ≤12 | ≤12 | ≤250 | ≤10/≤12 | ≤200 |

- 行/记录类型（`kind=row`）只受方法数约束，不受 12 字段限制；行为类型（`kind=value|session|host`）两列都受约束。
- 表中阈值是**本波触及对象**的上限；未触及的存量对象只允许不变或下降，不得增长。W6 的 12/12 是对全量存量的终局约束。
- trait 同步收紧：本阶段不新增 >8 方法的 trait；存量 >12 方法的 trait 在所属 wave 拆，终局 ≤12。

### 2.3 必须拆的对象（来自评审实测）

| 对象 | 现状 | 所属 wave | 拆法 | 验收 |
| --- | --- | --- | --- | --- |
| `Expr` | 70 字段 / 97 方法 / 7,106 行 | W3 | 按表达式族拆 8–10 个类型（核心、调用、闭包、字面量、ADT、转换、下标、可选链等） | 每类型 ≤20 字段/≤25 方法；生成 C 对照 |
| `Parser` | 6,231 行 | W3 | 按 parse 阶段拆（声明、语句、表达式、类型拼写、调用形） | 每文件/类型 ≤本波上限；`parse_decl_node` 660 拆到 ≤400 |
| `Stmt` | 3,788 行 | W3 | 按语句类拆（控制流、循环、match、defer、scope） | 每类型 ≤20 字段；行为不改 |
| `Symbols` | 60 字段 / 4,841 行 | W4 | 拆成 `Scope` + 类型/结构/trait/函数表 + 查找入口 | 每类型 ≤15 字段；对外 ≤10 方法 |
| `TBuilder` | 2,827 行 / 20 字段 | W4 | 按 IR 构建阶段拆 | 每类型 ≤15 字段 |
| `Emitter` | 73 字段 / 6,016 行 | W5 | 按 writer 拆（header/body/match/decl/expr） | 每类型 ≤12 字段/≤15 方法 |
| `Lower` | 3,096 行 | W5 | 按降级单元拆 | 每类型 ≤12 字段 |
| `lw_expr_body` | 910 行 | W5 | 按表达式 kind 拆函数 | ≤250 行 |
| `em_expr_mcall` | 663 行 | W5 | 按调用形态拆 | ≤250 行 |
| `Driver::run` | 868 行 | W6 | 拆 `Command` + 子命令 | ≤250 行 |

> 当前存量：9 个类型 ≥40 字段、18 个函数 >400 行、12 个 trait >12 方法。它们是本路线的第一批“必须先拆”的对象，不是收尾项。

## 3 任务排期

### W0 治理（不施工）

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R0-1 | 容量 ADR 签收（D1：`108 × 800`，代码行口径；**终局容量参考，不作本波文件门禁**） | ADR + 签字 | 方案 §14 | EDITOR 签字 | ARCH → EDITOR |
| R0-2 | J-1 脚本规格 + J-4 迁移面重钉 | `module_check`/`direct_read_check`/`fn_size` 规格；1,250/108/35 清单 | R0-1 | 命令可跑、清单可复算 | ARCH / VERIFY |
| R0-3 | J-8 红灯窗口 + J-11 发布矩阵 + J-12 签收表 | 三份表落文档 | R0-1 | EDITOR 签收 | REQ / DEV |
| R0-4 | REF-1 开卡与 phase 编号分配；卡面对账 | phase 卡 + 账本行 | R0-2/R0-3 | 卡可被门禁识别 | REQ |
| R0-5 | G1 判定点澄清（P5 末）追加签收 | 判决附注 | 方案 §3 注 | EDITOR 签字 | EDITOR |

### W1 P0 程序模型与门禁

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R1-1 | **先拆** `Module`（56 字段/6,529 行）为 `Program`/`UnitTable`/`MapTable` 等 | 拆分后的类型 | R0-4 | 每类型 ≤40 字段 | DEV |
| R1-2 | 抽出 `program/`（`Unit`/`MapTable`/`MapBind`/`Call`；`Boundary` 留 `build/`，见 [D-041](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-041.md)） | 新目录与 import 重写 | R1-1 | 目录与类型落位 | DEV |
| R1-3 | `emit` 去 `frontend::module`；反向依赖门禁 | 零反向 import | R1-2 | `grep` = 0；layering 绿 | DEV |
| R1-4 | `module.toml` + `module_check --check --recursive` | 14 份模块声明（先建已有模块） | R1-2 | 递归检查绿 | ARCH / DEV |
| R1-5 | `unit-name-lint` 递归 + `fn_size` 前缀 + `direct_read_check` | 三个门禁脚本 | R0-2 | 脚本可跑、基线在案 | DEV |
| R1-6 | P0 证据、回滚、签收 | P0 报告 | R1-1…R1-5 | 「P0 交付」 | VERIFY / EDITOR |

### W2 P1 基础类型与叶子入口

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R2-1 | **先拆** `Lexer`/`Arena` 内 >500 行函数（如有） | 函数拆分 | R1-6 | 本波函数 ≤500 | DEV |
| R2-2 | `SourceFile`/`Span`/`Pos`/`LineIndex` 落 `source` | 4 个类型 | R2-1 | 198 组位置参数替换 | DEV |
| R2-3 | `TokenStream` 落 `lex` | 会话类型 | R2-1 | `lex->` 直读改入口 | DEV |
| R2-4 | `NodeRef` 落 `ast` | 节点引用类型 | R2-1 | `nodes[` 改入口 | DEV |
| R2-5 | 叶子不透明 + J-5 三件 | `Lexer`/`Arena` 对外面 | R2-2…R2-4 | 生成 C diff + 探针 + 回滚 | DEV / VERIFY |
| R2-6 | P1 证据与签收 | P1 报告 | R2-5 | 「P1 交付」 | VERIFY / EDITOR |

### W3 P2 语义边界与巨型类型拆分

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R3-1 | **先拆** `Expr`（70/97）为 8–10 个类型 | 表达式类型族 | R2-6 | ≤20 字段/≤25 方法 | DEV |
| R3-2 | **先拆** `Parser`（6,231 行）按 parse 阶段 | 解析阶段类型 | R3-1 | 每类型 ≤20 字段；`parse_decl_node` ≤400 | DEV |
| R3-3 | **先拆** `Stmt`（3,788 行）按语句类 | 语句类型族 | R3-1 | ≤20 字段；行为不变 | DEV |
| R3-4 | `semantics` 边界：`Memory`/`OwnershipPlanner`/`chk_*` | 独立检查遍 | R3-1…R3-3 | 61 `chk_*`、591 `mem->` 改入口 | DEV |
| R3-5 | J-7 三件套：345 诊断逐字、`--types`、生成 C 对照 | 基线 + 报告 | R3-4 | 三组同时绿 | VERIFY |
| R3-6 | P2 证据与签收 | P2 报告 | R3-5 | 「P2 交付」 | VERIFY / EDITOR |

### W4 P3 符号、影子 IR、诊断

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R4-1 | **先拆** `Symbols`（60 字段/4,841 行） | `Scope` + 各表 | R3-6 | ≤15 字段；对外 ≤10 方法 | DEV |
| R4-2 | **先拆** `TBuilder`（2,827 行/20 字段）与 `TModule` | IR 构建类型 | R3-6 | ≤15 字段 | DEV |
| R4-3 | `Diag` 会话化 | 诊断会话 | R4-2 | 错误态可双实例 | DEV |
| R4-4 | 调用形/类型拼写落 `grammar` | 3 个类型 | R3-2 | 不改模块归属 | DEV |
| R4-5 | P3 证据与签收 | P3 报告 | R4-1…R4-4 | 「P3 交付」 | VERIFY / EDITOR |

### W5 P4 LIR / 发射与巨型函数拆分

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R5-1 | **先拆** `lw_expr_body` 910、`em_expr_mcall` 663 | 函数拆分 | R4-5 | ≤250 行 | DEV |
| R5-2 | **先拆** `Emitter`（73 字段/6,016 行）与 `Lower` | writer 拆分 | R5-1 | ≤12 字段/≤15 方法 | DEV |
| R5-3 | `lw_pw_*` 打印器归 `emit`；`g_lir_out` 退场 | 打印器归位 | R5-2 | `g_lir_out` = 0 | DEV |
| R5-4 | `OwnershipAnalyzer` 由 emit/LIR 双消费 | 单一份所有权决策 | R5-3 | 重复决策删除（W5 豁免，后移 W6 R6-4a；[D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md)） | DEV |
| R5-5 | P4 证据与签收 | P4 报告 | R5-1/R5-2/R5-3（R5-4 后移 W6，[D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md)） | 「P4 交付」 | VERIFY / EDITOR |

### W6 P5 构建/CLI/包与收口

| ID | 任务 | 产出 | 前置 | 验收 | 席位 |
| --- | --- | --- | --- | --- | --- |
| R6-1 | **先拆** `Driver::run` 868 为 `Command` + 子命令 | 命令类型 | R5-5 | ≤250 行 | DEV |
| R6-2 | `build` 只做编排；`Module` 收口 | 编排层 | R6-1 | 依赖只到 program/semantics/emit/lir；**未做，转 R6-2c 独立立项** | DEV |
| R6-3 | `pkg` 证据化增量（不新增子模块） | 包模块 | R6-1 | co-change <0.4 才增 | DEV |
| R6-4a | **先做** R5-4 后移：`OwnershipAnalyzer` 单 owner（[D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md)） | 统一 return-place 决策 + 两个表示适配器 | R6-3 | D-047 §4 A1–A6；1,477/1,511 与 87 语料不变 | DEV |
| R6-4 | 全量 DoD 复跑与 G1 判定（G1 已由 2026-12-06 REV 按 D-040 D2 判定；P5 交付待 R6-2c） | DoD 报告 | R6-4a/R6-3；R6-2 转 R6-2c 独立立项 | 「G1 交付」；类型 ≤12/12；函数 ≤250 | VERIFY / EDITOR / REQ |
| R6-5 | 文件大小评估（改造后，不作为本阶段门禁） | 评估报告 | R6-4 | 另行裁定 | REQ |
| R6-2d | full DoD 尾项：`--opaque` 方法计数 / ArenaOps 8→5、`--exports` facade 口径、`--two-instance` 与夹具 | 工具 + 14 份 module.toml + 25 份夹具 | R6-2c | 三命令 rc=0；check-all/seed/REF-1/J-7 绿；生成头外部函数与 singleton 双实例债保留 | DEV |

> R6-4a 由 [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) 授权（R5-4 从 W5 后移），**排在 R6-4 之前**：
> R6-4a 未结清，R6-4 不得写「G1 交付」。W6 重排任务不改变该位置约束。

> **W6/G1 判定（2026-12-06，记录式）**：**G1 交付成立**——按
> [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) D2 的四项结构判据（14 目录 + 每模块
> `module.toml` + 无反向 import + 旧目录消失），E5-7 命令列六项与
> `check_revdep --expect 0 --no-whitelist` 全部 rc=0。**R6-2 的 `build` deps 4
> 不属于 G1 必要条件**，是 P5 后续，转 [R6-2c 独立立项](ref1-r6-2c-project.md)；
> R6-2c 未做，因此只签「G1 交付」，不签「P5 交付」、不声称收口。
> `--exports`/`--two-instance` 不在 E5-7 命令列，登记为 G1 后债。路线原把
> R6-2 列为 R6-4 的前置；本判定把 **G1 定义**与 **P5 任务**分开：R6-4 的
> **P5 交付**仍等 R6-2c，**G1 判定**不因 R6-2c 延后。见
> [G1 REV](../reviews/2026-12-06-ref1-g1-rev.md)。

> **R6-2d（2026-12-07，DEV 交付）**：`--opaque` 计 impl + trait 方法
> （`Lexer` 6/6、`Arena` 5/5、`Symbols` 9/10）；`--exports` 读窄 `exports`
> （facade/函数族，≤3，首 facade 方法 ≤10）；`--two-instance` + 25 份夹具。
> **仍不写「重构完成」**：D-045 §4 的生成头外部函数（43/16/202）是 W3 规模
> 调用点迁移债，singleton host 的真双实例构造也未成立；D-040 D1 参考数按 D1.3
> 只记录。见 [R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md)。

### W9–W12（已移出 REF-1，归 REF-2 / v1.3.4；REF-2 已于 2026-12-07 完成）

> 原 G1 后尾波 W9–W12（替代 SH-126 B3 的 ADR、22 个 registry → host/session + 真双实例、
> 74 个角色入口 / 2,014 处调用点迁移、收口）已整体移出 REF-1，由
> [REF-2 / v1.3.4 计划](ref2-v134-plan.md) 承接。本路线不再排期这四波，也不把它们作为
> REF-1 的退出判据；REF-1 的完成口径与登记例外见 [工作流卡](ref1-workstream.md)、
> [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 与 [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)。
>
> **完成（2026-12-07）**：REF-2 W9–W12 全部交付，版本 `1.3.4`（仓库内交付，tag 待用户）。
> `--externals` 6/5/10（cap + 只降不升基线）、`--two-instance` 30 / 6 真构造、
> `--opaque` 6/1/0、`--types` 333、14 模块 / 0 环 / 0 反向 / 直读 0 /
> 类型 ≤12 / 函数 ≤250；D-052/D-053 登记例外已清偿。证据见
> [W12 报告](ref2-w12-report.md)。

## 4 每波退出判据

| Wave | 必须同时成立 |
| --- | --- |
| W0 | D1–D4 + G1 澄清签收；J-1/J-4/J-8/J-11/J-12 在案；REF-1 卡与账本行存在 |
| W1 | `emit` 对 `frontend::module` 的 import = 0；layering 绿；`module_check` 递归绿；本波类型 ≤40 字段 |
| W2 | P1 类型四件 + 三件入口落位；J-5 三件齐；本波函数 ≤500；本波类型 ≤30 字段 |
| W3 | `Expr`/`Parser`/`Stmt` 拆分完成；`semantics` 不 import emit/LIR；J-7 三组绿；本波类型 ≤20 字段/≤25 方法 |
| W4 | `Symbols` ≤15 字段、对外 ≤10 方法；`TBuilder`/`TModule` ≤15 字段；本波函数 ≤300 |
| W5 | `g_lir_out` = 0；`Emitter`/`Lower` ≤12 字段；三个巨函数 ≤250；本波类型 ≤12/≤15 |
| W6 | 全量 DoD 绿；G1 交付；类型 ≤12/12；函数 ≤250；命名按判决 §3 |
| W9–W12 | 已移出 REF-1；REF-2 于 2026-12-07 完成，E6-1…E6-4 全绿（见 [REF-2 计划](ref2-v134-plan.md) §4、[W12 报告](ref2-w12-report.md)） |

> **W5 的 E5-6 口径（2026-12-05）**：`fn_size --all --max 250` 是 §2.2 与 D-040 §4 的
> **W6 终局**；W5 判「本波触及对象」（三个巨函数 + 打印器切片 + 本波类型）。基线
> `ff1d13a2a` 有 29 个 >250，W5 结清 4 个，HEAD 余 25 个清单外存量归 W6——W5 不因该命令
> 字面红而回退，也不宣称全树 250 已达成。R5-4 由 [D-047](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-047.md) 后移
> W6 的 R6-4a（R6-4 前结清），见 §3 W6 表。

> 任一判据未过，不得开下一波；不允许用“下一波顺手补”过波。

## 5 并行与单写者

- W0 的 R0-1…R0-4 可并行；**R0-1 未签收前不开工 W1**。
- 同一 wave 内按目录并行；同一文件同一时刻只有一个写者。
- W3 期间 `Expr.h.ct`、`Parser.h.ct`、`Stmt.h.ct` 冻结其他改动；W5 期间 `EmitExpr.h.ct`、`Lower.h.ct` 冻结。
- W3 与 W5 不与发布窗口并行；J-11 矩阵有冲突时，发布优先。

## 6 证据与度量

每波报告必须附 before/after 两列，至少包含：

| 指标 | 口径 | 本阶段是否门禁 |
| --- | --- | --- |
| 类型最大字段数 / 方法数 | 文本扫描，按 `kind` 排除行类型字段 | **是** |
| 函数/方法体最大行数 | 去注释后按函数切分 | **是** |
| > 本波上限的类型/函数数量 | 同上 | **是** |
| 文件行数（总行/代码行） | `wc -l` / 去注释空行 | **否**（R6-5 评估） |
| 四类直读 | `direct_read_check` 阈值 | **是**，按方案 §5 |

- 文件大小只记录、不判定；R6-5 再决定下一阶段是否入闸。
- 新增类型/函数必须附“为什么不能再拆”的一句话说明；没有说明的，按“还可再拆”处理。

## 7 风险

| 风险 | 触发信号 | 缓解 | 回滚 |
| --- | --- | --- | --- |
| 先搬后拆，巨型类型换个位置继续长 | 迁移提交里出现 >本波上限的类型 | R0-4 把“拆分完成”写进前置；波内红证 | 回滚迁移，先拆再搬 |
| `Expr` 拆分把 97 个方法摊成 8 个 12 方法类型但职责混乱 | 新类型之间高 co-change | 按表达式族拆，不做机械均分；R3-5 用生成 C 对照 | 回退该族，重划边界 |
| 巨函数拆分改变行为 | J-7 或 golden 红 | 先加等价断言再拆；一函数一提交 | 回滚该函数 |
| 单写者冲突 | 两分支同改 `Expr`/`Emitter` | 波内冻结；任务串行 | 丢弃分支重做 |
| 文件大小问题被提前放大 | 有人用 `wc -l` 卡 800 | 本阶段不设文件门禁；只记录 | 按 R6-5 另行裁定 |
| 治理项未签就开工 | W1 提交早于 R0-1 | 门禁检查 R0 签收记录 | 停工补签 |

## 8 不做什么

- 不在本阶段设“文件 <1000 行”或“≤800 行”硬门禁；只在 R6-5 评估。
- 不以 G3（一类型一模块）为目标；不为每个函数建类型。
- 不把“拆类型”做成机械均分；拆完必须能说清每个类型独占的决定。
- 不新增 supertrait、不引入 Visitor、不把 IR 行类型化。
- 不用空壳模块、转发层、`// TODO` 换位置。
- 不在 W3/W5 与发布窗口并行改同一批生成物。

## 9 变更控制

- 方案 D1–D4 未签收时，按 [方案 §14](selfhost-refactor-plan.md) 的“未签收口径”执行。
- 本路线的 wave 增删、阈值上调、拆分对象变更，由 REQ 提提案、EDITOR 签收；不由实现方自行放宽。
- 每波结束时更新本文件的状态列；未过波不得改“已完成”。
