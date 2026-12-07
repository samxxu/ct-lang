# REF-2 · v1.3.4 尾波计划（原 REF-1 W9–W12；维护工作流，不占 phase、不 bump）

| 项 | 值 |
| --- | --- |
| 编号 | `REF-2`（无 phase 号、不占 MINOR） |
| 状态 | **planned（2026-12-07 排期，未开工）** |
| 性质 | REF-1 的续波：完成 D-045 §4 剩余的生成头收窄与真双实例；内部重构，不新增语言特性、不改 C ABI、不改用户可见行为 |
| 目标 | `Symbols` 生成头外部函数 112 → ≤10；22 个全局 registry 归 host/session；74 个角色入口 / 2,014 处调用点迁移；收口后回到全量 DoD |
| 范围 | W9 ADR → W10 registry / 真双实例 → W11 角色入口迁移 → W12 收口 |
| 非目标 | 不新增用户语法/语言特性；不改 `--lib` 契约面；不做宿主不透明化；不重开 SH-134；不新开 phase |
| 交付物 | W9 ADR、host/session 设计与真双实例构造、按表迁移的 74 入口、收口报告与工具口径 |
| 任务清单 | §3（W9–W12） |
| 退出判据 | E6-1…E6-4（§4） |
| 版本 | **`v1.3.4` planned；当前不 bump、不 tag**；收口时取“下一个可用 patch”，若被 issues fix 先用则顺延 |
| 依据 | [D-052](../decisions/D-052.md) · [D-053](../decisions/D-053.md) · [D-045](../decisions/D-045.md) §4 · [D-040](../decisions/D-040.md) D3 · [生成头收窄记录](../reviews/2026-12-07-ref1-opaque-externals.md) · [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) |
| 前身 | [REF-1 卡](ref1-workstream.md) §2.1（W9–W12 与 E5-8 已于 2026-12-07 移出）· [REF-1 路线](selfhost-refactor-roadmap.md) |

> **状态口径**：本文件只排期，不声称 W9–W12 已开工或已完成；`v1.3.4` 不是预留号，
> 不写入任何版本落点。REF-1 的完成口径见 [REF-1 卡](ref1-workstream.md)、
> [D-052](../decisions/D-052.md) 与 [D-053](../decisions/D-053.md)。

## 0 卡片字段（冻结）

| 项 | 值 |
| --- | --- |
| 目标口径 | REF-1 以 D-052/D-053 的登记例外完成；REF-2 承接 D-045 §4 的**未达项**，不是重开 REF-1 |
| 完成口径 | W9–W12 全绿 + E6-1…E6-4 齐才可写「REF-2 完成」；「重构完成」另按 D-040 §3 复核签字 |
| 并行 | issues 修复可随时插入；同一文件同一时刻一个写者；不预留 1.3.3/1.3.4 |
| 回退 | 一表/一 host 一提交；`git revert` 单批回滚；不重钉 seed（发版时统一重钉） |
| 席位 | REQ（排期/版本）· ARCH（ADR/边界）· DEV（实现）· VERIFY（红证/验收）· EDITOR（范围/证据）· REV（终局复核） |

## 1 来源与范围

REF-1 已完成（带登记例外）：G1 交付 + R6-2c 完成 + R6-2d 完成。仍留在 D-045 §4 的两类债：

1. **`Symbols` 生成头外部函数 112 > 10**（[D-052](../decisions/D-052.md) 签为 112 只降不升的例外）。
   112 的组成：74 个 SH-126 B3 角色入口 + 22 个 `ct_*` 全局 registry + 6 个记录方法 +
   10 个表访问器/单例。
2. **singleton host 的真双实例**（[D-053](../decisions/D-053.md) 把 `--two-instance` 的完成证据
   限定为 25 行类型夹具，真 `*_new` 双实例未实现）。

这两项不是 REF-1 的延期失败，而是 REF-1 完成时**已登记**的例外；REF-2 把它们作为
独立尾波处理。REF-1 的 W9–W12 与 E5-8 已整体移出，本文件复用 W9–W12 编号并改归属；
E5-8 在本文件重编为 E6-1…E6-4，REF-1 的 E5-1…E5-7 不变。

## 2 进入条件

| # | 条件 | 判据 |
| --- | --- | --- |
| 1 | REF-1 完成记录已入库（带 D-052/D-053 例外） | [REF-1 卡](ref1-workstream.md) §9 的记录；D-052/D-053 状态 accepted |
| 2 | 基线可复跑 | `HEAD` 的 `--externals` 记录 Lexer 6 / Arena 5 / Symbols 112；`--opaque` 6/1/9；`--two-instance` 25 |
| 3 | W9 先行 | W9 的 ADR accepted 前，W10 不得开工；W10 前，W11 不得开工 |
| 4 | 版本不预留 | `v1.3.4` 只是“下一个可用 patch”的候选；issues fix 可先用 patch 并顺延 |
| 5 | 单写者 | 同一文件同一时刻一个写者；W10/W11 按表/按 host 串行 |

## 3 任务（W9–W12）

> 波内任务按表/host 再切：每项一个交付物、一条 `verify`、一次提交、可单独回退（6.6 T-1…T-6）。
> W9 是纯文档 ADR，按 T-7 写 `no-test:` 并由 EDITOR/REVIEW 签；W10/W11 的行为改动必须先红后绿。

| 波 | 交付 | 验收（摘要） | 体力 | no-test / 红证 |
| --- | --- | --- | --- | --- |
| W9 | 替代 SH-126 B3 的设计 ADR：表句柄/会话取代“每方法一个 `pub` 入口”；冻结回滚边界与 112 基线 | ADR accepted；`sym_layout_check` 新口径；112 基线在案；W10 的 registry 所有权写清 | S | `no-test: 纯文档 ADR，无可执行行为（T-7 例外，需 EDITOR/REVIEW 签）` |
| W10 | 22 个全局 ADT/模板/实例 registry → host/session；`*_new` 真双实例构造 | 两实例可并存且状态不别名；`--two-instance` 升级为构造+独立状态断言；单实例回归不变 | M | 先红：`--two-instance` 只证明同址/两声明；绿：两个独立实例 + 负例（同址/只构造一个红） |
| W11 | 74 个角色入口按表迁移（scope/type/fn/adt/alias…），约 2,014 处调用点 / 43 单元 | 每表红/绿、可单独 revert；`--externals` Symbols 由 112 降到 ≤10（W12 前到 10） | M（按表切 S） | 每表先红（旧入口未迁/计数不降），再绿（调用点清零/计数下降）；不得整批重写 |
| W12 | 6 个记录方法 + 10 个表访问器内部化；工具/夹具/D-045/J-1 收口；全量 DoD | `--externals` 6/5/10；`--two-instance` 真构造；check-all / seed 两轮 / goldens / J-7 / REF-1 / pkg / sanitizer 全绿 | M | 按 W10/W11 的红证继承；收口只贴复跑输出 |

### 3.1 波内切分原则

- **W9 只出设计**：不迁移、不改源码；ADR 未 accepted，W10 停工。
- **W10 按 host 切**：`Symbols` 先做（它持有 22 个 registry 的主要部分），再做其余 host；
  每个 host 一提交，单实例回归与双实例新夹具同批。
- **W11 按表切**：scope/type/fn/adt/alias 各一表，每表先红后绿；调用点迁移与删旧入口
  同一提交，不得先删入口再补调用点。
- **W12 收口**：工具口径（`--externals` cap 10 + 只降不升基线、`--two-instance` 真构造）
  与文档（D-045/J-1/REF-1/REF-2）同批收口；不把“工具改绿”当“行为已迁移”。

## 4 退出判据

| ID | 断言 | 验收命令/证据 |
| --- | --- | --- |
| E6-1 | W9：替代 SH-126 B3 的 ADR accepted；表句柄/会话设计、registry 所有权、回滚边界、112 基线在案 | ADR 文件存在且 `签收:` 非空；`python3 tools/sym_layout_check.py --check` 新口径 rc=0；基线记录 112 |
| E6-2 | W10：22 个 registry 由 host/session 持有；真双实例可并存；单实例回归不变 | 两实例独立状态夹具；`--two-instance` 真构造；单实例 seed/goldens 不变；负例（同址/只构造一个）红 |
| E6-3 | W11：74 个角色入口迁移完成；约 2,014 处调用点清零；`--externals` Symbols ≤10 | 每表红/绿清单；`python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols` 6/5/≤10 |
| E6-4 | W12：6 个记录方法 + 10 个访问器内部化；工具/夹具/D-045/J-1 收口；全量 DoD 绿 | `--externals` 6/5/10；`--two-instance` 真构造；`check-all` 10 道；`check-seed` 两轮；goldens；J-7 3/3；REF-1；pkg；sanitizer |

> **E5-8 的归属**：REF-1 的 E5-8（G1 后尾波全绿）已于 2026-12-07 移出，
> 按上表拆为 E6-1…E6-4；REF-1 的 E5-1…E5-7 不变，D-052/D-053 的例外写进 REF-1 完成记录。
> 任一 E6 未过不得开下一波；不得用“下一波顺手补”过波。

## 5 完成口径与措辞

- 可写：**「W9–W12 交付」**（逐波记录式）、**「REF-2 完成」**（E6-1…E6-4 全绿后）。
- **「重构完成」不预写**：即使 REF-2 全绿，也由 REQ/REVIEW 按 D-040 §3 的
  14 模块 + 真实类型清单 + 直读 0 + 类型 ≤12/12 + 函数 ≤250 + 全量门禁复核后另行签字；
  本计划不把 W12 绿等同「重构完成」。
- 不得写：**「REF-1 未完成」**（REF-1 已带登记例外完成）、
  **「真双实例已实现」**（W10 前）、**「Symbols 已到 10」**（W11 前）。
- REF-2 的登记/收口证据沿用 REF-1 的 T-7 格式：`baseline: <sha>`、命令、原始输出、退出码。

## 6 版本与发布

- **`v1.3.4` planned，不预留、不提前写 CHANGELOG**：CHANGELOG 只记已打 tag 的版本；
  在 W12 收口并打 tag 之前，不新增“未发布”段，避免把计划写成发布事实。
- 当前版本保持 `1.3.3`（HEAD `c4918eecc`）；`CTC_VERSION`、README、`docs/README.md`、
  `AGENTS.md` 与 `docs/history/phase-log.md` 的落点**不动**。
- 收口时按“下一个可用 patch”取号；若期间 issues fix 先用掉 `v1.3.4`，REF-2 顺延到下一个空位。
- 分支推送与 tag 仍按项目规则须用户显式指令；本计划不授权 push/tag。

## 7 风险与回滚

| # | 风险 | 缓解 | 回滚 |
| --- | --- | --- | --- |
| R6-1 | W9 ADR 只画大图，W10 无法落地 | ADR 必须写 registry 所有权、入口表、回滚边界与 112 基线 | `git revert` ADR 提交；W10 不开工 |
| R6-2 | W10 把全局 registry 换成第二个全局单例 | 双实例夹具断言独立状态/不别名；负例覆盖同址 | 回退该 host，保留单实例 |
| R6-3 | W11 改名藏边或整批重写 | 每表红/绿、一表一提交；`--externals` 计数只降不升 | 回退该表，按旧入口恢复 |
| R6-4 | seed/goldens 漂移被整批重钉 | 逐条差异清单 + REV 签收；只在该批声明时重钉 | 回退该批，不重钉全量 |
| R6-5 | 把例外当已达成，提前写「重构完成」 | 完成口径按 §5；例外登记在 D-052/D-053 | 撤回措辞，回到「带登记例外完成」 |

## 8 不做什么

- 不新增用户语法/语言特性；不改 C ABI、诊断码、`--lib` 契约面。
- 不做宿主不透明化；不把 D-045 的叶子面扩到链宿主。
- 不为 REF-2 bump 版本或提前打 tag；不手改 `bootstrap/`；不删功能/改名藏边换计数。
- 不把 `--two-instance` 的夹具通过写成真双实例；不把 `--externals` 的工具绿写成
  “2,014 处调用点已迁移”。

## 9 关联

- [REF-1 卡](ref1-workstream.md) · [REF-1 路线](selfhost-refactor-roadmap.md) · [REF-1 方案](selfhost-refactor-plan.md)
- [D-052](../decisions/D-052.md) · [D-053](../decisions/D-053.md) · [D-045](../decisions/D-045.md) · [D-040](../decisions/D-040.md)
- [生成头收窄记录](../reviews/2026-12-07-ref1-opaque-externals.md) · [R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md) · [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)
- [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) · [J-1 spec](ref1-j1-spec.md)
