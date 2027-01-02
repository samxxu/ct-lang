# REF-2 · v1.3.4 尾波计划（原 REF-1 W9–W12；维护工作流，不占 phase、不 bump）

| 项 | 值 |
| --- | --- |
| 编号 | `REF-2`（无 phase 号、不占 MINOR） |
| 状态 | **W9–W12 完成（2026-12-07）；REF-2 完成；全量 DoD 绿；版本 1.3.4 已发布（tag `v1.3.4` → `dce379156`）** |
| 性质 | REF-1 的续波：完成 D-045 §4 剩余的生成头收窄与真双实例；内部重构，不新增语言特性、不改 C ABI、不改用户可见行为 |
| 目标 | `Symbols` 生成头外部函数 112 → ≤10；22 个全局 registry 归 host/session；74 个角色入口 / 1,565 处角色调用迁移（D-052 记「约 2,014」为规划近似值）；收口后回到全量 DoD |
| 范围 | W9 ADR → W10 registry / 真双实例 → W11 角色入口迁移 → W12 收口 |
| 非目标 | 不新增用户语法/语言特性；不改 `--lib` 契约面；不做宿主不透明化；不重开 SH-134；不新开 phase |
| 交付物 | W9 ADR（D-054）与基线夹具、host/session 设计与真双实例构造、按表迁移的 74 入口、收口报告与工具口径 |
| 任务清单 | §3（W9–W12） |
| 退出判据 | E6-1…E6-4（§4） |
| 版本 | **`1.3.4`（已发布，2026-12-07，tag `v1.3.4` → `dce379156`）** |
| 依据 | [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) · [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) §4 · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md) D3 · [生成头收窄记录](../reviews/2026-12-07-ref1-opaque-externals.md) · [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) |
| 前身 | [REF-1 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md) §2.1（W9–W12 与 E5-8 已于 2026-12-07 移出）· [REF-1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-roadmap.md) |

> **状态口径**：W9 完成 ADR 与基线（[D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md)，2026-12-07）；
> W10 完成 registry 归 host 与真 `symbols_new`（2026-12-07）；W11 完成 74 入口→9 session
> facade 与 6 记录方法收口（2026-12-07，`--externals` 90→10）；**W12 完成工具 cap/基线、
> D-052/D-053 例外移除、全量 DoD 与 v1.3.4 版本落点（2026-12-07）**。
> REF-1 的完成口径见 [REF-1 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md)、
> [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 与 [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md)；W12 证据见
> [W12 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref2-w12-report.md)。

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

1. **`Symbols` 生成头外部函数 112 > 10**（[D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) 签为 112 只降不升的例外）。
   112 的组成：74 个 SH-126 B3 角色入口 + 22 个 `ct_*` 全局 registry + 6 个记录方法 +
   10 个表访问器/单例。
2. **singleton host 的真双实例**（[D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) 把 `--two-instance` 的完成证据
   限定为 25 行类型夹具，真 `*_new` 双实例未实现）。

这两项不是 REF-1 的延期失败，而是 REF-1 完成时**已登记**的例外；REF-2 把它们作为
独立尾波处理。REF-1 的 W9–W12 与 E5-8 已整体移出，本文件复用 W9–W12 编号并改归属；
E5-8 在本文件重编为 E6-1…E6-4，REF-1 的 E5-1…E5-7 不变。

## 2 进入条件

| # | 条件 | 判据 |
| --- | --- | --- |
| 1 | REF-1 完成记录已入库（带 D-052/D-053 例外） | [REF-1 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md) §9 的记录；D-052/D-053 状态 accepted |
| 2 | 基线可复跑 | `HEAD` 的 `--externals` 记录 Lexer 6 / Arena 5 / Symbols 112；`--opaque` 6/1/9；`--two-instance` 25 |
| 3 | W9 先行 | W9 的 ADR accepted 前，W10 不得开工；W10 前，W11 不得开工。**D-054 已于 2026-12-07 accepted，W10 的进入条件只剩本表第 1/2/4/5 条**；W10/W11 的开工仍需逐波红证，不由 W9 代签 |
| 4 | 版本不预留 | `v1.3.4` 只是“下一个可用 patch”的候选；issues fix 可先用 patch 并顺延 |
| 5 | 单写者 | 同一文件同一时刻一个写者；W10/W11 按表/按 host 串行 |

## 3 任务（W9–W12）

> 波内任务按表/host 再切：每项一个交付物、一条 `verify`、一次提交、可单独回退（6.6 T-1…T-6）。
> W9 是纯文档 ADR，按 T-7 写 `no-test:` 并由 EDITOR/REVIEW 签；W10/W11 的行为改动必须先红后绿。

| 波 | 交付 | 验收（摘要） | 体力 | no-test / 红证 |
| --- | --- | --- | --- | --- |
| W9 | **完成（2026-12-07）**：替代 SH-126 B3 的设计 ADR [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md)：表句柄/会话取代“每方法一个 `pub` 入口”；冻结回滚边界、112 基线、10 facade 映射与 1,565 调用点清单 | D-054 accepted；`test/ref1/check_ref2_w9.py` rc=0（112/25/`sym_layout` 与 10 facade 在案）；W10 的 registry 所有权写清；W9 未改源码/版本 | S | `no-test: 纯文档 ADR + 基线夹具，无可执行行为（T-7 例外，ARCH/EDITOR 记录式 2026-12-07 签；REVIEW 自然人在线待）` |
| W10 | **完成（2026-12-07）**：22 个全局 registry → `Symbols.registries`（`TmplReg`/`InstReg`/`ImplReg`/`AdtReg` 四个 ≤10 方法记录）；`symbols_new` + 内部 `sym_host_free`（不新增头文件入口）；299 处 registry 调用改走 `sym_adt_of(sym)->regs`；10 处外部 `symbols_get` 线程化后删除旧槽位 | `--two-instance` 29 行（新增 4 个 registry 夹具）；5 个真实夹具两实例并存且行表不别名；`--externals` W10 后 90（D-052 基线由 112 下调为 90；只降不升）（22 registry 移除 + `symbols_new` 净 0）；REF-1 159 passed | M | `test(ref2): W10 红`（基线 `95466bc55`）+ 实现提交；负例（同址/只构造一个）在 `module_check --selftest` 红 |
| W11 | **完成（2026-12-07）**：74 个角色入口按表迁移（scope/type/fn/adt/alias…，B1–B6）＋ 6 个零调用记录方法去 `pub`；1,565 处角色调用 / 40 单元 | 每表红/绿、可单独 revert；旧 9 个 `sym_*_of` 由 9 个 session facade 同批替换；`--externals` Symbols 由 90 单调降到 **10**（E6-3） | M（按表切 S） | 每表先红（旧入口未迁/计数不降），再绿（调用点清零/计数下降）；不得整批重写 |
| W12 | **完成（2026-12-07）**：工具/夹具/D-045/J-1/REF-1/REF-2 收口；全量 DoD；`--externals` cap 10 + 只降不升基线；`parse_record_def` 251→227 | `--externals` 6/5/10；`--two-instance` 30 / 6 真构造；check-all 10 / seed 两轮 / goldens / J-7 / REF-1 / pkg / sanitizer 全绿 | M | 按 W10/W11 的红证继承；W12 红证见 §3.6 / [W12 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref2-w12-report.md) |

### 3.1 波内切分原则

- **W9 只出设计**：不迁移、不改源码；ADR 未 accepted，W10 停工。
- **W10 按 host 切**：`Symbols` 先做（它持有 22 个 registry 的主要部分），再做其余 host；
  每个 host 一提交，单实例回归与双实例新夹具同批。
- **W11 按表切**：scope/type/fn/adt/alias 各一表，每表先红后绿；调用点迁移与删旧入口
  同一提交，不得先删入口再补调用点。
- **W12 收口**：工具口径（`--externals` cap 10 + 只降不升基线、`--two-instance` 真构造）
  与文档（D-045/J-1/REF-1/REF-2）同批收口；不把“工具改绿”当“行为已迁移”。

### 3.2 W9 记录（2026-12-07，完成）

- **交付**：[D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md)（accepted，ARCH 设计 / EDITOR 记录式签收 /
  用户选 B 放入 V1.3.4）；`test/ref1/check_ref2_w9.py`（ADR 关键字段 + 基线 + 逐名组成）。
- **基线**（HEAD `ec7033829`，版本 `1.3.3` 不动）：`--externals` Lexer 6 / Arena 5 /
  Symbols **112**（`FAIL: Symbols header externals 112 > 10`，D-052 登记例外）；
  `--two-instance` **25**；`--opaque` 6/1/9；`sym_layout --check` rc=0、`--selftest`
  20 负例红。逐名复算：74 角色（1,565 调用）+ 22 registry（299）+ 6 记录（0）+
  10 访问器/单例（686+10）= 112 / 2,560。
- **决定**：10 facade = 1 个 host 构造槽（W10 用 `symbols_new` 换 `symbols_get`）+
  9 个 session（`sym_scope`/`sym_ctx`/`sym_types`/`sym_bares`/`sym_aliases`/
  `sym_imports`/`sym_adt`/`sym_fns`/`sym_cnames`）；22 registry 归
  `Symbols.registries`（Tmpl/Inst/Impl/Adt 四个 ≤10 方法记录，经 `sym_adt(sym)->regs()`
  访问）；6 记录方法去 `pub` 并入 W11，使 W11 收口就是 10。
- **未做**：未改源码/工具/`types.tsv`/`bootstrap/`；未 bump/tag/push；`--externals` 仍红，
  不写「10 已达成」；W10 的 `--two-instance` 真构造与 registry 实现仍未开工。
- **W9 的红证**：`check_ref2_w9.py` 在 ADR 缺失/字段不全/基线不符/出现禁用版本串时变红
  （`--selftest` 内存变异 4 例），正常树 rc=0。

### 3.3 W10 记录（2026-12-07，完成）

- **交付**：`Symbols.registries` 持有 `TmplReg`/`InstReg`/`ImplReg`/`AdtReg`
  （各 3/4/5/10 方法）；22 个 `ct_*` 自由函数撤掉，299 处调用改走
  `sym_adt_of(sym)->regs-><table>.<method>`；`regs` 为 `AdtTable` 的非拥有字段
  而非方法（Ct 禁止对临时量 `sym_adt_of(sym)` 调用方法；字段访问不新增
  头文件函数，`StructOps` 仍 10 方法）；`symbols_new` 复制零模板的
  vptr 后绑定 owner，内部 `sym_host_free` 释放各表；10 处外部 `symbols_get`
  线程化（TBuilder/Lower/ParseUnit/ExprPure/TraitSlot/EmitterQuery），
  旧 `g_symbols`/`g_tmpls`/`g_insts`/`g_impls`/`g_adts` 与 cap 清零。
- **证据**（HEAD 实现提交复跑）：`python3 tools/module_check.py --two-instance`
  → `29 behaviour type(s)` rc=0；5 个真实夹具用 `symbols_new` 两次并断言
  `a != b`、`regs` 不别名、A 加一行 B 仍为 0；`--externals`（seed）
  `Symbols 112 (cap 10)` rc=1（D-052 登记例外，未重生成 seed）；
  `test/ref1/run.sh` 159 passed；`check_ref2_w10.py` rc=0；
  `check-sanitizers.sh` rc=0；J-7 3/3；goldens 25/25（`CT_C_BOUNDARY=allow`）。
- **门禁**：`check-all` 9/10 绿；**gate 13（seed）红仅因冻结 seed 早于 W10
  源码**（`check-seed` 在 red 提交树 rc=0；W10 HEAD 仅 round 1 的 243 个
  source-vs-seed 差异，manifest / round 2 / 手改负例全绿），按 §0
  「不重钉 seed，发版时统一重钉」留待 W12；源码生成头 90，seed 门禁仍报 112，
  二者不得混写。
- **未做**：未迁移 74 个角色入口（W11）；未改 `--externals` cap；
  未重生成 `bootstrap/`；未 bump/tag/push。

### 3.4 W10 红证

- `test(ref2): W10 红` 提交加 `test/ref1/check_ref2_w10.py`、5 个真实夹具与
  `--two-instance` 的 real 检查；基线 `95466bc55` 上红：`--two-instance`
  仍 25、`symbols_get`/`g_tmpls` 仍在、types.tsv 无 4 个 session 行。
- 原始输出与 rc 见该提交正文；实现提交 `refactor(ref2): W10 绿` 后同一
  命令 rc=0。

### 3.5 W11 记录（2026-12-07，完成）

- **交付**：B1–B5 按表撤掉 74 个角色入口（B1 type/bares 11、B2 fn 10、
  B3 scope 21、B4 alias 9、B5 adt+ct_* 23），调用点改为
  `struct <Session> *h = symbols::sym_<session>(sym); h->method(...)`；
  9 个旧 `sym_*_of` 同批换成 9 个 session facade；B6 把 6 个记录方法
  改为 `pub trait`（`MethodSigOps`/`FieldRowOps`）并把 `TypeAliasOps`
  移到 `AliasExport`（B4）。
- **计数**：`--externals` Symbols 90 → B1 79 → B2 69 → B3 48 → B4 39 →
  B5 16 → B6 **10**（E6-3 达成）；`--opaque` Symbols methods 9 → 0；
  `--two-instance` 29 → 30（新增 `AliasExport` 夹具）。
- **工具/夹具**：`tools/sym_layout_check.py` 改为 session facade 口径
  （按批 pending/complete/torn、已退休入口 0 调用、消费者不读 host 字段，
  5 条 selftest 负例）；新增 `test/ref1/check_ref2_w11.py`（`--expect`/
  `--require-all`）；W9/W10/D-052 夹具按 10/30 更新；
  `check_symbols_methods` 的 `StructOps` 上限按 D-050 取 12。
- **红证**：每批 `test(ref2): W11 B<n> 红` 是 `refactor(ref2): W11 B<n> 绿`
  的父提交，红证为 `check_ref2_w11.py --expect B<n>` 的失败输出。
- **门禁**：seed 重钉两轮逐字节、`--externals` 6/5/10 rc=0、goldens 25/25、
  REF-1 全绿、check-all 10。
- **未做**：W12 的工具 cap/只降不升基线、D-045/J-1/REF-1/REF-2 收口文档；
  版本仍 1.3.3，未 bump/tag/push。

### 3.6 W12 记录（2026-12-07，完成）

- **交付**：D-052 基线下调 10、例外移除；`tools/ref1-externals-baseline.tsv`（6/5/10）
  成为只降不升基线；`module_check --externals` cap + baseline 双判；`--two-instance`
  对 6 个真构造 host 强制 `TWO-INSTANCE-REAL`；`parse_record_def` 251→227；
  D-045/D-052/D-053/D-054/J-1/REF-1/REF-2/roadmap/CHANGELOG 同步；版本 1.3.4。
- **红证**（baseline `cb47cca17`）：`python3 tools/fn_size.py --all --max 250` →
  `parse_record_def ... 251 lines (cap 250)`，exit 1；`test/ref1/check_ref2_w12.py` 在
  `check_externals(..., baselines=...)` 上 `TypeError`，exit 1；`test/ref1/run.sh R6-fn`
  `21 passed, 1 failed`。
- **绿证**：`fn_size --all --max 250` → 2344 measured, 0 违规，rc=0；
  `check_ref2_w12.py` rc=0；`test/ref1/run.sh R6-fn` 22/0；
  `module_check --selftest` 覆盖 cap/baseline/REAL 负例。
- **Full DoD 命令**：`--externals` 6/5/10；`--two-instance` 30 / 6 真构造；
  `--opaque` 6/1/0；`--types` 333 行、无空壳；`--tree` 14 模块；
  `--check --recursive` 125 单元 / 14 声明 / 0 cycle；`--limits 12/12` 零违规；
  `direct_read --expect 0`；`--exports` ≤3；`sym_layout --check` 10 facade；
  `check_revdep --expect 0 --no-whitelist` 0。
- **版本**：`CTC_VERSION` 1.3.4；seed 由 `selfhost/gen-seed.sh` 两轮逐字节重生成；
  tag/push 未做。
- **全量门禁**：`check-all` 10 道 / seed 两轮 / goldens / pkg / security / sanitizer /
  J-7 / REF-1 的逐项原始输出见 [W12 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref2-w12-report.md)。

## 4 退出判据

| ID | 断言 | 验收命令/证据 |
| --- | --- | --- |
| E6-1 | W9：替代 SH-126 B3 的 ADR accepted；表句柄/会话设计、registry 所有权、回滚边界、112 基线在案 | [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) 存在且 `签收:` 非空；`sym_layout_check` 新口径在 D-054 §6 冻结（W11 落地并附负例；W9 的 `--check` 仍按旧口径 rc=0）；基线记录 112/25/6-5-9；`python3 test/ref1/check_ref2_w9.py` rc=0 |
| E6-2 | W10：22 个 registry 由 host/session 持有；真双实例可并存；单实例回归不变 | 两实例独立状态夹具；`--two-instance` 真构造；单实例 seed/goldens 不变；负例（同址/只构造一个）红；`--externals` 112→90 |
| E6-3 | W11：74 个角色入口迁移完成；1,565 处角色调用清零；6 个记录方法去 `pub`；`--externals` Symbols **10** | 每表红/绿清单（B1–B6）；`python3 tools/module_check.py --externals --leaves Lexer,Arena,Symbols` 6/5/**10** |
| E6-4 | W12：工具/夹具/D-045/J-1/REF-1/REF-2 收口；全量 DoD 绿 | **✅ 通过（2026-12-07）**：`--externals` 6/5/10（cap 10 + `tools/ref1-externals-baseline.tsv`）；`--two-instance` 30/6 真构造；`check-all` 10 道；`check-seed` 两轮；goldens；J-7 3/3；REF-1；pkg；sanitizer；证据见 [W12 报告](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref2-w12-report.md) |

> **E5-8 的归属**：REF-1 的 E5-8（G1 后尾波全绿）已于 2026-12-07 移出，
> 按上表拆为 E6-1…E6-4；REF-1 的 E5-1…E5-7 不变，D-052/D-053 的例外写进 REF-1 完成记录。
> 任一 E6 未过不得开下一波；不得用“下一波顺手补”过波。

## 5 完成口径与措辞

- 可写：**「W9 ADR accepted（D-054，2026-12-07，用户选 B）」**、
  **「W10–W12 交付」**、**「REF-2 完成」**（E6-1…E6-4 全绿）、
  **「重构完成」**（2026-12-07 W12 全量 DoD 复核通过：14 模块 / 0 环 / 0 反向 /
  直读 0 / 类型 ≤12 / 函数 ≤250）。
- 不得写：**「REF-1 未完成」**（REF-1 已带登记例外完成，例外已由 REF-2 W12 清偿）、
  **「所有 host 已双实例」**（范围只到 6 个真构造夹具）、
  **「2,014 处调用点全部迁移」**（实际按 D-054 的 1,565 角色调用清单迁移）。
- REF-2 的登记/收口证据沿用 REF-1 的 T-7 格式：`baseline: <sha>`、命令、原始输出、退出码。

## 6 版本与发布

- **`1.3.4` 仓库内交付（2026-12-07）**：`CTC_VERSION`、README/README.en、`docs/README*`、
  `docs/dist*`、`install.sh`、`AGENTS.md`、test/cases banner、p39 ABI golden 与
  `bootstrap/`（仅 `gen-seed.sh` 生成）同步；CHANGELOG 新增 `v1.3.4` 段，标注“tag 待用户”。
- 版本取“下一个可用 patch”：`1.3.3` 之后的 REF-2 收口 patch；未占 phase、未改 MINOR。
- 分支推送与 tag 仍按项目规则须用户显式指令；本计划不授权 push/tag，W12 未执行。

## 7 风险与回滚

| # | 风险 | 缓解 | 回滚 |
| --- | --- | --- | --- |
| R6-1 | W9 ADR 只画大图，W10 无法落地 | D-054 §3 已写 registry 所有权、10 facade 映射、按表批次、回滚边界与 112 基线；`check_ref2_w9.py` 逐项校验 | `git revert` ADR 提交；W10 不开工 |
| R6-2 | W10 把全局 registry 换成第二个全局单例 | 双实例夹具断言独立状态/不别名；负例覆盖同址 | 回退该 host，保留单实例 |
| R6-3 | W11 改名藏边或整批重写 | 每表红/绿、一表一提交；`--externals` 计数只降不升 | 回退该表，按旧入口恢复 |
| R6-4 | seed/goldens 漂移被整批重钉 | 逐条差异清单 + REV 签收；只在该批声明时重钉 | 回退该批，不重钉全量 |
| R6-5 | 把例外当已达成，提前写「重构完成」 | 完成口径按 §5；例外登记在 D-052/D-053 | 撤回措辞，回到「带登记例外完成」 |

## 8 不做什么

- 不新增用户语法/语言特性；不改 C ABI、诊断码、`--lib` 契约面。
- 不做宿主不透明化；不把 D-045 的叶子面扩到链宿主。
- 不为 REF-2 打 tag（版本已随 W12 收口落 1.3.4，tag/push 待用户）；不手改 `bootstrap/`；不删功能/改名藏边换计数。
- 不把 `--two-instance` 的夹具通过写成真双实例；不把 `--externals` 的工具绿写成
  “2,014 处调用点已迁移”。

## 9 关联

- [REF-1 卡](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-workstream.md) · [REF-1 路线](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-roadmap.md) · [REF-1 方案](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-refactor-plan.md)
- [D-052](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-052.md) · [D-053](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-053.md) · [D-054](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-054.md) · [D-045](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-045.md) · [D-040](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-040.md)
- [生成头收窄记录](../reviews/2026-12-07-ref1-opaque-externals.md) · [R6-2d 报告](../reviews/2026-12-07-ref1-full-rev.md) · [R6-2c REV](../reviews/2026-12-07-ref1-completion-rev.md)
- [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) · [J-1 spec](https://github.com/samxxu/ct-governance/blob/main/docs/planning/ref1-j1-spec.md)
