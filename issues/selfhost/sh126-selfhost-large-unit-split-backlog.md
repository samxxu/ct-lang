# SH-126 · selfhost 大单元拆分待办（SH-94 残余 + 非 parser/emitter 单元）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（unit 布局；行为保持重构，不改语言/ABI/诊断） |
| 定性 | 架构债 / 可维护性（不是用户可见特性） |
| 严重度 | Medium（影响改动成本与冲突面；不影响正确性） |
| 锚点 | 2026-11-30（报告 [selfhost 大文件梳理](../../docs/reviews/2026-11-30-selfhost-large-files-review.md)，REVIEW；评估 [报告评估](../../docs/reviews/2026-11-30-selfhost-large-files-review-eval.md)） |
| 状态 | **open** |
| 窗口 | **v1.2.5**（架构批）；**Q-7 先做**（同批，同改 Emitter 且要求逐字节不变）；内部顺序 D0–B4，B3/B4 让位于 SH-127 / SH-128 之后 |
| 负责人 | DEV（实施）；REV（复核）；REQ（排期） |
| 依据 | 评估结论：数据正确，但报告未引用已 `verified` 的 [SH-94](sh94-giant-units-duplicate-constants.md)，工期/顺序/判据需修正；**设计口径以 [OO/设计模式分析](../../docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) 为准**（先职责边界与依赖方向，再决定 unit 数量）；**范式口径以 [dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) 为准**（拆进去的代码必须换用 Ct 独有能力，判据 S10/S11） |
| 关联 | [SH-94](sh94-giant-units-duplicate-constants.md)（Expr/Stmt/Emitter 第一轮拆分，`verified`）、[sh94-m1-core-layout](../../docs/design/sh94-m1-core-layout.md)、[Windows 支持评估](../../docs/reviews/2026-11-30-windows-support-assessment.md) |

## 1 范围（与 SH-94 的分工）

SH-94 在 v1.2.0 S1a-1 已把 `sh94-m1-core-layout §4` 的 **A1–A7 / B1–B5 / C1–C5 / D1–D6 全部落盘**
（`ExprCore`/`ExprTypes`/`ExprSubscript`/`ExprOptional`/`ExprTraitInst`/`ExprRecvMut`/`ExprTry`/
`ExprBinding`/`ExprCallCheck`/`ExprClosure`/`ExprInstantiate`/`ExprTypeParse`/`ExprStaticType`、
`StmtCore`/`StmtControl`/`StmtDefer`/`StmtLoop`/`StmtMatch`/`StmtScope`/`StmtSwitch`/`StmtUninit`、
`EmitterCore`/`EmitHeader`/`EmitHoist`/`EmitInit`/`EmitInvariant`/`EmitDecl`/`EmitShell`/`EmitExpr`）。
**这些不再重开。**

本卡只收两类真正剩余：

1. SH-94 未覆盖的单元：`Pkg`（5,673）、`Module`（5,139）、`Symbols`（3,954）、`Lower`（6,666）、
   `TBuilder`（2,827）、`TypeCheck`（1,729）、`Driver`（1,585）、`Diag`（1,182）、`ParseSupport`（1,223）；
2. **大函数残余**：`Expr.h.ct`（6,425，仅剩 17 个文法方法）、`Stmt.h.ct`（3,410，剩 8 个）、
   `EmitExpr.h.ct`（6,303）——不是“方法多”，是单个函数大，拆法必须按函数边界，不能再靠 trait 计数。

## 2 前置修订（开工前必须改报告/排期）

| # | 问题 | 修订 |
| --- | --- | --- |
| F1 | 未引用 SH-94，把已完成的 Expr/Stmt/Emitter 第一轮拆分当成待拆；§1 第 3 行“沿用 `impl EmitExpr for Emitter` 的分片模式”不成立（`EmitExpr` 只有 1 个 25 方法 impl） | 补 SH-94 引用；`EmitExpr` 再拆按“再拆一轮 trait”估工，与 `Parser` 同级 |
| F2 | 三批合计（1–2 / 3–5 / 6–10 周）与单文件估算（串行 25–45 周）差 2–3 倍 | 写明并行度，或按单文件相加重写 |
| F3 | `Pkg` 在最后一批，又说“优先级最高”；§5 又说“先做 Pkg” | 统一为：B0 → Pkg（B1）→ 其余 |
| F4 | 门禁漏 `check-all`、`sh94_slice_audit.py`、`limits_sync.py`、`p88_metrics` 的 `emitted_after` live pin、`unit-name-lint`、`check-dist-install`、`--emit-map`、`--emit-c` 逐字节 diff 口径 | 全部纳入 §4 判据 |
| F5 | 无每批退出判据 | 采用 §4 的可勾选判据 |

## 3 批次（串行口径，含 seed/pin 时间）

> **设计先于代码**：每批开工前先做设计评审与 `/tmp` 等价原型（S9），口径见
> [OO/设计模式分析](../../docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) §3–§5 / §8
> （Pkg = 去命名空间 trait + Repository/Strategy/Command；Lower = Context Object + 并行数组对象化 +
> 职责单元；Module/Symbols = 私有角色 trait + 窄 `pub` 入口；Driver = 组合根；表数据用 C 透传块）。

| 批次 | 内容 | 串行估计 | 前置 |
| --- | --- | ---: | --- |
| **D0** | 只产设计：`Lower` 数据模型（`HoistSlot`/`OwnLocal`/`ClosureBinding` + `LowerSession`）与 `Pkg` 去 trait 成本原型；均在 `/tmp` 对拍 | 1–2 周 | v1.2.5 预备（与 Q-7 并行） |
| **B0** | `TModule`（1,291，0 impl）+ `LModule`（1,278，0 impl）纯声明搬移 | 1–1.5 周 | D0 通过 |
| **B1** | `Pkg`：去命名空间 trait + `PkgGit` / `PkgLock` / `PkgStore` / `PkgInstall` / `PkgMeta`（`PkgIndex` 已独立）+ `VcsOps`/`FsOps` 策略 | 3–4 周 | 与 Windows 包管理同批 |
| **B2** | `Diag`（码表 C 透传 + store）、`ParseSupport`（std 表 + 私有逻辑）、`Driver`（Command + 组合根）、`TypeCheck`（推断/重写/规则表） | 4–6 周 | B0 |
| **B3** | `Module`（`UnitGraph`/`BuiltinLayer`/`CcCommand`）、`Symbols`（四组窄入口）、`TBuilder`（`BuildContext`）、`Stmt` 收尾 | 8–12 周 | B0 |
| **B4** | `Expr` 大函数（`TokenStream` + 优先级表）、`Lower` 拆 5 单元、`EmitExpr` 抽 `OwnershipPlanner` | 10–16 周 | B3 后，避免与 Q-7 / LIR 改动交叉 |

顺序：**D0 → B0 → B1 → B2 → B3 → B4**。每批独立提交、独立回滚；批内**两段提交**——搬移提交（只搬移，J1 逐字节）与范式提交（S10，行为等价但生成 C 允许差异），回滚点分别记录。

## 4 判据（每批都必须全绿）

| # | 判据 |
| --- | --- |
| J1 | **只搬移**：拆分前后同一语料 `ct build --emit-c` 逐字节 diff 只含文件/单元名与 include 变化；`tools/sh94_slice_audit.py` 函数体多重集不变（或等价的函数体哈希清单） |
| J2 | `tools/limits_sync.py --check` 零漂移（新单元不得复制 `#define` 镜像） |
| J3 | `check-seed`：`gen-seed.sh` 重生成 `bootstrap/`，两轮逐字节；`MANIFEST.sha256` 同批提交 |
| J4 | `check-all` 8 硬门；`check-ast` 0 failed + fixpoint 两轮；`check-goldens-ast` 25/25；`check-warnings` 0 |
| J5 | `p88_metrics` 的 `emitted_after` live pin 与 `docs/history/p88_metrics.md` 同批回填；`p85`/`p88` 语料 pin 不变（本卡只改 selfhost，不改用户语料；若变必须解释） |
| J6 | `unit-name-lint.sh`、`check-docs` + `--selftest`、`g1`/`g6`/`g8`、`check-dist-install`（安装冒烟） |
| J7 | 拆分后每单元 `MAX_METHODS` 不顶格、import 环数 0；新单元名 `PascalCase` 且与职责一致 |
| J8 | 每批结束记录行数前后、提交清单、回滚点；不改 `CTC_VERSION`（除非当批就是收口版本） |

设计层判据（角色入口/单实现 trait/不新增 `g_*`/依赖单向/并行数组先对象化/变化原因/**`/tmp` 等价原型先行**）
见 [分析报告](../../docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) §7 的 **S1–S9**，与本表同权。
原型协议：先在 `/tmp` 用同一输入对拍“旧实现 vs 新设计”，输出/决策序列一致后才在仓内动代码。

**狗粮判据（2026-11-30 追加，见 [dogfooding 分析](../../docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §6.2）：**

| # | 判据 |
| --- | --- |
| S10 | **范式换血**：批次搬移的每个函数按设计签名改写（自由函数→方法、并行数组→行块/`Vec`、`snprintf` 拼名→`ct_internf`/`String`、同主语 `else if` 链→`match`、手工回滚→`errdefer`/`?`）；保留 C 形态的每处必须写明理由（缺口卡号或"合理选择"类）——**只搬文件不换范式不算批次完成**。与 J1 的关系：**两段提交**——先 J1 搬移提交（逐字节口径不变），后范式提交（按 D-017 A1 第 2 层：用户语料 goldens 25/25 逐字节 + seed 两轮逐字节 + `p88` live pin 同批回填，编译器自身生成 C 允许差异，沿用 S8b 验收口径） |
| S11 | **棘轮指标**：`tools/dogfood_metrics.py` 按域输出 L2 特征与 C 风格计数并钉基线，C 风格信号只降不升、L2 特征只升不降，随批次回填 |

B4 的 `EmitExpr`/emitter 域在 1.2 之后**不再被阻塞**：**REQ-FMT-1 / [LANG-37](../lang/lang-37-template-literal-outlet.md)**
（模板字面量非 stdout 出口）已由所有者 2026-11-30 裁定**提前到 v1.2.0 tag 前**交付；
B4 开工时该出口应已可用，需先核对 spec §4.82 的最终形态再设计。

## 5 不做

- 不为“每文件 ≤1000 行”拆 `EmitterCore` / `ExprCore` / `StmtCore` 这类共享基座；
- 不把 `static` helper 复制到新单元（重复逻辑），不给新单元复制上限 `#define`；
- 不与行为修改同提交；
- 不重排 SH-94 已完成的第一轮拆分；
- 不在 v1.2.0 tag 前开工（会污染 C20 前后的 byte-identical 证据链）。

## 6 关联

- 原始梳理：[2026-11-30-selfhost-large-files-review.md](../../docs/reviews/2026-11-30-selfhost-large-files-review.md)；
- 评估：[2026-11-30-selfhost-large-files-review-eval.md](../../docs/reviews/2026-11-30-selfhost-large-files-review-eval.md)；
- 前序：[SH-94](sh94-giant-units-duplicate-constants.md)、[sh94-m1-core-layout](../../docs/design/sh94-m1-core-layout.md)；
- 优先级依据：[Windows 支持评估](../../docs/reviews/2026-11-30-windows-support-assessment.md)（`ct get`/`ct install` 为硬门槛）。

## 7 DEV 处置（2026-12-03，v1.2.5 架构批；状态仍 open，待 REV）

基线 `1750f814`（Q-7 / SH-127 / SH-128 已合入）；`CTC_VERSION` 仍 1.2.4。
本片只做 **D0 → B0**，B1 按“不半搬”规则交设计 + `/tmp` 原型，未落半截代码。

| 片 | 状态 | 提交（自下而上） | 证据 |
| --- | --- | --- | --- |
| D0 | **完成** | `b64c9670` | [设计记录](../../docs/design/sh126-d0-lower-pkg-prototypes.md)：Lower 旧/新对拍、真实 Pkg 树去 trait 原型、`FsOps`/`VcsOps` 原型 |
| B0 红 | **完成** | `2687834f` | `tools/unit_layout_check.py` 挂 `check-ast`；基线归档复跑 88 条红（2 缺单元 + 34 落位 + 52 宿主导入），selftest 四态 |
| B0 绿 | **完成** | `6dc330a4` | 19 + 15 个 `pub struct` 搬入 `TModuleTypes` / `LModuleTypes`；行数 TModule 1291 → 1008、LModule 1361 → 1107（新增 325 / 307）；函数体多重集 1,884 逐哈希不变 |
| B0 seed | **完成** | `66bb2579` | `gen-seed.sh` 重生成；`check-seed` 两轮逐字节 + hand-edit 负例红（75 `.c` + 77 `.h`） |
| B0 指标 | **完成** | `fef0a372` | p88 发射 C 105648 → 106151（+503，仅编译器自身新增单元）；切片仍 76 |
| B1 | **未开工**（设计+原型已交） | — | 见 D0 文档 §2/§5：45 方法 / 251 调用点去 trait 原型编译通过、`test/pkg/run.sh` 165/0、生成 C 6323 → 6176（−147）、vtable 246 → 0 |

**B0 判据对照**：

| 判据 | 结果 |
| --- | --- |
| J1 函数体多重集 | `sh94_split_check.py --baseline 1750f814` → `1884 bodies, multiset identical` |
| J1 用户语料逐字节 | `check-goldens-ast` 25/25（`CT_C_BOUNDARY=allow`） |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 109 mirrors / 0 drift |
| J3 seed | `check-seed` → 两轮 byte-identical，hand-edit 负例红 |
| J4 硬门 | `check-ast` 1823 passed / 0 failed / 6 skipped；`check-warnings` 635 ok / 0 failed；`check-all` **OK（9 hard gates）** |
| J5 p88 | 发射 C 105648 → 106151，`p88_metrics` 9/0；用户语料/自举 pin 不变 |
| J6 其他 | `unit-name-lint` 绿；`check-docs` OK；`g1`/`g6`/`g8` 绿 |
| J7 单元 | 两个 Types 单元各 1 个命名 main type；import 环 0；`MAX_METHODS` 未变 |
| J8 记录 | 本节；回滚点：`git revert 6dc330a4` 回到红证状态，`66bb2579` / `fef0a372` 可独立回退 |

**S10 适用性**：B0 只搬类型声明，**没有搬任何函数**，因此没有“自由函数→方法 / 并行数组→Vec /
`else if`→`match`”的改写对象；保留 C 形态的两处有语言理由——kind 宏不跨单元
（`bootstrap/ct-ast/TModule.h` 无 `TK_*`）、私有 `ct_lshellrow` 非 `pub` 不进生成头。
S11 棘轮（`tools/dogfood_metrics.py`）未在本片新建，留给 B1 起按域钉基线。

**B1 估算与顺序**：101 个函数 / 45 个方法 / 251 个调用点 / 6 个组件 / 2 张策略表；
需先拆 `PkgText` 再按 `Meta ← Store ← Lock/Git ← Install ← Pkg` 单向落位，否则 import 环。
两段提交：① 去 trait + 组件搬移（J1 + `test/pkg/run.sh` 全绿）；② S10 范式换血
（goldens 25/25 + seed 两轮 + p88 live pin）。本窗口不启动第 ① 段，避免半搬。

**终验（HEAD `0f11aef4`）**：`bash selfhost/check-all.sh` → `check-all: OK (9 hard gates green)`；
`check-seed: OK (75 .c + 77 .h, two rebuild rounds byte-identical, hand-edit negative red)`；
`check-goldens-ast: 25/25`；`check-warnings: 635 ok, 0 failed`；`p88/metrics` ok；
`g0`/`g1`/`g6`/`g8` 绿；`CTC_VERSION` 仍 1.2.4。`check-dist-install` 在本机按设计
skip（exit 77，Linux x64 专用）。红证按 T-7 待 VERIFY/REV 签字，本节不自签。
