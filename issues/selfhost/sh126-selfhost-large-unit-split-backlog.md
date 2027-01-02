# SH-126 · selfhost 大单元拆分待办（SH-94 残余 + 非 parser/emitter 单元）

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（unit 布局；行为保持重构，不改语言/ABI/诊断） |
| 定性 | 架构债 / 可维护性（不是用户可见特性） |
| 严重度 | Medium（影响改动成本与冲突面；不影响正确性） |
| 锚点 | 2026-11-30（报告 [selfhost 大文件梳理](../../docs/reviews/2026-11-30-selfhost-large-files-review.md)，REVIEW；评估 [报告评估](../../docs/reviews/2026-11-30-selfhost-large-files-review-eval.md)） |
| 状态 | **verified** |
| 窗口 | **v1.2.5**（架构批）；**Q-7 先做**（同批，同改 Emitter 且要求逐字节不变）；内部顺序 D0–B4，B3/B4 让位于 SH-127 / SH-128 之后 |
| 负责人 | DEV（实施）；REV（复核）；REQ（排期） |
| 依据 | 评估结论：数据正确，但报告未引用已 `verified` 的 [SH-94](sh94-giant-units-duplicate-constants.md)，工期/顺序/判据需修正；**设计口径以 [OO/设计模式分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) 为准**（先职责边界与依赖方向，再决定 unit 数量）；**范式口径以 [dogfooding 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md) 为准**（拆进去的代码必须换用 Ct 独有能力，判据 S10/S11） |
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
> [OO/设计模式分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) §3–§5 / §8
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
见 [分析报告](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-oo-refactor-analysis.md) §7 的 **S1–S9**，与本表同权。
原型协议：先在 `/tmp` 用同一输入对拍“旧实现 vs 新设计”，输出/决策序列一致后才在仓内动代码。

**狗粮判据（2026-11-30 追加，见 [dogfooding 分析](https://github.com/samxxu/ct-governance/blob/main/docs/design/2026-11-30-selfhost-dogfooding-analysis.md) §6.2）：**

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
| D0 | **完成** | `b64c9670` | [设计记录](https://github.com/samxxu/ct-governance/blob/main/docs/design/sh126-d0-lower-pkg-prototypes.md)：Lower 旧/新对拍、真实 Pkg 树去 trait 原型、`FsOps`/`VcsOps` 原型 |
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

## 8 B1 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `0f11aef4`；`CTC_VERSION` 仍 1.2.4。B1 按设计分两段：①搬移（去 trait + 6 组件）、
②S10 范式换血。**本窗口完成段①全部 + 段②第 1 片（`seen` → `Vec<char *>`）**；
其余 S10 项未开工，按“不半搬”规则停在完整可编译片。提交全部在本 worktree，未 push。

### 8.1 段① 提交链（自下而上，每片先红后绿）

| 片 | 红（test） | 绿（impl） | 内容 |
| --- | --- | --- | --- |
| 1 | `e1c4ac8c` | `8e508110` | 去 `trait PkgOps`：45 方法 → `pkgo_*` 自由函数；调用点改显式 `self` |
| 2 | `87c00a5f` | `d496cce1` | 拆 `PkgText`：owned 池 + grow-retry 文本 + `Pkg`/`PkgRec`（零依赖基座） |
| 3 | `2e696837` | `7549a6fe` | 拆 `PkgMeta`：清单/版本/range/identity/索引行；`g_pkg` 移入 PkgText |
| 4 | `9210aac0` | `3472dfa8` | 拆 `PkgStore`/`PkgLock`/`PkgGit`/`PkgInstall`，`Pkg` 收为组合根 |
| 5 | — | `464aa7c7` | J3：`gen-seed.sh` 重生成 bootstrap（81 `.c` + 83 `.h`） |
| 6 | — | `01cfec55` | J5：`p88_metrics` live pin 106151 → 107513 |
| 7 | `13f66aad` | `fafad23e` | 段②S10-1：`seen` 三元组 + `pkgo_seen_ensure` → `Vec<char *>` |
| 8 | — | `f77185f6` | J3：S10-1 后 seed 重建（81 `.c` + 83 `.h`） |
| 9 | — | `1cd52cbc` | J5：p88 live pin 107513 → 107508 |

**红证**（T-7 格式；脚本 `tools/pkg_layout_check.py` 已挂进 `check-ast` 的 SH-126 段）：

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| 1 | `0f11aef4` | `python3 tools/pkg_layout_check.py --check` | 1 | `pkg_layout: FAIL trait PkgOps is still declared in selfhost/ct-ast/tool/pkg`；`FAIL impl PkgOps ...`；`FAIL use PkgOps ...`；45 × `method <m>: expected exactly one pkgo_<m> definition, found 0`；共 93 findings |
| 2 | `8e508110` | 同上 | 1 | `pkg_layout: FAIL PkgText.h.ct is missing: the component split needs its base unit` |
| 3 | `d496cce1` | 同上 | 1 | `FAIL PkgMeta.h.ct is missing ...`；`FAIL g_pkg must be defined once in PkgText.h.ct, found none`；`FAIL a static g_pkg still shadows the shared instance` |
| 4 | `7549a6fe` | 同上 | 1 | `FAIL PkgStore.h.ct is missing ...`；`FAIL PkgLock.h.ct ...`；`FAIL PkgGit.h.ct ...`；`FAIL PkgInstall.h.ct ...` |
| S10-1 | `baad297a` | 同上 | 1 | `FAIL S10: PkgText must declare Vec<char *> seen;`；`PkgLock/PkgInstall still uses nseen`；`pkgo_seen_ensure must be replaced by Vec::push`（11 findings） |

每片的 `--selftest` 末版为 **8 个负例全红 + 干净拆分绿**：trait 回来、残留
`self->method`、方法被删、组件单元缺失、文本函数重复、`tool/pkg` import 环、
`g_pkg` 回插为 static、`seen` 三元组回插。B1 未给每个负例单独做“当前代码复跑”的红证；负例本身在
`--selftest` 内构造并通过，实现前首跑的输出见上表。

### 8.2 组件布局（实测，非照抄设计表）

```text
PkgText (390)  <- PkgMeta (875) <- PkgStore (578) <- PkgLock (571)
                                                 <- PkgGit (443)
                                                 <- PkgInstall (1631) <- Pkg (1226，组合根)
PkgIndex (161) 仍是既有独立单元；PkgMeta -> PkgIndex 是实测依赖
（index_name_ok / index_version_ok），PkgIndex 不反向依赖，无环。
```

| 单元 | 内容 | import |
| --- | --- | --- |
| `PkgText` | owned `Vec<char *>`、`pkg_text_*`/`owned_*`/`row`、`pub struct Pkg`、`pub struct PkgRec`、唯一实例 `pub struct Pkg g_pkg` | 无（零依赖） |
| `PkgMeta` | `read_manifest`、`read_identity`/`read_meta`、`version_*`、`range_match`、`check_requires`、`deps_*`、`split_spec`/`is_git_ref`/`git_url`/`git_name`/`dep_name`、`url_*`、`index_row_*`、`index_legacy_msg`、`pkg_index_lookup`、`sha_hex_ok`；`DepList`/`IndexRow` | Text、PkgIndex |
| `PkgStore` | `sha256*`/`sha_*`、`copy_file`/`copy_tree`、`dir_digest`、`ensure_dir`、`store_*`、`mkdirs`、`identity_check`；`Sha256`/`ShaPaths`、`g_hexd`/`g_sha_k` | Text、Meta |
| `PkgLock` | `lock_reserve`、`lockrows/lockparsed/ptrrows ensure`、`seen/recs ensure`、`verify_lock`、`lock_keep`、`update*`、`verify*`、`strict`；`LockRow`/`LockParsedRow` | Text、Meta、Store |
| `PkgGit` | `git_diag`、`scrub`、`git_avail`、`sh_quote*`、`git_run`、`read_line_of`、`git_pick_tag` | Text、Meta |
| `PkgInstall` | `fetch_git`、`get_git`、`get_spec`、`get_one`、`remember_dep`、`get`、`install`、`get/install_main`、`migrate` | Text、Meta、Store、Lock、Git |
| `Pkg` | `ct_pkg_*` / `ct_index_*` 入口、`ct_pkg_lock_roots`、`index_verify/refresh` | 上述全部 + PkgIndex |

**两处设计表修正（按实测调用图）**：
1. `fetch_git`/`get_git` 落 **PkgInstall** 而非 PkgGit：`fetch_git` 递归调
   `get_spec`，放 PkgGit 会形成 Git↔Install 环；PkgGit 保留 Vcs 原语。
2. 索引行解析/lookup 落 **PkgMeta**（只依赖 Text/PkgIndex）；`index_verify/refresh`
   是命令层，留 facade。`PkgIndex` 本身未改，避免扩大 B1 范围。

`struct Pkg` 与 `g_pkg` 在 PkgText，是“共享状态先对象化”的最小落点：
每个组件都 import 同一单元、读写同一实例，行为与单文件时逐字节一致。
`Pkg.h.ct` 不再定义 `struct Pkg`、也不再有 `pub struct Pkg` 标记（facade 是函数组）；
`unit-name-lint` 只检查 `selfhost/ct-ast/*.h.ct` 顶层，`tool/pkg` 子目录不在其扫描内。

### 8.3 判据对照（HEAD 见 §8.5；命令均在本 worktree 实跑）

| 判据 | 结果 |
| --- | --- |
| J1 函数体多重集 | `sh94_split_check.py --baseline 7549a6fe` → `1884 bodies, multiset identical`；纯搬移片逐哈希相同。去 trait 片因调用形态改变，做**归一化等价**：基线 `0f11aef4` 的 101 个函数体，把 `pkgo_m(self, …)`/`pkgo_m(&g_pkg, …)` 还原为 `self->m(…)`/`g_pkg.m(…)` 后，101/101 哈希相同 |
| J1 用户语料逐字节 | `CT_C_BOUNDARY=allow bash selfhost/check-goldens-ast.sh <new ct>` → 25/25 |
| 包管理回归 | `bash test/pkg/run.sh`（用本批重建的 ct-ast）→ 165 passed / 0 failed |
| J2 上限镜像 | `python3 tools/limits_sync.py --check` → 52 caps / 119 mirrors / 0 drift |
| J3 seed | `bash selfhost/check-seed.sh` → `OK (81 .c + 83 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| 自举不动点 | seed emit 与“新编译器 emit”`diff -r` 无差异 |
| J4 硬门 | `bash selfhost/check-all.sh` → `check-all: OK (9 hard gates green)`；`check-ast` 1824 passed / 0 failed / 6 skipped；`check-warnings` 641 ok / 0 failed |
| J5 p88 | 段①：发射 C 106151 → 107513；S10-1 后 107508；`bash test/ast/p88_metrics.sh .temp/ct-seed3` → 9 passed / 0 failed；用户语料 25/25、切片 76 不变 |
| S10-1 行为保持 | `test/pkg/run.sh` 165/0；`check-goldens-ast` 25/25；`check-seed` 两轮；S10 允许编译器自身生成 C 差异，`sh94_split_check` 的函数体口径不适用于此片（搬移片已单独证明） |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178 OK；docs 门禁见 §8.5 |
| J7 单元 | 6 个新组件各 1 个命名 main type + 工具 `pkg_layout_check.py` 校验；`tool/pkg` import 环 0 |
| J8 记录 | 本节；版本仍 1.2.4，未 tag/push |

**行数**：`Pkg.h.ct` 5,682 → 1,226；新增 PkgText 390 + PkgMeta 875 + PkgStore 578 +
PkgLock 571 + PkgGit 443 + PkgInstall 1,631 = 4,488 行；`tool/pkg` 合计 5,875 行
（含既有 PkgIndex 161），另有生成器工具 300 行。

### 8.4 段②（S10）状态：第 1 片已落，其余未开工

**已落：S10-1（`seen` → `Vec<char *>`，`13f66aad` 红 / `fafad23e` 绿）。**
`struct Pkg` 的 `char **seen` + `seencap` + `nseen` 与 `pkgo_seen_ensure` 删除，
去重循环改 `seen.get(i)`/`seen.len()`，追加改 `seen.push(ident)`，命令开始
`seen.clear()`，`pkgo_owned_free` 里 `seen.release()`。字符串仍归 owned 池，
Vec 只拥有指针行；`pkg_ptrrows_ensure` 保留给 `recs` 与 lock-roots。
判据：`test/pkg/run.sh` 165/0；goldens 25/25；seed 81+83 两轮逐字节；
p88 107513 → 107508（9/0）；`pkg_layout_check --selftest` 8 负例红。

**未落（按设计 §5 的 S10 清单）**：
1. `recs` 的 `struct PkgRec *` + `reccap`/`nrecs` → `Vec<struct PkgRec>`；
2. `read_manifest` 的 key 分派、`git_diag` 的 cause 分类：`if/else if` → `match`；
3. 手工回滚点 → `errdefer`/`?`（fetch/store 路径的 OOM 与 git 失败）；
4. 路径拼接 `snprintf` → `ct_internf`/`.format()`（待 LANG-37 的非 stdout 出口）。
每一项都要独立红/绿 + 独立 seed/p88 提交；本窗口只完成第 1 项，其余未写代码。
S11 的 `tools/dogfood_metrics.py` 仍未建（B0 已说明留到 B1 起）。

### 8.5 回滚点与终验

- 段①每片可独立 `git revert`：`8e508110` 回 trait 形态、`d496cce1` 回单文件 de-trait、
  `7549a6fe` 回 PkgText 两层、`3472dfa8` 回 PkgText+PkgMeta；`464aa7c7`（seed）与
  `01cfec55`（p88）各自独立可回退。
- 段②S10-1：`13f66aad` 红 / `fafad23e` 绿 / `f77185f6` seed / `1cd52cbc` p88；
  `git revert fafad23e` 回到 `seen` 三元组，再 `f77185f6`/`1cd52cbc` 回退即可。
- 终验（本机 macOS，`bash selfhost/check-all.sh`）：
  - `check-all: OK (9 hard gates green)`
  - gate 7 `test/pkg/run.sh` → 165 passed / 0 failed
  - gate 8 `check-ast` → 1824 passed / 0 failed / 6 skipped（含新增 B1 布置棘轮）
  - gate 9 `check-warnings` → 641 ok / 0 failed
  - gate 11 `check-docs` → OK
  - gate 12 `check-goldens-ast` → 25/25
  - gate 13 `check-seed` → OK（81 `.c` + 83 `.h`，两轮逐字节，hand-edit 负例红）
  - gate 14 security → 10 PASS / 0 EXPECTED-FAIL
  - `p88/metrics` ok（emitted C 107508）；`g1`/`g6`/`g8` 绿；`CTC_VERSION` 仍 1.2.4
  - `check-dist-install` 在本机按设计 skip（exit 77，Linux x64 专用）

## 9 B2 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `23a933d4`（B0/B1 已合入）；`CTC_VERSION` 仍 1.2.4。B2 四单元各自走
**两段提交**：①只搬移（J1），②S10 范式换血（goldens 25/25 + seed 两轮 +
p88 live pin）。全部提交在本 worktree，未 push、未 tag、未手改 bootstrap。

### 9.1 段① 搬移（J1：函数体多重集 / 生成 C 逐字节）

| 单元 | 红（test） | 绿（impl） | seed（J3） | p88（J5） | 结果 |
| --- | --- | --- | --- | --- | --- |
| Diag | `bafc4e36` | `1c428400` | `8a8c3276` | `dea7fe44` | `Diag` 1349 → 1274 + `DiagRegistry` 122 |
| ParseSupport | `60f893c6` | `732bbf06` | `32d144c3` | `7abd0c85` | `ParseSupport` 1542 → 1479 + `StdTable` 139（S10 后） |
| Driver | `ef83f645` | `23deba6f` | `1cc8274b` | `f549d9f1` | `Driver` 1616 → 1257 + `SourceScan` 420（S10 后） |
| TypeCheck（去 trait） | `6e96fbd6` | `e29e6314` | — | — | `trait TypeOps` + 单 impl → 19 个 `tc_*` 自由函数 |
| TypeCheck（拆分） | `ee80eca7` | `52fb81eb`（+`3755d04e`） | `12b73f5a` | `8377dc04` | `TypeCheck` 109 + `TypeInfer` 1206 + `TypeInitRewrite` 498（整理后） |

- **Diag**：码表（`ct_diag_code_for_error` / `ct_diag_warn_code`）搬入
  `DiagRegistry`；store（`Warn`/`DiagStore`/`Diag`/`g_diag`）留在 `Diag`。
  宿主保留两个 `pub` 原型，消费者（`ParseSupport`）仍只 import `Diag`。
- **ParseSupport**：SH-60 的两张并行数组 + `map_std_typedef` 搬入 `StdTable`；
  这是单方法搬移（trait 仍是 `SupportOps` 私有角色接口，其余 54 方法不动）。
  `StdTable` import `ParseSupport`，不反向。
- **Driver**：12 个无状态源码探针（`file_has_import` / `src_*` / `layer_wanted`）
  搬入 `SourceScan`；`Driver` 保留 command 对象、`run` 分派、`load_builtin`
  与组合根绑定。
- **TypeCheck**：先按 OO §3.1/§5.7 去 `trait TypeOps`（impl 不能跨单元，是
  拆分前置），再拆 `TypeCheck`（session + 共享 `tc_new_node/tc_fail/tc_last_error`
  + 只声明不实现的窄 facade）← `TypeInfer`（推断/装箱，含 19 个
  `static` kind helper）← `TypeInitRewrite`（初始化器/聚合重写 + 私有
  `init_text_reserve`）。上限用仓库既有的局部镜像（`TEXT_LIMIT` 在
  TypeInfer、`CAP_LIMIT`/`MAX_INIT_TEXT` 在 TypeInitRewrite，权威仍是
  `Limits.h.ct`）；backend 消费者沿用已 import 的 `TypeCheck` facade，
  SH-128 的 backend→frontend 计数保持 178/178。

**中途修正（`bd7617c3`）**：拆分初版把上限做成 `TypeCheck` 上的无参查询，
`--ir=on` 的自举树因此在 `TypeInfer.c` 差两行（LIR 打印直调 decl 的
`cname`，跨单元无参调用的 `cname` 未带 `frontend_type_` 前缀；AST 打印调用点
拼写）。改为局部 cap 镜像后，AST 与 LIR 两条路径文本一致，自举树恢复逐字节；
同时被搬的四个函数体与拆分前完全一致（不再需要“宏→查询”归一化）。

**实测布局**（行数含注释；`wc -l`）：

```text
tool/diag:    Diag 1274 <- DiagRegistry 122
tool/driver:  Driver 1257 <- SourceScan 420（S10 后）
frontend/parse: ParseSupport 1479（S10 后） <- StdTable 139（S10 后）
frontend/type: TypeCheck 109 <- TypeInfer 1206 <- TypeInitRewrite 498
```

### 9.2 段② S10（每单元一片，独立红/绿 + seed + p88）

| 片 | 红 | 绿 | seed | p88 | 内容 |
| --- | --- | --- | --- | --- | --- |
| Diag 码表 | `44009332` | `135a2857`（+`f42443a2`） | `1c6b81b0` | `22e5f36a` | 40 + 16 条 `if (strstr…)` → 两张 C 透传行表 + 一次线性查询 |
| ParseSupport | `31a01633` | `7d73651a` | `edf4876e` | `21c06d08` | 两张并行数组 → `StdRow` 行表；`char[16][64]` + 计数 → `Vec<char *>`（intern 池持有文本，`snprintf` 拷贝消失） |
| Driver | `6791c426` | `d6a953d8` | `d059cb54` | `c55b7535` | `layer_wanted` 改 `match (bi)`；8 个层文件名 → `g_layer_files[]` 表；shim 名 `snprintf` → `ct_internf` |
| TypeCheck | `67922991` | `7ee59455`（+`21fca5df`） | `523eccb1` | `543b872b` | `tc_expr_type` 的 16 段 `if (k == N_*)` → `match ((NodeKind){…})`，或臂保留成组 |

行为保持证据：每个 S10 片都跑 goldens 25/25、seed 两轮、p88 同批；Diag 片
另用 365 个 `test/ast/errors` 夹具对比 seed 与 S10 后编译器的
`--diag-codes` 输出（标准输出 + 退出码逐字节，0 处不同）；ParseSupport 片
重复同一对比（0 处不同）；Driver 片跑内建层拼接探针
`p66_io_detect/emit/empty/boundary` 与 `p65_hdr_shim`（全 exit 0）。

**保留 C 形态并写明理由**：

- `Diag` 的 `record_*` 15 个收集器不合并：它们写入不同字段组（kind/leak/
  cycle/iface），合并会重排诊断记录顺序，超出“行为等价”的可证范围；
  S10 落在本单元真正“以代码形式存在的数据”（码表）上。
- 源码探针保持无状态自由函数（S1：无状态、无多态，不造空对象）。
- `--alloc` 的 `snprintf` 写入固定 CLI 字段（`alloc_map` 是命令行值对象，
  不是构造出来的名字），保留。
- `match` 模式不能写 `#define N_*`（实测报 “wildcard match arm must be the
  last arm”），所以 kind 分派用 `NodeKind` 枚举构造子，而不是裸数字。

### 9.3 判据对照（命令均在本 worktree 实跑，终验见 9.5）

| 判据 | 结果 |
| --- | --- |
| J1 函数体多重集 | Diag/Driver 纯搬移：`sh94_split_check` → 1883 bodies, multiset identical。ParseSupport：1883 → 1883，2 个调用点函数体只改调用拼写，归一后 1883/1883 相同。TypeCheck 去 trait：归一（`tc_m(self,…)` → `self->m(…)`、`frontend::type::tc_m(recv,…)` → `recv->m(…)`）后 1883/1883 相同；拆分后 1883 个函数体逐哈希不变（上限改局部镜像后无需归一化），仅段②S10 的 `tc_expr_type` 一片按范式提交改动 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 119 mirrors / 0 drift（新单元无 cap 镜像） |
| J3 seed | `check-seed` → 86 `.c` + 88 `.h`，两轮逐字节，hand-edit 负例红 |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` 见 9.5；`check-goldens-ast` 25/25；`check-warnings` 见 9.5 |
| J5 p88 | 发射 C 107508 → 109090；`p88_metrics` 9/0；用户语料 25/25、切片 76 不变 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178 OK；`check-docs` OK；`g1`/`g6`/`g8` 绿 |
| J7 单元 | 6 个新单元各 1 个命名 main type；import 环 0；`MAX_METHODS` 未顶格；依赖单向 |
| J8 记录 | 本节；版本仍 1.2.4，未 tag/push；回滚点见 9.6 |
| S10 | 四片见 9.2；`tools/b2_layout_check.py` 的 S10 判据与负例在 `--selftest` 内 |

### 9.4 棘轮工具

`tools/b2_layout_check.py`（挂进 `check-ast` 的 SH-126 B2 段）：

- 每个声明单元必须存在并声明自己的 main type；
- 每个被钉住的函数只有一处顶层定义、落在声明的单元；
- host 不再定义被搬走的函数；scope 内 import 单向、无环；
- S10 判据：Diag 行表 / StdTable 行表 + `Vec<char *>` / `SourceScan` 的
  `match` + `g_layer_files[]` + 无 `snprintf(shimname` / TypeInfer 的
  NodeKind `match`；
- `--selftest` 6 个负例全红：缺单元、搬回宿主、反向 import、回插
  `strstr` 链、回插 `nmap_headers`、S10 链回插。

### 9.5 终验与回滚点

- 终验（本机 macOS，`bash selfhost/check-all.sh`）：见 §9.6。
- 回滚点（每片独立可回退）：
  - Diag：`git revert 1c428400` 回单文件；`8a8c3276`/`dea7fe44` 各自可退。
    S10：`git revert 135a2857` 回 if 链；`1c6b81b0`/`22e5f36a` 各自可退。
  - ParseSupport：`git revert 732bbf06` 回单文件；S10 `7d73651a` 回并行数组。
  - Driver：`git revert 23deba6f`；S10 `d6a953d8` 回 if 链/三目/snprintf。
  - TypeCheck：`git revert e29e6314` 回 trait；`52fb81eb` 回单文件；
    S10 `7ee59455` 回 if 链。
- **B2 未做项**：`Driver` 的完整 Command 拆分（`Options` 值对象 +
  `CompileCmd`/`BuildCmd`/`CheckCmd`/`ShowCmd` 独立单元）未落，本片只完成
  “源码探针拆出 + 编译命令仍由 `run` 承担”；`TypeCheck` 的 `maps **` 槽位
  指针对象化（`TypeSession`）未做。两项都按“不半搬”停在完整可编译片，
  留给 B3/B4 或 B2 续片。B3/B4 未开工。

### 9.6 终验结果（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b2`）

- `bash selfhost/check-all.sh` → exit 0，`check-all: OK (9 hard gates green)`
  - gate 1 L0：`165 passed, 0 failed`
  - gate 7 package manager：`165 passed, 0 failed`
  - gate 8 `check-ast`：`1825 passed, 0 failed, 6 skipped`（含 SH-126 B2
    布置棘轮、`p87_checker`、`p88_helpers`、`test25_unit`、`cap_path`、
    `--ir=on` 自举逐字节）
  - gate 9 `check-warnings`：`646 ok, 0 failed`
  - gate 10 semantics：OK
  - gate 11 `check-docs`：OK（4757 links / 2359 fragments / 0 dead anchor）
  - gate 12 `check-goldens-ast`：`25/25`
  - gate 13 `check-seed`：`OK (86 .c + 88 .h, two rebuild rounds byte-identical, hand-edit negative red)`
  - gate 14 security：`10 PASS, 0 EXPECTED-FAIL`
- `bash test/ast/p88_metrics.sh <HEAD ct>` → `9 passed, 0 failed`；
  `emitted_after=109048`
- `CT_LIR=0` vs `--ir=on` 自举 C 树 `diff -r`：无差异
- `g0` / `g1` / `g6` / `g8`：绿；`CTC_VERSION` 仍 1.2.4；未 push、未 tag
- `check-dist-install` 在本机按设计 skip（exit 77，Linux x64 专用）

**本批提交清单**（自下而上，`23a933d4..HEAD`，共 48 个提交）：
Diag 红/绿/seed/p88（4）→ Diag S10 红/fix/绿/seed/p88（5）→
ParseSupport 红/绿/seed/p88（4）→ ParseSupport S10 红/绿/seed/p88（4）→
Driver 红/绿/seed/p88（4）→ Driver S10 红/绿/seed/p88（4）→
TypeCheck 去 trait 红/绿（2）→ 拆分红/fix/绿/seed/p88（5）→
TypeCheck S10 红/fix/绿/seed/p88（5）→ 上限镜像修复 + 探针适配 + seed/p88（4）→
session 整理 + seed/p88（3）→ 文档/锚点/测试补链（4，含本节）。
回滚点见 §9.5。

## 10 B3 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `0b3b6179`；`CTC_VERSION` 仍 1.2.4。B3 四单元中本窗口完成三片：
**Stmt 收尾**（`parse_stmt` 按语句形态拆 17 片）、**TBuilder 的 `BuildContext`**、
**Module 的 `UnitGraph`**。每片先红后绿、独立提交；Module 的
`BuiltinLayer` / `CcCommand` 与 `Symbols` 四组窄入口未开工，按“不半搬”停在
完整可编译片。全部提交在本 worktree，未 push、未 tag、未手改 bootstrap。

### 10.1 提交链（自下而上，每片四提交）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） | 交付 |
| --- | --- | --- | --- | --- | --- |
| Stmt | `7cae2460` | `03af31f0` | `66c752aa` | `0a260de9` | `parse_stmt` 859 → 128 行 + 17 个 `ps_*` 方法 |
| TBuilder | `56beff9c` | `247005cf` | `08e89bf8` | `7cd4648b` | `struct BuildContext ctx`，删 3 个零参全局访问器 |
| UnitGraph | `a98fca98` | `1f52f173` | `b0f8ebef` | `19601756` | 新单元 `UnitGraph.h.ct`，两张单元图查询搬离 `Module` |

### 10.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| Stmt | `0b3b6179` | `python3 tools/fn_size.py --check` | 1 | `fn_size: FAIL: parse_stmt in frontend/parse/Stmt.h.ct is 859 lines (cap 150), at line 1640` |
| TBuilder | `0a260de9` | `python3 tools/b3_layout_check.py --check` | 1 | `FAIL: tbuilder: S10: TBuilder must declare \`pub struct BuildContext\``；`still reads a global through zero-argument \`tb_arena(void)\``（`tb_sym` / `tb_ty` 同形）；`must carry a \`struct BuildContext\` field`；`no longer reads its context through \`->ctx.\`` |
| UnitGraph | `7cd4648b` | 同上 | 1 | `FAIL: module: UnitGraph.h.ct is missing`；`unitgraph_reaches must have exactly one definition, found 0`；`unitgraph_cache_order ... found 0`；`Module still walks the unit table through \`self->unit_reaches\``（`self->cache_order` 同形）；`Module must call \`unitgraph_reaches()\`` |

三片的棘轮 selftest 均在绿提交后实跑通过：

- `fn_size --selftest`：151 红 / 149 绿 / 400 红 / 399 绿，原有 parse_postfix /
  lw_stmt 负例不变。
- `b3_layout_check --selftest`：7 个负例全红——缺 `BuildContext`、零参访问器
  回插、上下文未初始化、缺 `UnitGraph`、图函数搬回 `Module`、反向 import、
  回插 `self->unit_reaches`。

### 10.3 J1 / S10

**Stmt（段①搬移）**。17 个分支体逐行搬入 `StmtOps` 方法（只去一层缩进），
分支条件留在 128 行的分派体。等价判据是生成 C 而非函数体多重集：

- 基线编译器（冻结 seed）与本片编译器逐文件比对 `test/cases + test/ast +
  examples + lib` 的 1,254 个 `.ct`：退出码、stderr、`-o` 生成 C
  全部相同（`compared 1254 identical 1254 differences 0`）。
- `check-goldens-ast` 25/25；`--fixpoint-only` 两轮逐字节。
- 函数体条数 1,883 → 1,896（+17 `ps_*`，−3 零参访问器，−1 `ensure_reach`）。
  **单函数拆分必然改变多重集**，所以本片不用 `sh94_split_check` 的
  “1,883 多重集不变”判据（与 SH-127 的 `lw_one_stmt` 同口径），改用上条
  “同一输入生成 C 逐字节”。S10 适用性：分支体是 17 种语句形态，主语各异，
  不构成同主语 `else if` 链；无并行数组、无手工回滚点；对象化由“方法落点”
  本身体现，保留 C 形态的只有各分支原有的 token 判定。

**TBuilder（段② S10）**。`arena` / `sym` / `ty` 三个协作者由零参全局访问器
改为 `struct TBuilder` 内的 `struct BuildContext`，`tb_build` 从组合根一次
注入；`tb_line`/`tb_col` 与四个原本无接收者的查询 helper 改为显式接收
builder。同 1,254 语料逐字节、goldens 25/25、fixpoint 两轮。

**UnitGraph（段①搬移 + 对象化）**。`unitgraph_reaches` 与
`unitgraph_cache_order` 原样搬入新单元，以 `struct UnitGraph` 非拥有视图
为接收者；`Module` 删除 `ensure_reach` / `unit_reaches` / `cache_order` 与
`reach`/`reachcap`，两处调用点构造视图后调用自由函数。同 1,254 语料逐字节、
goldens 25/25、fixpoint 两轮。

### 10.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b3`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 1,254 文件 × 3 片，`differences 0`；`check-goldens-ast` 25/25 |
| J1 函数体 | 条数 1,883 → 1,896（见 10.3 的口径说明；被搬函数体逐字节保留） |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 119 mirrors / 0 drift |
| J3 seed | `check-seed` → `OK (87 .c + 89 .h, two rebuild rounds byte-identical, hand-edit negative red)` |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` 1,826 passed / 0 failed / 6 skipped；`check-warnings` 647 ok / 0 failed |
| J5 p88 | `p88_metrics` 9/0；`emitted_after` 109048 → 109173 → 109248 → 109511，每片同批回填 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178 OK；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿；`b3_layout_check` 2 scope 绿 + selftest 7 负例红 |
| J7 单元 | `UnitGraph` 1 个命名 main type；`b3_layout_check` 校验归属/单向/无环；`MAX_METHODS` 未顶格（Stmt 26/64） |
| J8 记录 | 本节；版本仍 1.2.4；未 push |
| S10 | TBuilder 见 10.3；Stmt/UnitGraph 的保留形态与理由见 10.3 |

### 10.5 终验与回滚点

终验（HEAD `19601756`，即本节文档提交前的代码状态；本机 macOS arm64，
`TMPDIR=/tmp/ct-sh126b3`）：

- `bash selfhost/check-all.sh` → exit 0，`check-all: OK (9 hard gates green)`
  - gate 1 L0：`4 passed, 0 failed`
  - gate 7 package manager：`165 passed, 0 failed`
  - gate 8 `check-ast`：`1826 passed, 0 failed, 6 skipped`（含 SH-126
    B0/B1/B2/B3 四段棘轮、`--ir=on` 自举逐字节）
  - gate 9 `check-warnings`：`647 ok, 0 failed`
  - gate 10 semantics：`OK (24 assertions)`
  - gate 11 `check-docs`：OK（4761 links / 2359 fragments / 0 dead anchor）
  - gate 12 `check-goldens-ast`：`25/25`
  - gate 13 `check-seed`：`OK (87 .c + 89 .h, two rebuild rounds byte-identical, hand-edit negative red)`
  - gate 14 security：`10 PASS, 0 EXPECTED-FAIL`
  - codegen quality（soft）：G1-T1 0 warnings / G2 56 / G3 逐字节，全 PASS
- `python3 tools/b3_layout_check.py --check` → `2 scope(s) split by responsibility`；
  `--selftest` 7 负例红
- `python3 tools/fn_size.py --check` → `parse_stmt 128/150`；17 个 `ps_*` ≤400
- `python3 tools/limits_sync.py --check` → 52 caps / 119 mirrors / 0 drift
- `bash selfhost/unit-name-lint.sh` → 绿；`python3 tools/layering_check.py
  --check` → 178/178 OK
- `bash test/ast/p88_metrics.sh <HEAD ct>` → `9 passed, 0 failed`；
  `emitted_after=109511`
- `g0` / `g1` / `g6` / `g8`：绿；`CTC_VERSION` 仍 1.2.4；未 push、未 tag
- `check-dist-install` 在本机按设计 skip（exit 77，Linux x64 专用）

回滚点（每片独立可退）：

- Stmt：`git revert 03af31f0` 回 859 行单函数；`66c752aa` / `0a260de9` 各自可退。
- TBuilder：`git revert 247005cf` 回三个零参访问器；`08e89bf8` / `7cd4648b` 各自可退。
- UnitGraph：`git revert 1f52f173` 回 `Module` 内的两张图；`b0f8ebef` / `19601756` 各自可退。
- 三条 seed 提交与三条 p88 提交只动 `bootstrap/` 与 `docs/history/p88_metrics.md`，可独立回退。

### 10.6 未做（下一窗口的完整片）

- **Module → `BuiltinLayer`**：**已完成**（基线 `3d80be93`，见 §10.7）。
  `struct BuiltinLayer` 持有 `unit[9]` / `live[9]` / `n`，Module 只走九个
  访问器；文件名表 + 槽位数 + Box 判定也是数据（S10）。
- **Module → `CcCommand`**：**已完成**（基线 `3d80be93`，见 §10.7）。
  `struct CcOptions` + `cc_compose()` 同时服务 `--emit-c` 建议行与默认链接行；
  驱动 stdout 夹具 `test/ast/sh126_cc_stdout.sh` 逐 token 钉住四条样本。
- **Symbols 四组窄入口**：**未开工**。`SymbolOps` 54 方法 →
  `sym_type_*` / `sym_fn_*` / `sym_scope_*` / `sym_adt_*`；调用点约 1,800 处、
  跨 30 余单元，需独立设计与逐组红证，本窗口按“不半搬”未动代码。
- **B4**：未开工（`Expr` 大函数 / `Lower` 拆 5 单元 / `EmitExpr` 抽
  `OwnershipPlanner`）。

## 10.7 B3 续片（2026-12-03，基线 `3d80be93`；状态仍 open，待 REV）

基线 `3d80be93`（B3 前两片 + 文档已合入）；`CTC_VERSION` 仍 1.2.4。本窗口补完
B3 剩余两片 **Module → `BuiltinLayer`** 与 **Module → `CcCommand`**，每片两段
（搬移/值对象 J1 + S10 范式），先红后绿、独立提交、每段独立 seed/p88。
**Symbols 四组窄入口与 B4 未开工**，按“不半搬”停在完整可编译片。
全部提交在本 worktree，未 push、未 tag、未手改 bootstrap。

### 10.7.1 提交链（自下而上，共 16 个提交）

| 片 | 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- | --- |
| BuiltinLayer | ① 搬移 | `f433d0b5` | `d179ecb9` | `1dcf986d` | `06f819b2` |
| BuiltinLayer | ② S10 | `440074b7` | `63eeb5b9` | `a9db9451` | `b9f3028f` |
| 测试适配 | — | — | `4246bb1f` | — | — |
| CcCommand | ① 搬移/值对象 | `b7550bcf` | `f5c79e3d` | `7c3201f6` | `66ba3caf` |
| CcCommand | ② S10 | （同上红证） | `4e8e9bcd` | `8b8ad0a3` | `108cca61` |
| CcCommand | ② 补漏 | — | `37b89624` | `043d93ac` | `94df4952` |

`4246bb1f` 是 `test/ast/sh120_split.sh` 的静态落点适配（槽位行与装载表从
`Module` 搬到 `BuiltinLayer`）；行为判据未变（九槽位、Str 在 String 前、
四个 UTF-16 单元、Driver 八槽位）。`37b89624` 是段②的补漏：`check-all` 的
`map_unit_shim` 抓到 `--emit-c` 建议行漏了 `<base>.shim.c`（batch 39 契约是
“建议行即执行行前缀”），`cc_options()` 恢复两种形态都收集 shim 源。

### 10.7.2 红证（T-7 格式，均为实现前首跑）

| 片/段 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| BuiltinLayer ①+② | `3d80be93` | `python3 tools/b3_layout_check.py --check` | 1 | `FAIL: builtin: BuiltinLayer.h.ct is missing`；`builtin_layer_init/add/count/unit/slot/live/... must have exactly one definition, found 0`；`S10: Module still declares builtin_units[] / builtin_live[]`；`Module must ask builtin_layer_*()` |
| BuiltinLayer ② | `d179ecb9` | 同上 | 1 | `S10: BuiltinLayer must expose builtin_layer_slot_count()/file()/is_box()`；`must carry the g_layer_files[] name table`；`still hard-codes bi == 7`（16 条） |
| CcCommand ①+② | `3d80be93` | 同上 | 1 | `FAIL: cc: CcCommand.h.ct is missing`；`cc_compose must have exactly one definition`；`S10: Module must hold struct CcOptions`；`Module must compose its cc line through cc_compose()`；`Module still spells the link output token inline` |
| CcCommand ② | `b7550bcf` 后（段①绿） | 同上 | 1 | `FAIL: cc: S10: Module still spells the link output token inline` |

`tools/b3_layout_check.py` 的 builtin scope 3 负例 + cc scope 1 负例进
`--selftest`（缺单元、回插 `builtin_units[]`、直接读 `builtins.unit[]`、
回插文件名梯子、内联 `"cc"` token），段②绿时 13 个负例全红。

### 10.7.3 J1 / S10 / 驱动 stdout 夹具

- **J1（用户语料逐字节）**：每段绿提交前用基线编译器 `/tmp/ct-sh126b3b/ct-seed`
  与本片编译器逐文件比 `test/cases + test/ast + examples + lib` 的 **1,254**
  个 `.ct`：退出码 + stderr + `-o` 生成 C 全同（每段 `differences 0`）。
  自举不动点 2 轮逐字节；`check-goldens-ast` 25/25。
- **BuiltinLayer S10**：文件名表 `g_layer_files[9]` + `builtin_layer_slot_count()`
  / `builtin_layer_file()` / `builtin_layer_is_box()` 进单元；`Module` 的九臂
  三目与 `bi == 7` 删除。保留 C 形态的只有 `int unit[9]` / `int live[9]`
  两行本身（`pub struct` 进生成头，宏不跨单元，故长度用字面量 9）。
- **CcCommand**：`--emit-c` 建议行与默认链接行共用 `struct CcOptions` +
  `cc_compose()`；选择（层 liveness、shim 根去重、产品源、shim 源）留在
  `Module.cc_options()`，顺序与转义只在 CcCommand 一份。
- **驱动 stdout 夹具**：`test/ast/sh126_cc_stdout.sh` 五条样本（plain /
  `--std=gnu99` / 层 `Vec` / 层 `Str`+`String` / `map_unit_shim` 的 shim 根
  与 shim 源），把临时目录归一为 `@OUT@` / `@SRC@` 后逐 token 比对，并断言
  只打一行、不运行 cc；基线实跑 6 passed / 0 failed，挂进 `check-ast.sh` 的
  CLI 段。`--cflags "-O1; touch /tmp/x"` 仍 exit 2 且诊断
  `compiler flags contain a shell metacharacter` 不变。

### 10.7.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b3b`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两片各 4 段，1,254 × 文件 `differences 0`；goldens 25/25 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 每段 `gen-seed.sh` 重生成；`check-seed` 两轮逐字节 + hand-edit 负例红；末版 **89 .c + 91 .h** |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` 见 §10.7.5；`check-warnings` 见 §10.7.5 |
| J5 p88 | `emitted_after` 109511 → 109827 → 109853 → 110347 → 110276 → 110274，每段同批回填；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 见 §10.7.5；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿 |
| J7 单元 | `BuiltinLayer` / `CcCommand` 各一个命名 main type；import 单向无环；`b3_layout_check` 4 scope 绿 |
| J8 记录 | 本节；版本仍 1.2.4；未 push、未 tag；回滚点见 §10.7.5 |
| S10 | BuiltinLayer 文件表 + CcCommand 值对象/单函数，见 §10.7.3 |

### 10.7.5 终验与回滚点

终验（代码 HEAD `94df4952`，即本节文档提交前的代码状态；本机 macOS arm64，
`TMPDIR=/tmp/ct-sh126b3b`）：

- `bash selfhost/check-all.sh` → exit 0，`check-all: OK (9 hard gates green)`
  - gate 1 L0 / gate 7 package manager / gate 8 `check-ast` / gate 9
    `check-warnings` / gate 10 semantics / gate 11 `check-docs` / gate 12
    goldens 25/25 / gate 13 `check-seed`（89 .c + 91 .h，两轮逐字节）/
    gate 14 security 全绿
- `python3 tools/b3_layout_check.py --check` → `4 scope(s) split by responsibility`；
  `--selftest` 13 负例红
- `python3 tools/limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift
- `bash selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16` 绿；
  `python3 tools/layering_check.py --check` 见终验原始输出
- `bash test/ast/p88_metrics.sh <HEAD ct>` → `9 passed, 0 failed`；
  `emitted_after=110274`
- `g0` / `g1` / `g6` / `g8`：绿；`CTC_VERSION` 仍 1.2.4；未 push、未 tag
- `check-dist-install` 在本机按设计 skip（exit 77，Linux x64 专用）

回滚点（每段独立可退）：

- BuiltinLayer ①：`git revert d179ecb9` 回 Module 三行并行状态；
  `1dcf986d` / `06f819b2` 各自可退。
- BuiltinLayer ②：`git revert 63eeb5b9` 回九臂三目；`a9db9451` / `b9f3028f`
  各自可退；`4246bb1f` 只动测试。
- CcCommand ①：`git revert f5c79e3d` 回 `--emit-c` 内联拼写；`7c3201f6` /
  `66ba3caf` 各自可退。
- CcCommand ②：`git revert 37b89624` 回缺 shim 源的建议行（再退
  `4e8e9bcd` 回默认链接行内联）；`8b8ad0a3` / `108cca61` / `043d93ac` /
  `94df4952` 各自可退。

### 10.7.6 仍未开工

- **Symbols 四组窄入口**：54 方法、约 1,800 调用点、跨 30 余单元；本窗口
  只完成设计与调用面盘点，未改代码。
- **B4**：`Expr` 大函数 / `Lower` 拆 5 单元 / `EmitExpr` 抽
  `OwnershipPlanner`，按批次顺序在 B3 之后。

## 11 B3 Symbols 类型组 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `89cec10e`；`CTC_VERSION` 仍 1.2.4。本窗口只做 **B3 的 Symbols 四组中第一组
`sym_type_*`**，两段齐全（①窄入口搬移 J1、②S10 行块增长器），每段先红后绿、
独立 seed/p88。**`sym_fn_*` / `sym_scope_*` / `sym_adt_*` 与 trait 私有化收尾未开工**，
按“不半搬”停在完整可编译片。全部提交在本 worktree（`issue/sh126sym`），未 push、
未 tag、未手改 bootstrap、B4 未开工。

设计与调用面盘点见 [sh126-b3-symbols-role-entries](https://github.com/samxxu/ct-governance/blob/main/docs/design/sh126-b3-symbols-role-entries.md)：
`Symbols` 状态对象不拆，`SymbolOps` 实测 **87** 方法（卡片写 54 是 SH-123 前的旧数，
本片按全量分组，不缩范围）；四组直接调用点合计 **1,449 / 41 单元**
（type 62/15、fn 200/21、scope 500/25、adt 687/33），另有 `ParseSupport` 的 26 个
facade 在单元内转发。`TypeAliasOps` 的 10 个方法不在本批范围。

### 11.1 提交链（自下而上）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| 设计 | — | `ab18ae69`（docs） | — | — |
| type ① 窄入口 | `4ac64495` | `2446869f` | `ed25baca` | `5b41ef47` |
| 设计（S10 改选） | — | `edc0edba`（docs） | — | — |
| type ② S10 | `4ec89122` | `a75a8f4a` | `232583cc` | `7c3c0e43` |

### 11.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| type ① | `89cec10e` | `python3 tools/sym_layout_check.py --check` | 1 | 19 个入口各缺 1 条 `pub` 原型 + 1 条定义（38 条）；`FAIL: ...: type still calls `sym->find_type(`; use `sym_type_find(...)` 等 62 条直接调用点；`sym_layout: FAIL (100 finding(s))` |
| type ② | `edc0edba` | 同上 | 1 | `S10: sym_rows_ensure must have exactly one definition, found 0`；`S10: ensure_type_capacity must grow through sym_rows_ensure()`；五个 `ensure_*_capacity` 各 3 条（未走增长器 + 仍内联 `realloc(`/`memset(`）；`sym_layout: FAIL (16 finding(s))` |

棘轮 selftest 在绿提交后实跑：**9 个负例全红 + 干净副本绿**——删入口定义、错路由、
重复入口、直接调用回插、删原型、入口复制到别的单元、S10 内联 `realloc`、
S10 共享增长器改名、S10 绕开增长器。红提交本身只含 `tools/sym_layout_check.py`
与 `check-ast.sh` 的挂点（S10 红提交只改工具），不含源码。

### 11.3 J1 / S10

**type ①（窄入口搬移）**。`Symbols.h.ct` 增加 19 个 `pub` 原型 + 19 个转发定义
（每个取 `struct Symbols *self`，体内 `return self->method(...)`；void 同形），
62 个直接调用点改为 `frontend::sym::sym_type_*(sym, ...)`；`ParseSupport` 的
`add_type` / `ns_decl_name` / `ns_decl_text` / `resolve_type` 四个 facade 只改
体内转发，`sup->...` 调用点不变。19 个原方法体一个字未改，入口只做转发。

- 1,254 个用户语料（`test/cases + test/ast + examples + lib`）用冻结 seed 编译器
  与本片编译器逐文件比退出码、stderr、`-o` 生成 C：`compared 1254 identical 1254
  differences 0`。
- `check-goldens-ast` 25/25（`CT_C_BOUNDARY=allow`）；两轮自举 fixpoint
  `diff -r` 无差异。
- 函数体口径：本片不是纯搬移，新增 19 个入口体、原方法体不变；与 B3 的
  Stmt/TBuilder/UnitGraph 同口径，用“同一输入生成 C 逐字节”作 J1，不用
  `sh94_split_check` 的 1,883 多重集不变（会因新增入口必然变化）。

**type ②（S10 行块增长器）**。五个 `ensure_*_capacity`（`types` / `bares` /
`aliases` / `taliases` / `gtaliases`）只差行类型与初始容量；抽
`static int sym_rows_ensure(void **rows, int *cap, int need, int size, int initial)`，
五处只留“调用 + OOM 消息”。与 `TModule` 的 `tir_reserve` 同形：`need <= cap`
直接返回，从初始容量倍增到 `CAP_LIMIT`，超上限或 `realloc` 失败返回 -1，新行
`memset` 零，成功后才写回 `*rows`/`*cap`。错误消息、上限、零初始化、容量序列均不变。

**保留 C 形态并写理由**：`add_alias` / `add_bare_type` 的线性去重保留（表小、顺序
决定“先到先得”，换哈希会改判定顺序）；`tindex` 开放寻址保留（它是查询加速结构，
不是分派链）。曾考虑把 `ns_decl_name`/`resolve_type`/`type_target_of` 的缓冲区版本
并入池文本版本，但 `resolve_type_text` 对 ambiguous bare export 返回裸名，而
`resolve_type` 必须失败并给 “both ... namespaces” 诊断；两者不等价，按 S10 行为
等价口径放弃，已在设计 §6.2 写明。

### 11.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126sym`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 1,254 文件，`differences 0`；goldens 25/25；自举 fixpoint 两轮逐字节 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 两段各重生成；`check-seed` 两轮逐字节 + hand-edit 负例红；末版 **89 .c + 91 .h** |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` **1,828 passed / 0 failed / 6 skipped**；`check-warnings` **649 ok / 0 failed**；L0 4/0；pkg 165/0；semantics 20/0 |
| J5 p88 | `emitted_after` 110274 → 110350（① +76）→ 110276（② −74），每段同批回填；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿；security 10 PASS / 0 EXPECTED-FAIL |
| J7 单元 | 19 个入口只在 `Symbols.h.ct`；无新增 import/环；`sym_layout --check` 1 组绿 + 9 负例红 |
| J8 记录 | 本节；行数 `Symbols.h.ct` 4,276 → 4,368（+92：+19 原型/19 定义 + helper − 五份增长代码）；版本仍 1.2.4，未 push/tag |
| S10 | 见 11.3；`--selftest` 三条 S10 负例可独立变红 |

### 11.5 回滚点

- type ①：`git revert 2446869f` 回 62 个直接调用点 + 删入口；`ed25baca`（seed）与
  `5b41ef47`（p88）各自独立可退。
- type ②：`git revert a75a8f4a` 回五份增长代码；`232583cc`（seed）与 `7c3c0e43`
  （p88）各自独立可退。
- 设计文档提交（`ab18ae69` / `edc0edba`）只动文档，可独立回退。

### 11.6 本窗口未做（下一窗口的完整片）

- **`sym_fn_*`**：11 方法 / 200 个直接调用点 / 21 单元；含 `fn_at`(126)、
  `find_func`(29)、`fn_ptype/pdim/pann`(36)。按同两段做：①入口 + 调用点，
  ②S10（函数行/参数列的重复读取可再收）。
- **`sym_scope_*`**：30 方法 / 500 个调用点 / 25 单元；`var_at`(297)、`find_var`(111)
  为主，`last_error`(42) 与 cname 注册表随组。
- **`sym_adt_*`**：27 方法 / 687 个调用点 / 33 单元；`struct_at`(321)、
  `struct_field_at`(146)、`find_struct`(125)、`find_trait`(66)。
- **收尾**：四组全部落地后，把 `pub trait SymbolOps` 降为单元内 trait，删除消费者的
  `use SymbolOps`，棘轮 `ENABLED` 改全集。
- **B4**：未开工。

## 12 B3 Symbols 函数组 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `8c08fe76`（类型组已落）；`CTC_VERSION` 仍 1.2.4。本窗口完成
**B3 Symbols 第二组 `sym_fn_*`** 两段：①11 个窄入口 + 200 个直接调用点；
②S10 参数行查找收成 `sym_fn_param_row`。先红后绿、独立提交；**`sym_scope_*` /
`sym_adt_*` 与 trait 私有化收尾仍未开工**，B4 未开工。未 push、未 tag、未手改
bootstrap。

**seed/p88 口径说明**：函数组两段连续落地，seed 与 p88 各**合并一次**
（`6d9f14a4` / `e5aa6bb6`），不按段再拆；类型组是逐段独立 seed/p88（§11）。
两组的口径差异在此登记，供 REV 判断是否要求补拆。

### 12.1 提交链（自下而上）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| fn ① 窄入口 | `58763200` | `1e25d7c4` | `e5aa6bb6`（两段合并） | `6d9f14a4`（两段合并） |
| fn ② S10 参数行 | `7d3b8f45` | `9a7e3a60` | 同上 | 同上 |

### 12.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| fn ① | `8c08fe76` | `python3 tools/sym_layout_check.py --check` | 1 | 11 个入口各缺原型/定义（22 条）+ 199 条直接调用点；`sym_layout: FAIL (221 finding(s))` |
| fn ② | `1e25d7c4` | 同上 | 1 | `S10: sym_fn_param_row must have exactly one definition, found 0`；`fn_ptype`/`fn_pdim`/`fn_pann` 各 2 条（未走 helper + 仍内联 `rows.at(`）；`sym_layout: FAIL (7 finding(s))` |

`--selftest` 末版 **11 个负例全红 + 干净副本绿**（类型组 9 + 函数组 2）。

### 12.3 J1 / S10

- **fn ①（窄入口）**：`Symbols.h.ct` 加 11 个 `pub` 原型 + 11 个转发定义；
  200 个直接调用点改 `frontend::sym::sym_fn_*(sym, ...)`；`ParseSupport` 的
  `find_func` / `ensure_fn_capacity` / `fn_at` / `fn_pann` / `fn_set_param`
  五个 facade 只换体内转发。`TBuilder` 的 `tb->ctx.sym->find_func` 按完整接收者
  改写为 `sym_fn_find(tb->ctx.sym, ...)`；`Emitter.h.ct` 注释里的旧拼写恢复，
  不把注释当代码改。11 个原方法体不变。
- **fn ②（S10 参数行）**：`fn_ptype`/`fn_pdim`/`fn_pann` 三份逐行相同的
  `fn_at -> pset->rows.at(k)` 查找抽成
  `static struct FnParam *sym_fn_param_row(struct Symbols *self, int fi, int k)`；
  三个读取器只保留字段投影，缺失位置仍回答 `""` / `0`。
- 每段：1,254 用户语料逐文件退出码/stderr/生成 C 全同（`differences 0`）、
  goldens 25/25、两轮自举 fixpoint 无差异；seed 两轮逐字节 + hand-edit 负例红。

### 12.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126sym`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 1,254 文件，`differences 0`；goldens 25/25；fixpoint 两轮逐字节 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 末版 `check-seed` → **89 .c + 91 .h**，两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` 1,828 passed / 0 failed / 6 skipped；`check-warnings` 649 ok / 0 failed；L0 4/0；pkg 165/0；semantics 20/0 |
| J5 p88 | `emitted_after` 110276 → 110314（+38：11 入口 +44，参数行 helper 净 −6）；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿；security 10 PASS / 0 EXPECTED-FAIL |
| J7 单元 | 11 个入口只在 `Symbols.h.ct`；无新增 import/环；`sym_layout --check` type+fn 两组绿，pending scope/adt |
| J8 记录 | 本节；`Symbols.h.ct` 4,368 → 4,441（+73：11 原型/11 定义 + helper − 三份查找）；版本仍 1.2.4，未 push/tag |
| S10 | 见 12.3；`--selftest` 两个函数组 S10 负例可独立变红 |

### 12.5 回滚点

- fn ①：`git revert 1e25d7c4` 回 200 个调用点 + 删 11 入口。
- fn ②：`git revert 9a7e3a60` 回三份参数行查找。
- seed `e5aa6bb6` 与 p88 `6d9f14a4` 各自独立可退（注意 seed 同时覆盖两段）。
- 类型组回滚点见 §11.5，不受本组影响。

### 12.6 仍未开工

- `sym_scope_*`：30 方法 / 500 直接调用点 / 25 单元（`var_at` 297、`find_var` 111、
  `last_error` 42、cname 注册表）。
- `sym_adt_*`：27 方法 / 687 调用点 / 33 单元（`struct_at` 321、
  `struct_field_at` 146、`find_struct` 125、`find_trait` 66）。
- 收尾：四组落地后把 `pub trait SymbolOps` 降为单元内 trait、删除消费者的
  `use SymbolOps`；`ENABLED` 改全集。
- B4 未开工。

## 13 B3 Symbols 作用域组 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `50d6de9b`（type/fn 两组已落）；`CTC_VERSION` 仍 1.2.4。本窗口完成
**B3 Symbols 第三组 `sym_scope_*`** 两段：①30 个窄入口 + 500 个直接调用点；
②六处变量行查找收成 `sym_scope_var_row`。先红后绿、独立提交、独立 seed/p88。

### 13.1 提交链（自下而上）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| scope ① 窄入口 | `5e9efc86` | `f9961a60` | `75a4c9dc` | `40d6be02` |
| scope ② S10 行查找 | `68ae9d2a` | `1bb6580a` | `c4d99f42` | `9343f2cb`（pin 不变） |

### 13.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| scope ① | `50d6de9b` | `python3 tools/sym_layout_check.py --check` | 1 | 30 个入口各缺原型/定义（60 条）+ 500 条直接调用点；`sym_layout: FAIL (560 finding(s))` |
| scope ② | `40d6be02` | 同上 | 1 | `S10: sym_scope_var_row must have exactly one definition, found 0`；六个读取器各 2 条（未走 helper + 仍内联 `self->find_var(`）；`sym_layout: FAIL (13 finding(s))` |

`--selftest` 末版 **20 个负例全红 + 干净副本绿**（scope 贡献入口缺失/直接调用回插、
S10 helper 缺失/内联查找 4 条）。

**棘轮口径修正（供 REV 判）**：`Symbols::fail` / `Symbols::last_error` 与
`ParseSupport::fail` / `Memory::last_error` 同名。启用 scope 后，原“任意接收者”
判据会把 203 处 `self->fail(`、3 处 `self->mem->last_error(` 误判为直接调用
（`fail` 另有 978 处 `self->sup->fail` 是 ParseSupport facade，不属 Symbols）。
棘轮改为：这两个名字只认符号表接收者（`sym`/`csym`/`*->sym`）；
其余 85 个方法名仍按任意接收者判红。另补“入口定义不得出现在别的单元”的
机械检查（此前只靠 `self->find_type` 的调用检测间接抓到）。

### 13.3 J1 / S10

- **scope ①（窄入口）**：`Symbols.h.ct` 加 30 个 `pub` 原型 + 30 个转发定义；
  500 个直接调用点改 `frontend::sym::sym_scope_*(sym, ...)`；`ParseSupport` 的
  `declare_var` / `push_scope` / `pop_scope` 三个 facade 只换体内转发。
  30 个原方法体一字未改。`Symbols.h.ct` 4,441 → 4,627 行（+186）。
- **scope ②（S10 行查找）**：`is_const_name` / `var_cname` / `var_cname_text` /
  `var_ambiguous` / `var_type` / `var_type_text` 共用的
  `find_var -> var_at` 抽成 `static struct Var *sym_scope_var_row(
  struct Symbols *self, const char *name)`；缺失名字仍回答 -1 / 0 / 空指针，
  `snprintf` 截断判定不变。`Symbols.h.ct` 4,627 → 4,633 行（+6）。
- 每段：1,254 用户语料逐文件退出码/stderr/生成 C 全同（`differences 0`）、
  两轮自举 fixpoint 无差异；seed 两轮逐字节 + hand-edit 负例红。

### 13.4 判据对照（本机 macOS arm64；`TMPDIR=/private/tmp/ct-sh126sym2`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 1,254 文件，`differences 0`；goldens 25/25；fixpoint 两轮逐字节 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 两段各重生成；末版 `check-seed` 89 .c + 91 .h，两轮逐字节 + 负例红 |
| J4 硬门 | 本片未单跑 check-all；收尾后的整批终验见 §15.2（check-all 9、check-ast 1,828/0/6、warnings 649/0），覆盖本组 |
| J5 p88 | `emitted_after` 110314 → 110434（① +120：30 个入口的 4 行定义）→ 110434（② 净 0）；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿 |
| J7 单元 | 30 个入口只在 `Symbols.h.ct`；无新增 import/环；`sym_layout --check` 三组绿 |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag，未手改 bootstrap |

### 13.5 回滚点

- scope ①：`git revert f9961a60` 回 500 个直接调用点 + 删 30 入口；`75a4c9dc`
  （seed）与 `40d6be02`（p88）各自独立可退。
- scope ②：`git revert 1bb6580a` 回六处行查找；`c4d99f42`、`9343f2cb` 独立可退。

## 14 B3 Symbols ADT 组 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `9343f2cb`（scope 组已落）；`CTC_VERSION` 仍 1.2.4。本窗口完成
**B3 Symbols 第四组 `sym_adt_*`** 两段：①27 个窄入口 + 687 个直接调用点；
②三份接收者归一收成 `sym_adt_recv_key`。

### 14.1 提交链（自下而上）

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| adt ① 窄入口 | `d30cb4b5` | `c840f509` | `417bd66e` | `5cbd343b` |
| adt ② S10 接收者 | `47a57e79` | `a1899919` | `fe252b45` | `c5c48e2b` |

### 14.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| adt ① | `9343f2cb` | `python3 tools/sym_layout_check.py --check` | 1 | 27 个入口各缺原型/定义（54 条）+ 687 条直接调用点；`sym_layout: FAIL (741 finding(s))` |
| adt ② | `5cbd343b` | 同上 | 1 | `S10: sym_adt_recv_key must have exactly one definition, found 0`；三个派发读取器各 2 条（未走 helper + 仍内联 `strncmp(base, "struct ", 7)`）；`sym_layout: FAIL (7 finding(s))` |

### 14.3 J1 / S10

- **adt ①（窄入口）**：`Symbols.h.ct` 加 27 个 `pub` 原型 + 27 个转发定义；
  687 个直接调用点（33 单元）改 `frontend::sym::sym_adt_*(sym, ...)`；
  `ParseSupport` 的 `add_struct` / `add_trait` / `method_trait_amb_text`
  三个 facade 只换体内转发。27 个原方法体一字未改。
  `Symbols.h.ct` 4,633 → 4,801 行（+168）。
- **adt ②（S10 接收者归一）**：`method_trait` / `method_trait_text` /
  `method_trait_amb_text` 三份逐行相同的“去 `struct ` 前缀、跳过前导空格、
  去尾部 `*`、intern”抽成
  `static const char *sym_adt_recv_key(struct Symbols *self, const char *stype)`；
  分配失败仍分别回答 -1（`fail("out of memory")`）与空指针。
  `Symbols.h.ct` 4,801 → 4,798 行（-3）。
- 每段：1,254 用户语料逐文件全同（`differences 0`）、goldens 25/25、
  两轮 fixpoint 无差异；seed 两轮逐字节 + hand-edit 负例红。

### 14.4 判据对照（本机 macOS arm64；`TMPDIR=/private/tmp/ct-sh126sym2`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 1,254 文件，`differences 0`；goldens 25/25；fixpoint 两轮 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 末版 89 .c + 91 .h，两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | 本片未单跑 check-all；收尾后的整批终验见 §15.2（check-all 9、check-ast 1,828/0/6、warnings 649/0），覆盖本组 |
| J5 p88 | `emitted_after` 110434 → 110542（① +108：27 个入口）→ 110521（② -21）；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿 |
| J7 单元 | 27 个入口只在 `Symbols.h.ct`；无新增 import/环；`sym_layout --check` 四组绿 |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag，未手改 bootstrap |

### 14.5 回滚点

- adt ①：`git revert c840f509` 回 687 个直接调用点 + 删 27 入口；
  `417bd66e`（seed）与 `5cbd343b`（p88）各自独立可退。
- adt ②：`git revert a1899919` 回三份接收者归一；`fe252b45`、`c5c48e2b` 独立可退。

## 15 B3 Symbols 收尾（trait 私有化）DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

四组窄入口全部落地后，本窗口完成收尾：`pub trait SymbolOps` →
`trait SymbolOps`。`TypeAliasOps` 是独立的 pub 角色 trait，B3 不动。

| 片 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| 收尾 | `89097b57` | `680fcfe1` | `474cf536` | `212560b2` |

红证：baseline `c5c48e2b`，`python3 tools/sym_layout_check.py --check` →
`sym_layout: FAIL: SymbolOps must be unit-internal once all four groups are
narrowed: drop `pub` from the trait`，exit 1，`FAIL (1 finding(s))`。

私有化探针（不进提交）：在 `Parser.h.ct` 临时写回 `sym->find_var("x")` 后，
生成 C 编译期因 `struct frontend_sym_SymbolOps_vtbl` 不再导出而失败——
跨单元方法面确实被收回，而不是仅改一遍源码拼写。
consumer 侧没有 `use SymbolOps`（全仓只在 `Symbols.h.ct` 的 struct mixin
`} use SymbolOps, TypeAliasOps;` 出现），因此无可删除项。

p88：trait 私有化改变 vtable 发射形态，`emitted_after` 110521 → 110615
（+94）；用户语料 1,254 文件、goldens、自举两轮与 seed 两轮不变。

### 15.1 Symbols 四组总表（本批完成）

| 组 | 段① | 段② | 入口 | 调用点 | 单元 |
| --- | --- | --- | ---: | ---: | ---: |
| `sym_type_*` | `2446869f` | `a75a8f4a` | 19 | 62 | 15 |
| `sym_fn_*` | `1e25d7c4` | `9a7e3a60` | 11 | 200 | 21 |
| `sym_scope_*` | `f9961a60` | `1bb6580a` | 30 | 500 | 25 |
| `sym_adt_*` | `c840f509` | `a1899919` | 27 | 687 | 33 |
| 收尾 | `680fcfe1` | — | — | — | — |

合计 87 个方法 / 1,449 个直接调用点 / 41 个单元，与设计 §3 的盘点一致。
`Symbols.h.ct` 4,441 → 4,798 行；`sym_layout --check` 四组绿、
`--selftest` 20 负例红；`ENABLED` 已是全集。

### 15.2 本批终验（HEAD `212560b2`，本机 macOS arm64）

`check-all: OK (9 hard gates green)`；`check-ast` 1,828 passed / 0 failed /
6 skipped；`check-warnings` 649 ok / 0 failed；goldens 25/25；
`check-seed` 89 .c + 91 .h 两轮逐字节；`p88_metrics` 9/0
（`emitted_after` 110615）；`limits_sync` 52/120/0；`unit-name-lint` 绿；
`layering_check` 178/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 绿；
security 10 PASS / 0 EXPECTED-FAIL。

### 15.3 仍未做

- **B4**：`Expr` 大函数（`TokenStream` + 优先级表）、`Lower` 拆 5 单元、
  `EmitExpr` 抽 `OwnershipPlanner`，未开工（按批次顺序在 B3 之后）。
- 本批未 push、未 tag、未改版本（仍 1.2.4）、未手改 bootstrap。

## 16 B4 Expr parse_primary DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `0f8e7125`；`CTC_VERSION` 仍 1.2.4；worktree `issue/sh126b4`。本窗口完成
B4 的**第一片**：`Expr::parse_primary` 按 primary 形态拆分，两段齐全
（①搬移 J1、②S10 诊断范式），每段先红后绿、独立 seed/p88。
**`Module::build_main`、`Lower` 拆 5 单元、`EmitExpr` 抽 `OwnershipPlanner`
未开工**，按「不半搬」停在完整可编译片。全部提交在本 worktree，未 push、
未 tag、未手改 bootstrap。

### 16.1 提交链（自下而上）

| 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| ① parse_primary 搬移 | `b0204820` | `f1bae503` | `56363cf9` | `50b0ad96` |
| ② S10 `ct_internf` | `b2a3a962` | `e9f84cc8` | `3fb3a50f` | `9fd01e00` |

两段的红提交都在实现前首跑：①改 `tools/fn_size.py`（把 `parse_primary`
纳入受控大函数、新增 `pp_*` helper 上限与四态 selftest）；②新增
`tools/b4_layout_check.py` 并挂进 `check-ast` 的 SH-126 段（primary 形状 +
S10 固定缓冲判据，四态 selftest）。红提交本身不含源码改动。

### 16.2 红证（T-7 格式，均为实现前首跑）

| 段 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| ① | `0f8e7125` | `python3 tools/fn_size.py --check` | 1 | `fn_size: FAIL: parse_primary in frontend/parse/Expr.h.ct is 1530 lines (cap 150), at line 3397` |
| ② | `50b0ad96` | `python3 tools/b4_layout_check.py --check` | 1 | `S10: pp_ident still builds a diagnostic through `snprintf`; use `ct_internf``；`pp_call` / `pp_name_value` 同形；另有 3 条 `still declares a fixed diagnostic buffer`（共 6 findings） |

①的 `--selftest` 新增 151 红 / 149 绿 / 401 `pp_*` 红 / 399 `pp_*` 绿；
②的 `--selftest` 四态：干净拆分绿、回插 `snprintf` 红、删 helper 红、
复制 helper 红。红证按 T-7 待 VERIFY/REV 签字，本节不自签。

### 16.3 拆分与 S10

**段①（搬移）。** `parse_primary` 1530 行 → 31 行分派；15 个文件级
`pp_*`（与 SH-127 的 `pf_*` 同形，static 不进生成头、不占 trait 方法面）：

| 形态 | helper | 行数 |
| --- | --- | ---: |
| `_Generic` 透传 | `pp_generic` | 54 |
| 数字/字符串字面量 | `pp_number` / `pp_string` | 39 / 27 |
| `offsetof` / `va_arg` / `$` | `pp_offsetof` / `pp_va_arg` / `pp_dollar` | 62 / 17 / 22 |
| identifier 分派 | `pp_ident` | 89 |
| 实例化/结构体静态调用 | `pp_tmpl_static` / `pp_struct_static` | 88 / 173 |
| `Qual::` 路径 | `pp_qual` | 286 |
| 调用臂 / 原子内建 | `pp_call` / `pp_atomic` | 255 / 162 |
| 变量/宏/裸函数名 | `pp_name_value` | 228 |
| 括号 / `into` 接收者 | `pp_paren` / `pp_into_self` | 28 / 11 |

各函数体是原 `if`/`else` 块的逐字搬移（只去一层缩进），分派顺序、节点构造
顺序、诊断文本与位置不变。唯一的控制流改写：`pp_qual` 在 `qf == 1`
（限定调用）时把 `qc` 交回调用者并返回 `-2`，以保持原「`Qual::fn(` 落进
同一调用臂」的路径；`pp_ident` 收到 `-2` 后按 `(__)`/变量名二选一继续。
`Expr.h.ct` 6,996 → 7,075 行。

**段②（S10）。** primary helper 内 6 处固定缓冲诊断改成
`runtime::text::ct_internf` 直出：
`pp_ident` 的类型参数取值、`pp_call` 的泛型调用/绑定位置错误、
`pp_name_value` 的 ambiguous 变量 / 泛型模板先用 / 泛型函数缺类型实参。
诊断文本、行/列、退出码不变；长名字不再被 `MAX_TEXT` 缓冲截断。

**保留 C 形态并写理由**：

- `pp_atomic` 的 `static const char *at_ints[]` 与三个 `strcmp` 名字选择
  保留：Ct `match` 的模式是 ADT 变体/常量，不吃字符串字面量；`at_ints`
  是类型判定查询表，不是同主语分派链。
- `_Generic` 的逐 token 拷入 arena 串池保留：它是字节级透传（连整数
  字形都按值重写），不是“拼名”；换 `String` 会改变池的分配顺序。
- `pp_name_value` 的 SH-114 内联源扫描保留：纯词法扫描（注释/字符串跳过、
  模板参数回看），没有并行数组或资源所有权；`v1-PH-0` 的 512 函数预算
  注释仍标在代码里。
- `pp_ident` 的 `<` / `::` / `(` 三态控制流保留：取决于 `parse_qual_path`
  的返回形态，不是同一主语的 `if/else if` 链。
- `errdefer` / `?` 不适用：primary 失败契约是返回 `-1` + `sup->fail`，
  不持有需要回滚的外部资源；`?` 只用于 Intern 的分配路径。

### 16.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b4`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 **1,254** 文件（`test/cases + test/ast + examples + lib`），基线 vs 本片逐文件比退出码 / stderr / `--emit-c` 生成 C：`compared 1254 differences 0` |
| J1 goldens | `CT_C_BOUNDARY=allow check-goldens-ast` → 25/25 |
| 自举 | 本片编译器发射自身，两轮 `diff -r -x .ctcache` 无差异 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 每段 `gen-seed.sh`；末版 **89 .c + 91 .h**，`check-seed` 两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` **1,829 passed / 0 failed / 6 skipped**；`check-warnings` **649 ok / 0 failed**；L0 4/0；pkg 165/0；semantics 24/0 |
| J5 p88 | `emitted_after` 110615 → 110711（① +96）→ 110699（② −12），每段同批回填；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` OK（4,770 links / 2,359 fragments / 0 dead anchor）；`g0`/`g1`/`g6`/`g8` 绿；security 10 PASS / 0 EXPECTED-FAIL |
| J7 棘轮 | `fn_size --check`：`parse_primary 31/150`、16 个 `pp_*` ≤400（含既有 `pp_is`）；`b4_layout_check --check` 绿 + 四态 selftest |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag；回滚点见 16.5 |
| S10 | 6 处 `snprintf` → `ct_internf`；保留形态理由见 16.3 |

### 16.5 回滚点（每段独立可退）

- 段①：`git revert f1bae503` 回 1530 行单函数（`b0204820` 的工具改动可独立
  回退）；`56363cf9`（seed）与 `50b0ad96`（p88）各自独立。
- 段②：`git revert e9f84cc8` 回固定缓冲诊断（`b2a3a962` 的工具/挂点可独立
  回退）；`3fb3a50f`（seed）与 `9fd01e00`（p88）各自独立。
- 两段的 seed 提交只动 `bootstrap/`，p88 提交只动
  `docs/history/p88_metrics.md`，互不依赖。

### 16.6 B4 仍未做（下一窗口的完整片）

- **`Module::build_main`**：1,191 行，仍只报告（`fn_size` 的 review target）。
  拆法需先把 `inputs`/`cmd`/`dirty`/`corder`/选项字段收成一个 run 上下文，
  再按「选项解析 / 内置层装载 / 单元装载 / cache 排序 / 发射 / 链接」分片；
  每一步的 `return 0|1` 契约要单独对拍。
- **`Lower` 拆 5 单元**：按 D0 §1 先做并行数组 → `Vec<HoistSlot/OwnLocal/
  ClosureBinding>`、`g_lower` → 显式 `LowerSession`，再抽 `CleanupPlanner`
  与 Expr/Stmt/Types 单元；D0 的原型已给出容量内决策序列对拍。
- **`EmitExpr` 抽 `OwnershipPlanner`**：`g_sb` 现在被 `Emitter` / `EmitShell` /
  `EmitDecl` 跨单元直接读写（`EmitHeader.h.ct` 已注明纯搬移需要
  `LModule` 化），不是单文件内的状态对象化，需先给 shell/decl 一个窄入口。
- 本窗口未做 `TokenStream` + 优先级表（B4 卡片原估的 `Expr` 形态）；本轮按
  「按职责拆大函数」优先落地 `parse_primary`，优先级表的表驱动改写仍待评估。

## 17 B4 Module::build_main DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `66bf5ac5`；`CTC_VERSION` 仍 1.2.4；worktree `issue/sh126b4b`。本窗口完成
B4 的**第二片**：`Module::build_main` 1191 行按「run 上下文 + 8 个职责阶段」拆分，
两段齐全（①搬移 J1、②S10 重复块单一实现），每段先红后绿、独立 seed/p88。
**`Lower` 拆 5 单元、`EmitExpr` 抽 `OwnershipPlanner`、`Expr` 的
`TokenStream` + 优先级表未开工**，按「不半搬」停在完整可编译片。全部提交在本
worktree，未 push、未 tag、未手改 bootstrap。

### 17.1 提交链（自下而上）

| 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- |
| ① build_main 拆分 | `2ddf98d8` | `fe6f77a7` | `48e7dc34` | `21e804bb` |
| ② S10 重复块 | `821ec25c` | `45455de2` | `8e2a6663`（含 p88） | 同左 |

两段的红提交都只改测试工具：①把 `build_main` 纳入 `tools/fn_size.py` 的受控
大函数（cap 150）、给 `br_*` 阶段 helper 加 400 行上限，并在
`tools/b4_layout_check.py` 增加 module scope（`struct BuildRun` 字段 + 8 个阶段
方法 + 分派）；②在同一工具加 S10 判据（三个重复块必须各有一处实现，阶段体
不得残留 `sbuf[4096]` / 内联状态解码）。红提交本身不含源码改动。

### 17.2 红证（T-7 格式，均为实现前首跑）

| 段 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| ① | `66bf5ac5` | `python3 tools/fn_size.py --check` | 1 | `fn_size: FAIL: build_main in frontend/module/Module.h.ct is 1191 lines (cap 150), at line 3757` |
| ① | `66bf5ac5` | `python3 tools/b4_layout_check.py --check` | 1 | `module: build_main is 1191 lines (cap 150)`；8 个 `br_*` 各 `must have exactly one method definition, found 0`；`module: struct BuildRun is missing`（19 findings） |
| ② | `fe6f77a7` | `python3 tools/b4_layout_check.py --check` | 1 | `S10 br_copy_shim/br_ar_objects/br_status_code` 各缺定义；`br_lib` 未调用三个 helper；`br_lib`/`br_emit` 仍内联拷贝；`br_lib`/`br_finish` 仍内联解码（11 findings） |

`tools/b4_layout_check.py --selftest` 末版：干净拆分绿；缺 `BuildRun` 字段、
缺阶段、阶段未分派、1191 行单体、缺三个 S10 helper 各自变红
（module 负例 7 个 + primary 负例 4 个）。`fn_size --selftest` 新增
151 红 / 149 绿 `build_main`、401 红 / 399 绿 `br_*`。红证按 T-7 待
VERIFY/REV 签字，本节不自签。

### 17.3 拆分布局（实测，`wc -l`）

```text
Module.h.ct 5,424 -> 5,498 行（+74）
  build_main          32 行（8 个阶段的分派）
  br_options         346  选项解析 + 输出目录 + nsroot + 命名空间冲突
  br_prepare          78  符号表 / diag / LIR 开关复位
  br_load_builtin     96  内置层装载 + 模板边界
  br_load_inputs      75  load_unit + Drop 可见性 + cycle + leaks + mem2 + TIR shadow
  br_lib             208  --lib：ABI 头 / 对象 / shim / ar
  br_cache           100  ns 目录检查 + 诊断 flush + shim 歧义 + cache 排序
  br_emit            153  liveness + plan + shell + 发射 + shim 拷贝 + map/model
  br_finish           61  诊断 flush + --emit-c 建议行 / 链接并运行
  br_copy_shim        38  --lib 与普通构建共用一份 shim 拷贝
  br_ar_objects       16  确定性 / 回退 ar 行共用对象列表
  br_status_code       5  子进程状态解码（三处共用）
```

`struct BuildRun` 持有 `inputs` / `ninput` / `dirty` / `cstate` / `corder` /
`cn` / `cmd` / `cmdcap` / `root_u` / `rc` 及若干标量；原 `build_main` 的
``(void)self``、函数级局部变量与 `cmd = 0; cmdcap = 0;` 一并移除。

### 17.4 J1 / S10

**段①（搬移）**。选项循环、装载、cache、发射、链接五块按原行序逐行搬入阶段
方法，唯一的控制流改写是 `return <expr>;` → `{ r->rc = <expr>; return 1; }`
（带花括号，保证非花括号 `if (x) return …;` 仍是一条语句），由 `build_main`
逐字返回 `r->rc`；`goto cmd_too_long` 留在 `br_finish`。`root_u` 从
`br_load_inputs` 的局部块移入上下文，`br_lib` 读同一字段。各阶段的
`return 0` 表示「继续下一阶段」。

- **J1 用户语料**：`test/cases + test/ast + examples + lib` 共 **1,254** 个
  `.ct`，基线编译器（`bootstrap/ct-ast` 构建的 seed）与本片编译器逐文件比
  退出码 / stderr / stdout / `build --emit-c` 生成的 C 树：
  `compared 1254 differences 0`。
- **J1 CLI 面**：25 条调用形状（`-h` / `-v` / 无输入 / 未知选项 / 默认链接 /
  `--no-line` / `--emit-c` / `--emit-map` / `--emit-model` /
  `--show-c-boundary` / `--show-io-headers` / `--alloc` / `--runtime-checks` /
  `--freestanding` / `--std` / `--cflags` / `--lib` / `--lib --emit-c` /
  `.m.ct` 输入 / 非法 `--c-boundary` / 非法 `--std` / 缺参 `--alloc` /
  `--diagnostics=json` / `--diag-codes` / `--check-level=off`）的
  rc / stdout / stderr / 产物字节 / `--lib` 归档与可执行输出全同：
  `cases 25 differences 0`。
- 自举两轮 `diff -r -x .ctcache` 无差异；`check-goldens-ast` 25/25；
  `sh126_cc_stdout.sh` 6/6。

**段②（S10）**。段①搬出来的代码里仍有三种逐字重复，S10 各收成一处：

1. `--lib` 与普通构建的 shim 拷贝块完全相同，唯一差异是「内建映射
   prologue 可以命名一个已死层单元的 shim」——收成
   `br_copy_shim(u, keep_dead_builtin)`；
2. `ar` 的确定性行（`rcsD`）与回退行（`ZERO_AR_DATE=1 … rcs`）逐字重复
   对象列表——收成 `br_ar_objects(&cmd, &cap)`；
3. 对象编译、`ar` 两处、链接共三处 `128 + (st & 0x7f)` —— 收成
   `br_status_code(st)`（free 函数：无状态，不造空对象）。

行为等价：每段都重跑 1,254 语料（`differences 0`）、25 条 CLI
（`differences 0`）、goldens 25/25、自举两轮；seed 两轮逐字节。
保留 C 形态的只有 `char sbuf[4096]` 分块拷贝本身（二进制头文件的流式拷贝，
`Vec` 不提供字节缓冲；分块大小不影响输出）与选项解析的字符串分派
（Ct `match` 不吃字符串字面量，按关键字表改写会改变 `-h`/`--version`
等早退顺序）。

### 17.5 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b4b`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 两段各 1,254 文件，`differences 0`；goldens 25/25；自举两轮逐字节 |
| J1 CLI | 25 条形状，rc/stdout/stderr/产物/可执行输出全同，`differences 0` |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 每段 `gen-seed.sh`；末版 **89 .c + 91 .h**，`check-seed` 两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | 见 §17.6 终验 |
| J5 p88 | 发射 C 110699 → 111062（① +363）→ 111021（② −41），每段同批回填；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178/178；`check-docs` 见 §17.6；`g0`/`g1`/`g6`/`g8` 绿 |
| J7 单元 | `BuildRun` 是 Module 单元内的 run 上下文（`pub`，进生成头供 trait 原型）；8 个阶段 + 3 个 S10 helper 各一处；`ModuleOps` 40 → 50 个方法（B4 前 40；8 个阶段 + 2 个 S10 方法；< 64）；无新增 import/环 |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag；回滚点见 §17.7 |
| S10 | 见 §17.4；`b4_layout_check --check` module S10 scope 绿 + 3 个负例可独立变红 |

### 17.6 终验

终验（代码 HEAD `8e2a6663`，即本节文档提交前的代码状态；本机 macOS arm64，
`TMPDIR=/tmp/ct-sh126b4b`）：

- `bash selfhost/check-all.sh` → exit 0，`check-all: OK (9 hard gates green)`
  - gate 1 L0：`4 passed, 0 failed`
  - gate 7 package manager：`165 passed, 0 failed`
  - gate 8 `check-ast`：`1829 passed, 0 failed, 6 skipped`（含 SH-126
    B0–B4 各段棘轮、`--ir=on` 自举逐字节）
  - gate 9 `check-warnings`：`649 ok, 0 failed`
  - gate 10 semantics：`OK (24 assertions)`
  - gate 11 `check-docs`：OK（4775 links / 2359 fragments / 0 dead anchor）
  - gate 12 `check-goldens-ast`：`25/25`
  - gate 13 `check-seed`：`OK (89 .c + 91 .h, two rebuild rounds byte-identical, hand-edit negative red)`
  - gate 14 security：`10 PASS, 0 EXPECTED-FAIL`
  - codegen quality（soft）：G1-T1 0 warnings / G2 56 / G3 逐字节，全 PASS；
    acceptance probes 20 pass / 0 regression
- `python3 tools/fn_size.py --check` → `build_main 32/150`；11 个 `br_*` ≤346
- `python3 tools/b4_layout_check.py --check` → primary 15 helper + module 8 阶段；
  `--selftest` 11 个负例红 + 干净副本绿
- `python3 tools/limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift
- `python3 tools/sym_layout_check.py --check` → 4 组窄入口、0 直接调用点；
  `b2_layout_check` / `b3_layout_check` 各 4 scope 绿
- `bash selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16` 绿；
  `python3 tools/layering_check.py --check` → 178/178 OK
- `bash test/ast/p88_metrics.sh <HEAD ct>` → `9 passed, 0 failed`；
  `emitted_after=111021`；切片仍 76
- `g0` / `g1` / `g6` / `g8`：绿；`CTC_VERSION` 仍 1.2.4；未 push、未 tag
- `check-dist-install` 在本机 skip（无 Linux 产物；Linux x64 专用）

### 17.7 回滚点（每段独立可退）

- 段①：`git revert fe6f77a7` 回 1191 行单函数（`2ddf98d8` 的工具改动可独立
  回退）；`48e7dc34`（seed）与 `21e804bb`（p88）各自独立。
- 段②：`git revert 45455de2` 回三份重复块（`821ec25c` 的工具改动可独立
  回退）；`8e2a6663`（seed + p88）独立可退。
- 两段的 seed 提交只动 `bootstrap/`，p88 提交只动
  `docs/history/p88_metrics.md`。

### 17.8 B4 仍未做（下一窗口的完整片）

- **`Lower` 拆 5 单元**：按 D0 §1 先做并行数组 → `Vec<HoistSlot/OwnLocal/
  ClosureBinding>`、`g_lower` → 显式 `LowerSession`（含两个行为修正点：
  固定上限静默拒绝、两个会话共享单例；每点单独红绿），再抽
  `CleanupPlanner` 与 Expr/Stmt/Types 单元。本窗口未动 `Lower` 源码。
- **`EmitExpr` 抽 `OwnershipPlanner`**：`g_sb` 仍被 `Emitter` / `EmitShell` /
  `EmitHeader` / `EmitDecl` / `EmitExpr` 跨单元直接读写（232 处），需先给
  shell/decl 一个窄入口。本窗口未动。
- **`Expr` 的 `TokenStream` + 优先级表**：卡片原估的形态；`parse_primary`
  已按 primary 形态拆分（§16），优先级表驱动改写仍待评估。
- **`Lower`/`EmitExpr` 的 `S10` 与 `S11` 棘轮**：尚未建立。

## 18 B4 Lower 行表/会话 + EmitExpr g_sb 窄入口 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `320d88e6`；`CTC_VERSION` 仍 1.2.4；worktree `issue/sh126b4c`。本窗口完成
B4 的两片 Lower 与 EmitExpr 的第一步，每片先红后绿、独立 seed/p88：

1. **Lower 行表与容量**：八组定长并行数组 → 6 个行记录 + `Vec`，清理序列
   `int ids[64]` → `Vec<int>`，到 64/256 的静默拒绝删除（D0 行为修正点一）；
2. **LowerSession**：`static struct Lower g_lower` → 每个 LModule 持有
   `struct LowerSession`（新单元 `backend/lir/LowerSession.h.ct`），行表退到
   私有表指针（D0 行为修正点二）；
3. **EmitExpr g_sb 窄入口**：`g_sb` 改为 EmitExpr 单元私有，Shell / Decl /
   Host 的 18 处直接读写改走 `sb_begin` / `sb_clear` / `sb_reset`。

**`Lower` 拆 5 单元只完成 1/5**：本窗口落了 `LowerSession`；`LowerTypes` /
`LowerExpr` / `LowerStmt` / `CleanupPlanner` 未搬（它们仍在 `Lower.h.ct`，
按“不半搬”停在完整可编译片）。**`OwnershipPlanner` 未抽**：只完成它
的前置窄入口；planner 本体（把所有权决策与发射分开）留给下一窗口。

全部提交在本 worktree，未 push、未 tag、未改版本、未手改 bootstrap。

### 18.1 提交链（自下而上）

| 片 | 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- | --- |
| Lower 行表 | ① 行记录 + Vec + 容量 | `b5aa6aab` | `38958d9a` | `a9f8a49b` | `4a4cac67` |
| LowerSession | ② g_lower → 会话 | `6ffb963f` | `33b5e295` | `6fcd51d7` | `28b749be` |
| EmitExpr | ③ g_sb 窄入口（planner 前置） | `1fb819dc` | `801aecdf` | `dd158bed` | `ac1fe598` |
| closure 镜像修正 | — | （见上） | `f62f1dde` | `e2f20f07` | `31c3617f` |

两段 Lower 与 EmitExpr 片各 4 个提交；红提交只含 `tools/lower_layout_check.py`、
`test/ast/sh126_lower_caps.sh`、`tools/b4_layout_check.py` 与 `check-ast.sh`
挂点，不含源码。

> **O1/O4 修正（见 §20.3 / §20.5）**：本表的红/绿 SHA 与红证 `baseline:`
> 来自 `issue/sh126b4c` 旧链，不是当前链 `HEAD` 的祖先；当前链等价对见
> §20.3 对照表。本节及旧工具消息的 `--selftest` 计数见 §20.5。

### 18.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| Lower 行表 | `320d88e6` | `python3 tools/lower_layout_check.py --check` | 1 | `FAIL: rows: Lower still declares the parallel array h_map_te[] ...`（23 组数组 + 6 行记录缺失 + 5 个追加函数上限 + `lw_materialise`，共 48 findings） |
| Lower 行表 | `320d88e6` | `sh test/ast/sh126_lower_caps.sh <baseline ct>` | 1 | `FAIL: Lower refused the 70-owning-local function (fixed row cap)`；`lir: unit=own70 ready=0 funcs=0/1 ... cleanups=70` |
| LowerSession | `38958d9a` | `python3 tools/lower_layout_check.py --check` | 1 | `FAIL: session: .../LowerSession.h.ct is missing` |
| EmitExpr | `28b749be` | `python3 tools/b4_layout_check.py --check` | 1 | `FAIL: emit: g_sb must be unit-private ...`；`sb_begin/sb_clear/sb_reset ... found 0`；EmitShell / EmitDecl / Emitter / EmitHeader `still names g_sb` |
| closure 镜像（修正） | `ac1fe598` | `bash selfhost/check-all.sh`（gate 8） | 1 | `FAIL cap closure_bind: expected a non-zero exit`（Lower 放开上限后 LIR 路径吞掉了 emitter 的 64 绑定诊断） |

`--selftest` 在绿提交后实跑：`lower_layout_check` 5 行负例 + 4 会话负例全红、
干净副本绿；`b4_layout_check` 在原有 11 个负例上新增 5 个 emit 负例
（pub `g_sb` / 缺 `sb_begin` / decl 回插 `g_sb` / shell 绕开入口）全红。
红证按 T-7 待 VERIFY/REV 签字，本节不自签。

**会话红证的口径**：当前 CLI 没有“同进程两个 Lower 会话”的入口，D0 的
两会话对拍是在 `/tmp` 原型里观测的；本片以结构棘轮（无 `g_lower`、会话
归 LModule 所有、行表私有指针）+ selftest 负例作为红证，并在 18.3 说明
为何这足以证明旧单例的污染面被移除。

### 18.3 拆分与 S10

**Lower 行表（段①）**。`struct Lower` 的八组并行数组换成六个行记录：

| 旧并行数组 | 新记录 | 表 |
| --- | --- | --- |
| `h_map_te[256]` / `h_map_tmp[256]` | `ct_hoist_ref{te,tmp}` | `Vec<ct_hoist_ref>` |
| `h_into_ast/tmp/cat[64]` | `ct_into_slot{ast,tmp,cat}` | `Vec<ct_into_slot>` |
| `h_temp/init/kind/type/cat/blk[64]` | `ct_hoist_slot{...}` | `Vec<ct_hoist_slot>` |
| `sb_name/block/kind/prefix/own/notail/param[64]` | `ct_own_local{...}` | `Vec<ct_own_local>` |
| `p_name/prefix/kind[64]` | `ct_param_own{...}` | `Vec<ct_param_own>` |
| `cv_ci/name[64]` | `ct_closure_binding{ci,name}` | `Vec<ct_closure_binding>` |

四个追加函数（hoist / hoist_entry / into / sb）删除 `>= 64` / `>= 256`
的 `return -1`；`lw_closure_register` 保留 emitter 的同一条 64 绑定硬上限
（per-frame binding 表仍是固定 64，AST 回退报 `too many closure bindings
in one frame (limit 64)`）——这是镜像真实契约，不是静默截断。
`lw_materialise` 的输出从 `int ids[64] + n` 改为 `Vec<int> *out`，调用方
（tail / return / jump / ret / jump 语句）改为 `Vec<int>` 并 release。
`Vec` 空表不分配，释放前按 `len() > 0` 守卫。段①仍是纯数据模型变化：
用户语料生成 C 逐字节不变。

**LowerSession（段②）**。新单元 `backend/lir/LowerSession.h.ct`：

- `pub struct LowerSession` 持 `m/l`、计数器、`tmp_delta` 等运行状态；
- 六个行表是私有 `ct_*_table` 指针，表内 `Vec` 不进生成头
  （`pub struct` 内嵌 `Vec` 会把泛型实例化拉进头文件，C 侧不完整）；
- 行记录与行操作（add/lookup/entry/clear/find/标记）走 `pub` 窄函数；
- `lw_session_new` / `lw_session_free` 负责表生命周期与 `Vec.release`；
- `Lower.h.ct` 的进程级开关收进 `struct LowerConfig g_lir_config`
  （`--ir=` / `CT_LIR` 仍是全局模式，不是会话状态）；
- `struct LModule` 新增 `void *lower;`，build 时创建会话、发射缝从同一
  模块取回、`ct_lir_free` 释放；两次 build 各持独立行表。

**EmitExpr 窄入口（段③）**。`g_sb` 是 SH-102 的所有权记账（StrRetain：
method/recv 键、局部行、字段重赋值行、block 标记）。它此前是
`pub struct StrRetain g_sb;`，被 EmitShell（3）、EmitDecl（12）、Emitter（2）
直接读写。本片：

- `g_sb` 改 `static`（232 处引用中 214 处本就在 EmitExpr 内）；
- 新增三个 `pub` 入口：`sb_begin(self, method, recv)`（intern 键）、
  `sb_clear(self)`（初始化清空）、`sb_reset(self)`（body 结束归零）；
- Shell 1 处、Decl 3 处 begin + 1 处 reset、Host 1 处 clear 改走入口；
- `EmitHeader` 只改注释（它本就不访问状态）。

**保留 C 形态并写理由**：

- `h_*` / `sb_*` / `cv_*` 的行顺序保留（declaration order 决定 release 顺序，
  换哈希/重排会改判定顺序）；
- `lw_materialise` 的 defer→owned 两段顺序保留（parser 已按执行顺序排好）；
- `LowerSession` 行表用私有指针而非内嵌 `Vec`：生成头只需要前向声明，
  且两会话不会因为结构体复制共享 `ct_buf`；
- `g_sb` 是单线程发射器的记账状态，本片不引入锁/多实例；planner 化
  才是把“决策”与“发射”分开的下一步，本片不做半搬。

### 18.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b4c`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 每片 **1,254** 文件（`test/cases + test/ast + examples + lib`），前后编译器逐文件比退出码 / stdout / stderr / `--emit-c` 生成 C：三片各 `compared 1254 differences 0` |
| J1 goldens | `CT_C_BOUNDARY=allow check-goldens-ast` → 25/25（三片各跑） |
| 自举 | 每片 seed 两轮逐字节；`--ir` 自举见终验 |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift |
| J3 seed | 末版 **90 .c + 92 .h**（新增 LowerSession 单元），`check-seed` 两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | 见 §18.5 |
| J5 p88 | `emitted_after` 111021 → 113672（行表 +2651）→ 114613（会话 +941）→ 114622（窄入口 +9），每片同批回填；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿（LowerSession 1 主类型 + 6 个 `ct_*` 辅助记录）；`layering_check` 178/178 OK；`check-docs` 见 §18.5；`g0`/`g1`/`g6`/`g8` 绿 |
| J7 单元 | `LowerSession` 一个命名 main type；行记录 `ct_*` 辅助；import 单向无环（layering 178/178）；`lw_*` 行函数只在 LowerSession 单元定义 |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag；回滚点见 §18.6 |
| S10 | 段①见 18.3 行表；段②会话/行表窄入口；段③ g_sb 三入口；保留形态理由见 18.3 |

### 18.5 终验

终验（HEAD `2d03c700`，即本节文档提交前的代码状态；本机 macOS arm64，
`TMPDIR=/tmp/ct-sh126b4c`）：

- `bash selfhost/check-all.sh` → exit 0，`check-all: OK (9 hard gates green)`
  - gate 1 L0：`4 passed, 0 failed`
  - gate 7 package manager：`165 passed, 0 failed`
  - gate 8 `check-ast`：**1830 passed, 0 failed, 6 skipped**（含 SH-126
    B0–B4 各段棘轮、`lower_layout_check` + 70-owning-local 探针、emit 窄入口）
  - gate 9 `check-warnings`：**650 ok, 0 failed**
  - gate 10 semantics：`OK (24 assertions)`
  - gate 11 `check-docs`：OK（4775 links / 2359 fragments / 0 dead anchor）
  - gate 12 `check-goldens-ast`：`25/25`
  - gate 13 `check-seed`：`OK (90 .c + 92 .h, two rebuild rounds byte-identical, hand-edit negative red)`
  - gate 14 security：`10 PASS, 0 EXPECTED-FAIL`
  - codegen quality（soft）：G1-T1 0 warnings / G2 56 / G3 逐字节，全 PASS
  - acceptance probes：报告项（不阻塞）
- **首次 check-all 红在 `cap closure_bind`**（gate 8）：Lower 放开 closure
  上限后 LIR 路径吞掉 emitter 的 64 绑定诊断。修正 `f62f1dde` 保留镜像上限
  （AST 回退报同一条诊断），并把它从 grow-only 清单拆进 `MIRRORED` 棘轮 +
  selftest；重跑 check-all 全绿。
- `python3 tools/lower_layout_check.py --check` → 6 行表绿；`--selftest`
  → 5 行 + 4 会话负例红
- `python3 tools/b4_layout_check.py --check` → primary / module / emit 三 scope
  绿；`--selftest` → 原 11 负例 + 5 emit 负例红
- `python3 tools/limits_sync.py --check` → 52 caps / 120 mirrors / 0 drift
- `bash selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16` 绿；
  `python3 tools/layering_check.py --check` → 178/178 OK
- `bash test/ast/p88_metrics.sh <HEAD ct>` → `9 passed, 0 failed`；
  `emitted_after=114625`；切片仍 76
- `g0` / `g1` / `g6` / `g8`：绿；`CTC_VERSION` 仍 1.2.4；未 push、未 tag
- `check-dist-install` 在本机 skip（Linux x64 专用）

### 18.6 回滚点（每片独立可退）

- Lower 行表：`git revert 38958d9a` 回八组并行数组；`b5aa6aab`（工具/探针）
  可独立回退；`a9f8a49b`（seed）与 `4a4cac67`（p88）各自独立。
- LowerSession：`git revert 33b5e295` 回 `g_lower` 单例；`6ffb963f`（工具）
  可独立回退；`6fcd51d7`（seed）与 `28b749be`（p88）各自独立。
- EmitExpr：`git revert 801aecdf` 回 `pub g_sb` 与 18 处直接读写；
  `1fb819dc`（工具）独立可退；`dd158bed`（seed）与 `ac1fe598`（p88）各自独立。

### 18.7 仍未做（下一窗口的完整片）

- **Lower 剩余 4 单元**：`LowerTypes` / `LowerExpr` / `LowerStmt` /
  `CleanupPlanner`（D0 §1 步骤③④）；本窗口只完成 `LowerSession`。
- **`OwnershipPlanner`**：本窗口只完成窄入口；planner 本体未抽。
- **`Expr` 的 `TokenStream` + 优先级表**、`Module`/`Symbols` 的剩余项不变。


## 19 B4 Lower 四单元 + OwnershipPlanner DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `2d6d1cdf`（§18 之后）；`CTC_VERSION` 仍 1.2.4；worktree
`issue/sh126b4d`，HEAD 见本节末。本窗口把 §18.7 的两项欠账做完：

1. **Lower 剩余 4 单元**：`LowerTypes` / `CleanupPlanner` / `LowerExpr` /
   `LowerStmt` 全部落盘，Lower 五单元（含 §18 的 `LowerSession`）到齐；
2. **OwnershipPlanner 本体**：`EmitExpr` 的所有权状态与决策抽入新单元
   `backend/emit/OwnershipPlanner.h.ct`，`EmitExpr` 只剩打印路径。

每片仍是**两段**（搬移 J1 逐字节 + S10 范式换血），每段先红后绿；每条红
提交的实现前首跑输出见 §19.2。全部提交在本 worktree，未 push、未 tag、
未手改 bootstrap、未改 ABI/命名/诊断。

### 19.1 提交链（自下而上，共 47 个提交：45 个代码/工具 + 2 个 docs）

| 片 | 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- | --- |
| LowerTypes | ① 单元搬移 | `259c943e` | `039bedaa` | `f5eccf7e` | `5598abf1` |
| LowerTypes | ② S10 行表 | `8ff1bbe5` | `54fbc7a6` | `58f4caf1` | `104ab2c7` |
| CleanupPlanner | ① 单元搬移 + 递归缝 | `b1f0dcee` | `ac6fa811` | `a8dd2f2a` | `33b0b62f` |
| CleanupPlanner | ② S10 链向量化 | `ed6aafb1` | `7dbafb42` | `826a3f7a` | `f961432b` |
| LowerExpr | ① 单元搬移 | `1a8b78cb` | `fdc4b8a3` | `55ae2012` | `130468ce` |
| LowerExpr | ② S10 条件文本对象 | `a82a4f39` | `e6e2b96d` | `b74996bc` | `9d9dd2f2` |
| LowerStmt | ① 单元搬移 | `3c4f2074` | `2a0d30bf` | `84c19f6d` | `15d26399` |
| LowerStmt | ② S10 intern 化 | `5e18208b` | `5ea06729` | `924e6961` | `8ca3fac4` |
| OwnershipPlanner | ① 单元搬移 | `60fe3cce` | `67139796` | `f67d67ab` | `974e0d0f` |
| OwnershipPlanner | ② S10 行表化 | `4495d4f2` | `354d6b87` | `93fc8d72` | `b873a802` |
| 收尾 | 死 import 清理 | — | `94dbd3f5` | `00d515d5` | `0a81d3a6` |
| 收尾 | 门禁/探针适配 | `95421ac9`（b4/fn_size selftest） | — | — | — |
| 收尾 | lang38 发射点路径 | — | `0aecc16d` | — | — |

> **O1 修正（见 §20.3）**：本表的红/绿 SHA 与红证 `baseline:` 来自
> `issue/sh126b4d` 旧链；当前链等价对见 §20.3 对照表。

### 19.2 红证（T-7 格式，均为实现前首跑）

| 片 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| LowerTypes ① | `2d6d1cdf` | `python3 tools/lower_layout_check.py --check` | 1 | `FAIL: units: .../LowerTypes.h.ct is missing` |
| LowerTypes ② | `039bedaa` | 同上 | 1 | 6 × `FAIL: s10: ...`（容器/owning-type 行表缺失、两处链未查表） |
| CleanupPlanner ① | `104ab2c7` | 同上 | 1 | `FAIL: units: .../CleanupPlanner.h.ct is missing` + 10 条 seam 缺失（回调字段 / 两处 `(*w->cb_*)` / 三处安装） |
| CleanupPlanner ② | `33b0b62f` | 同上 | 1 | 4 × `FAIL: s10:`（`LX_MAX_CHAIN`、`Vec<int> *out/chain`、`chain.release()`） |
| LowerExpr ① | `f961432b` | 同上 | 1 | `FAIL: units: .../LowerExpr.h.ct is missing` |
| LowerExpr ② | `130468ce` | 同上 | 1 | 12 条：四个 `lw_conds_*` 未定义 / `ct_cond_text` 缺失 / `lw_conds_put` 仍在 |
| LowerStmt ① | `9d9dd2f2` | 同上 | 1 | `FAIL: units: .../LowerStmt.h.ct is missing` |
| LowerStmt ② | `15d26399` | 同上 | 1 | 5 条：`snprintf(base` / `snprintf(recv` / 两处 `ct_internf` 缺失 / `ct_intern_len(tag, bl)` 缺失 |
| OwnershipPlanner ① | `8ca3fac4` | 同上 | 1 | `FAIL: own: .../OwnershipPlanner.h.ct is missing` |
| OwnershipPlanner ② | `974e0d0f` | 同上 | 1 | 6 条：`g_scalar_types[]` / `sb_life_prefixes[]` / 两个查询函数缺失 |

`--selftest` 末版：**5 行 + 4 会话 + 5 单元 + 4 seam + 4 own + 3 planner
S10 + 5 Lower S10** 负例全红，干净副本绿（`lower_layout_check: selftest
OK`）。

> **O4 修正（见 §20.5）**：上述计数与工具实际分组不一致；实际为
> 7 个干净副本 + 32 个负例（5 row + 4 session + 4 unit + 3 own +
> 4 own S10 + 3 seam + 9 lower S10），工具消息已按实际计数更新。`b4_layout_check --selftest`（narrow-entry 4 负例改新形状）、
`fn_size --selftest`、`limits_sync`、`unit_layout_check --selftest`、
`layering_check --selftest` 均绿。红证按 T-7 待 VERIFY/REV 签字，本节不自签。

### 19.3 拆分与 S10

**分层**（import 单向、无环；`layering_check` 178 → 175）：

```text
LowerSession -> LowerTypes -> CleanupPlanner -> LowerExpr -> LowerStmt -> Lower(host)
EmitExpr / EmitShell / EmitDecl / Emitter -> OwnershipPlanner
```

**递归缝**（CleanupPlanner 片）：Lower 的单元分层把表达式与语句切开后，
两条真实递归边——cleanup 的 defer/delete 体、match 表达式的 arm 块——无法
直接调用（会闭合 import 环）。`struct LowerSession` 增加三个回调
`cb_expr` / `cb_block_stmt` / `cb_match_arm`，宿主在 `lw_session_new` 之后
用同单元包装函数安装；两个下层单元经 `(*w->cb_*)` 间接调用。这是结构前置，
用户语料生成 C 不变；`lw_materialise` 与 `lw_expr_body` 的 3 个调用点因此
是“搬移段唯一被改写的函数体”，其余函数体逐字节搬移。

**五单元实测布局**（`wc -l`）：

| 单元 | 行数 | 导出面 |
| --- | ---: | --- |
| `Lower.h.ct`（宿主） | 2,843 | `ct_lir_*` 开关/构建/发射 + pretty writer + 会话创建 + seam 包装 |
| `LowerSession.h.ct` | 482 | 会话状态、6 张行表、seam 回调 |
| `LowerTypes.h.ct` | 1,224 | 43 个类型/拼写/结构查询 + 5 个私有 helper |
| `CleanupPlanner.h.ct` | 451 | 15 个清理入口 + 6 个私有 helper |
| `LowerExpr.h.ct` | 1,273 | 3 个表达式入口（+ S10 后 4 个 cond 入口） |
| `LowerStmt.h.ct` | 1,613 | 4 个块/语句入口 + 23 个私有语句片 |
| `OwnershipPlanner.h.ct` | 1,573 | 56 个所有权入口 + 5 个私有 helper（`g_sb` 状态在此） |
| `EmitExpr.h.ct` | 5,554 | 只剩打印路径（7,032 → 5,554） |

**S10 逐片**：

1. LowerTypes：`g_lw_container_prefixes[]`（5 前缀）+
   `lw_container_prefix()`；`g_lw_own_types[]`（String/U16String）+
   `lw_own_type_index()`——两组重复拼写收敛为行表 + 查询；
2. CleanupPlanner：scope 链 `int chain[LX_MAX_CHAIN]` → `Vec<int>`（四个
   调用方各自持有并 `release`），删掉 256 上限与 `w->aborted` 的到界拒绝；
3. LowerExpr：match 条件文本的三个裸局部 + 调用方自备增长 helper →
   `ct_cond_text` 值对象 + `lw_conds_init/append/take/free`；
4. LowerStmt：vptr 类型/接收者拼写 `snprintf` → `ct_intern_len` /
   `ct_internf`（三个 512/1024 固定缓冲消失）；
5. OwnershipPlanner：`sb_scalar_text` 的 12 条长度比较 → `g_scalar_types[]`
   行表；`sb_life_prefix_text` 的 4 条前缀比较 → `g_life_prefixes[]` +
   `sb_life_prefix_base()`。

**保留 C 形态并写理由**：

- Lower 的 kind 枚举宏（`TK_*`/`TS_*`/`LE_*`）仍按单元镜像：`#define` 不跨
  单元，且仓库既有的 `NodeKind` 只覆盖 AST 节点，不为 LIR 再造第二套枚举
  （两套镜像会漂移）；
- `lw_one_stmt` / `lw_expr_body` 的 `switch` 保留：同主语分派已经是单入口，
  改成 `match` 需要为 TIR/LIR kind 新建枚举，收益小于镜像成本；
- OwnershipPlanner 的 `StrRetain` 行数组（`name[256]` / `lname[512]` /
  字段行）不变：换成 `Vec<行记录>` 会同时改 `em_node_block` 的块收尾压缩
  逻辑（原地过滤），超出本片“行为等价”的可证范围，留给 planner 下一片；
- `lw_vptr_items` / `lw_vptr_stmts` 的输出缓冲（`items[4096]` / `stmts[8192]`）
  保留：它们是按长度写回并可显式拒绝超长初始化器的输出参数，不是拼名。

### 19.4 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b4d`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 每片都跑 **1,254** 文件（`test/cases + test/ast + examples + lib`），前后编译器逐文件比退出码 / stdout / stderr / `--emit-c` 生成 C：每片均 `compared 1254 files, differences 0`（自写对拍脚本，/tmp 一次性） |
| J1 goldens | 每片 `CT_C_BOUNDARY=allow check-goldens-ast` → **25/25** |
| J1 函数体多重集 | 搬移段：去跨单元调用拼写后与 `2d6d1cdf` 逐哈希相同（LowerTypes 片 `2050 bodies, normalized multiset identical`）；CleanupPlanner 片仅 `lw_materialise` / `lw_expr_body` / `lw_session_take` 三个 seam 函数不同（+3 包装）；S10 片按定义改对应函数 |
| J2 上限镜像 | `limits_sync.py --check` → **52 caps / 121 mirrors / 0 drift** |
| J3 seed | 每片 `gen-seed.sh` 重生成 + `check-seed` 两轮逐字节 + hand-edit 负例红；末版 **95 .c + 97 .h** |
| J4 硬门 | `check-all` 见 §19.5；`check-ast` 含新增 lower/own 棘轮 |
| J5 p88 | 每片 `emitted_after` 同批回填：114625 → 114960 → 115177 → 115528 → 115572 → 115981 → 116085 → 116484 → 116482 → 116840 → 116830 → 116820；`p88_metrics` 9/0；切片仍 76；`Emitter.h.ct` 1610 → 1611（新增 planner import 行） |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 178 → **175**（删死 import）；`fn_size` 绿（`lw_one_stmt` 67/500）；`b4_layout_check` 绿 + selftest；`sym_layout_check` 绿；`check-docs` 见 §19.5；`g0`/`g1`/`g6`/`g8` 见 §19.5 |

> **O2 修正（见 §20.4）**：“178 → 175”只写终态。§19 窗口内
> `backend->frontend` 实际走过 **180 → 182 → 183 → 187**，39 个提交超过
> 178 预算，`c1caace6` 删死 import 后才回到 175；终态通过，但“每片全绿”
> 不成立。
| J7 单元 | 每个新单元一个命名 main type（`lower_layout_check` 钉住）；import 单向无环；`MAX_METHODS` 不顶格（trait 未变） |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag；回滚点见 §19.6 |
| S10 | 五片见 §19.3；每片的 `--selftest` 负例覆盖“回插旧形态” |

### 19.5 终验

（本机 macOS arm64，`TMPDIR=/tmp/ct-sh126b4d`；本节文档提交前的代码状态为
`1f9762f6`，本文只改本节，不动源码/工具）

- `bash selfhost/check-all.sh` → **exit 0，`check-all: OK (9 hard gates green)`**
  - gate 1 L0：`4 passed, 0 failed`
  - gate 7 package manager：`165 passed, 0 failed`
  - gate 8 `check-ast`：**1830 passed, 0 failed, 6 skipped**（含 SH-126
    B0–B4 各段棘轮、`lower_layout_check` + 70-owning-local 探针、
    `b4_layout_check` 新 narrow-entry 形状、`fn_size` 新路径）
  - gate 9 `check-warnings`：**655 ok, 0 failed**
  - gate 10 semantics：OK
  - gate 11 `check-docs`：**OK**（4775 links / 2359 fragments / 0 dead anchor，
    四份历史评审的行锚点已随搬迁更新）
  - gate 12 `check-goldens-ast`：**25/25**
  - gate 13 `check-seed`：**OK (95 .c + 97 .h, two rebuild rounds
    byte-identical, hand-edit negative red)**
  - gate 14 security：`10 PASS, 0 EXPECTED-FAIL`
- `python3 tools/lower_layout_check.py --check` → 绿；
  `--selftest` → 5 row + 4 session + 5 unit + 4 seam + 4 own + 3 planner S10
  + 5 Lower S10 负例全红
- `python3 tools/b4_layout_check.py --check` → 绿；`--selftest` → 全负例红
- `python3 tools/limits_sync.py --check` → `52 caps / 121 mirrors / 0 drift`
- `python3 tools/layering_check.py --check` → `backend->frontend 175`
  （budget 178，**OK**；片前 178）
- `sh selfhost/unit-name-lint.sh selfhost/ct-ast lib/core lib/core/utf16` 绿
- `python3 tools/sym_layout_check.py --check` → 4 组收窄、0 直接调用点
- `python3 tools/fn_size.py --check` → `lw_one_stmt 67/500`、17 个
  `lw_stmt_*` ≤500、其余 tracked 均达标
- `bash test/ast/p88_metrics.sh <HEAD ct>` → **9 passed, 0 failed**；
  `emitted_after=116820`，切片仍 76，`Emitter.h.ct` 1611
- `g0` / `g1` / `g6` / `g8`：全部 exit 0（`g1`：77 cards / 77 ledger rows，
  window W2；`g6`：400 issues）
- `CTC_VERSION` 仍 **1.2.4**；未 push、未 tag、未改 bootstrap 之外的手写文件
- `check-dist-install` 在本机按设计 skip（`no artefact at
  dist/ct-linux-x64.tar.gz`，Linux x64 专用）

### 19.6 回滚点（每片独立可退）

- LowerTypes：`git revert 039bedaa` 回单文件；`f5eccf7e`/`5598abf1` 各自可退；
  S10 `git revert 54fbc7a6` 回 if 链与散落长度比较。
- CleanupPlanner：`git revert ac6fa811` 回宿主里的清理规划（seam 字段与
  包装一并回退）；S10 `git revert 7dbafb42` 回固定链数组。
- LowerExpr：`git revert fdc4b8a3`；S10 `git revert e6e2b96d` 回三裸局部。
- LowerStmt：`git revert 2a0d30bf`；S10 `git revert 5ea06729` 回 snprintf。
- OwnershipPlanner：`git revert 67139796` 回 EmitExpr 内联状态；
  S10 `git revert 354d6b87` 回两条比较链。
- 收尾：`94dbd3f5`（死 import）、`95421ac9`（门禁适配）、lang38 路径
  可各自独立回退；每片的 seed/p88 提交独立可退。

### 19.7 仍未做（下一窗口）

- **`OwnershipPlanner` 的决策 API 收敛**：本片把状态与 61 个决策/拼写
  函数搬进单元、`EmitExpr` 只读状态；OO §5.4 的单一
  `own_decide(planner, node, ctx)` 枚举入口未引入，`StrRetain` 的并行行
  数组也尚未换 `Vec<行记录>`（须同时改 `em_node_block` 的块收尾压缩）。
- **`Lower` 的剩余 S10**：`lw_expr_body` / `lw_one_stmt` 的 `switch` 分派
  未改 `match`（需为 TIR/LIR kind 建枚举，避免第二套镜像漂移）。
- **`Expr` 的 `TokenStream` + 优先级表**、`Module`/`Symbols` 收尾不变。

> §20 已闭合本节的四项欠账：`own_decide` 单一枚举入口（RETURN 处置）、
> `StrRetain` 行数组 → `Vec<行记录>`、`lw_expr_body`/`lw_one_stmt` 的
> `switch` → `match`、S11 `tools/dogfood_metrics.py` 基线；剩余 DECL /
> ASSIGN / JUMP 上下文的 `own_decide` 见 §20.8。

## 20 B4 REV O3 + S10 收尾 DEV 处置（2026-12-03，v1.2.5；状态仍 open，待 REV）

基线 `92e1ccb8`（REV 报告 HEAD）；worktree `issue/sh126b4e`；`CTC_VERSION` 仍
1.2.4。本窗口闭合 REV O3 与 §19.7 的 S10 欠账，并建立 S11 棘轮；同一窗口内
修正 O1/O2/O4 的记录口径（§20.3–§20.5）。全部提交在本 worktree，未 push、
未 tag、未改 ABI/命名/诊断、未手改 bootstrap。

### 20.1 提交链（自下而上；seed / p88 / 文档提交各自独立，按片列在表中）

| 片 | 段 | 红（test） | 绿（impl） | seed（J3） | p88（J5） |
| --- | --- | --- | --- | --- | --- |
| Lower | ① kind 视图（TStmtKind/TExprKind） | `dd634f02` | `a59a1983` | `b5cbe7d6` | `6182a21d` |
| Lower | ② `lw_one_stmt`/`lw_expr_body` switch→match | `8e1df423` | `4c233a51` | `c4c532b3` | `d5880315` |
| S11 | 棘轮工具 | `8f094874` | `7ca5e1fe` | — | — |
| O3 | ① `EmitExpr` 的 `g_sb` 走窄入口 | `b9c6f864` | `89f4441d` | `d70917c5` | `f6fa26f6` |
| O3 | ② 有状态对象 + Vec 行记录 + `own_decide` | `ddf30eb9` | `6fd1976d` | `16b0acab` | `7afa116b` |
| S11 | 基线随 O3 回填 | — | `9696cd59` | — | — |
| 记录 | O4 计数修正 / O1–O4 文档 | — | `b74fd5e9` / `4eded040` / `79367e327` | — | — |

O3 段①的红提交只改 `tools/b4_layout_check.py`；段②的红提交改
`tools/b4_layout_check.py` 与 `tools/lower_layout_check.py`。两段红提交都不含
源码。

### 20.2 红证（T-7 格式，均为实现前首跑；baseline 为当前链祖先）

| 片/段 | baseline | 命令 | 退出码 | 原始输出（节选） |
| --- | --- | --- | ---: | --- |
| Lower ① | `92e1ccb8` | `python3 tools/lower_kind_check.py --check` | 1 | `FAIL: kind: TStmtKind must be declared in TModuleTypes.h.ct`；`FAIL: kind: TExprKind must be declared ...`（2 findings） |
| Lower ② | `6182a21d` | 同上 | 1 | `FAIL: lw_one_stmt must match 'match ((TStmtKind){ .tag = s->kind })'`；`still dispatches through a switch`；`still carries case labels`；`lw_expr_body` 同形（6 findings） |
| S11 | `d5880315` | `python3 tools/dogfood_metrics.py --check` | 1 | `dogfood_metrics: FAIL (tools/dogfood_baseline.json is missing; run --write-baseline)` |
| O3 ① | `7ca5e1fe`（红提交 `b9c6f864`） | `python3 tools/b4_layout_check.py --check` | 1 | `FAIL: emit: EmitExpr still names g_sb; ...` + 17 条 `sb_* must have exactly one file-scope definition ... found 0`（18 findings） |
| O3 ② | `f6fa26f6`（红提交 `ddf30eb9`） | `python3 tools/lower_layout_check.py --check` | 1 | `FAIL: own: StrRetain ... must live in the planner unit`；`StrRetain is ... private`；`g_sb must be gone`；`own_decide must be the single decision entry`；15 × `fixed row array ... is back`；`OwnDecision`/`Vec<row>` 缺失（29 findings） |
| O3 ② | 同上 | `python3 tools/b4_layout_check.py --check` | 1 | `FAIL: emit: struct StrRetain must be the planner's private state`；`OwnershipPlanner must hold ... void *rows`；15 × `fixed StrRetain row ...`；`EmitExpr must consume own_decide`（42 findings） |

> S11 红提交 `8f094874` 的正文把 baseline 误写为 `4c233a51`；该提交的实际
> 父提交是 `d5880315`（上表的 baseline 为准）。其余红提交正文的 baseline
> 与父提交一致。

`--selftest` 在绿提交后实跑：`lower_kind_check` 8 负例红；`dogfood_metrics`
4 负例红 + 2 改进绿；`lower_layout_check` 32 负例红（5 row + 4 session +
4 unit + 3 own + 4 own S10 + 3 seam + 9 lower S10）；`b4_layout_check`
12 个 emit 负例 + 原 17 个 primary/module 负例全红。

### 20.3 O1 修正：§18/§19 的 SHA 是旧链

REV §5.2 成立。§18/§19 的表与红提交正文的 `baseline:` 来自
`issue/sh126b4c` / `issue/sh126b4d` 旧链；9/10 个 §19 红提交正文的 baseline
不是当前链 `HEAD`（`f22e888d`）的祖先，§18 表 7 个 SHA 同理。当前链的等价
提交由 `git patch-id --stable` 逐对验证相同：

| 旧链（§18/§19 记录） | 当前链（`f22e888d` 祖先） |
| --- | --- |
| `b5aa6aab` / `38958d9a`（Lower 行表） | `82bdb713` / `a73de068` |
| `6ffb963f` / `33b5e295`（LowerSession） | `066ab325` / `62eb3031` |
| `1fb819dc` / `801aecdf`（EmitExpr 窄入口） | `1fbe64c8` / `1968d87b` |
| `f62f1dde`（closure 镜像修正） | `2c8440f5` |
| `259c943e` / `039bedaa`（LowerTypes ①） | `9b0d95ad` / `bd09df3d` |
| `8ff1bbe5` / `54fbc7a6`（LowerTypes ②） | `c697f51b` / `ab592f60` |
| `b1f0dcee` / `ac6fa811`（Cleanup ①） | `444d8c06` / `0fc3900c` |
| `ed6aafb1` / `7dbafb42`（Cleanup ②） | `95ca5aed` / `86ca9aad` |
| `1a8b78cb` / `fdc4b8a3`（LowerExpr ①） | `43e388a4` / `ec22f883` |
| `a82a4f39` / `e6e2b96d`（LowerExpr ②） | `fb1dcac8` / `4d0d22e2` |
| `3c4f2074` / `2a0d30bf`（LowerStmt ①） | `fd08b115` / `4a5eb8ba` |
| `5e18208b` / `5ea06729`（LowerStmt ②） | `c7487eb2` / `c1f6392d` |
| `60fe3cce` / `67139796`（Ownership ①） | `14120cde` / `00f03e32` |
| `4495d4f2` / `354d6b87`（Ownership ②） | `efd256d7` / `69b41a16` |
| `94dbd3f5` / `95421ac9` / `0aecc16d`（收尾） | `c1caace6` / `609a466a` / `a6e6bb67` |
| `1f9762f6`（§19.5 终验 HEAD） | 无当前链等价代码提交（文档等价 `3dcc0fad`） |

**处置**：本表即 §18/§19 的当前链对照；两份旧表保留为历史记录。本窗口新增
的红证一律以当前链提交为 baseline（§20.2）。

### 20.4 O2 修正：layering 的红段

REV §7 O2 成立。Lower 五片把 `backend->frontend` 从 178 推到
**180 → 182 → 183 → 187**，连续 39 个提交超过 178 预算，收尾 `c1caace6`
删 12 行死 import 后才回到 175。§19.4 写“178 → 175”、§19.5 写“片前 178”
都省略了中间红段，**“每片全绿/独立验收”的叙述不成立**；终态 175/178 通过。

**处置**：本条只记账，不回改历史；本窗口每个绿提交后都复跑
`layering_check`（终态 `backend->frontend 175 / 178`）。后续批次把 import
清理并入“新增 import 的搬移提交”，避免再次出现跨提交红段。

### 20.5 O4 修正：selftest 计数与 §16 baseline 父提交

- `lower_layout_check --selftest` 实际是 **39 例**：7 个干净副本 + **32**
  个负例（5 row + 4 session + 4 unit + 3 own + 4 own S10 + 3 seam +
  9 lower S10）。§19.2 的 “5+4+5+4+4+3+5” 与旧工具消息
  “5+4+5+4+5” 都不准确；工具消息已改为实际计数。
- §16 的红 `baseline: 0f8e7125` 是红提交 `8785e1f8` 的**祖父**（中间隔着
  `1da2c580` 文档提交），严格“父提交”不成立；内容与红证不变，仅记录口径。

### 20.6 判据对照（本机 macOS arm64；`TMPDIR=/tmp/ct-sh126b4e`）

| 判据 | 结果 |
| --- | --- |
| J1 用户语料逐字节 | 四个绿段各 **1,254** 文件（`test/cases + test/ast + examples + lib`），前后编译器逐文件比退出码 / stderr / `build --emit-c` 生成 C：每段 `differences 0` |
| J1 goldens | `CT_C_BOUNDARY=allow check-goldens-ast` → **25/25**（O3 段②后实跑） |
| J2 上限镜像 | `limits_sync.py --check` → 52 caps / 121 mirrors / 0 drift |
| J3 seed | 每段 `gen-seed.sh`；末版 **95 .c + 97 .h**，`check-seed` 两轮逐字节 + hand-edit 负例红 |
| J4 硬门 | `check-all: OK (9 hard gates green)`；`check-ast` **1,832 passed / 0 failed / 6 skipped**；`check-warnings` **655 ok / 0 failed** |
| J5 p88 | `emitted_after` 116820 → 116821（kind 视图）→ 116865（match）→ 116925（O3 窄入口）→ **118778**（O3 S10）；`p88_metrics` 9/0；切片仍 76 |
| J6 其他 | `unit-name-lint` 绿；`layering_check` 175/178；`check-docs` OK；`g0`/`g1`/`g6`/`g8` 全部 exit 0；security 10 PASS / 0 EXPECTED-FAIL |
| J7 单元 | `TModuleTypes` 仍 1 个命名 main type + 2 个 `pub enum`；`OwnershipPlanner` 1 个 main type + 4 个私有行记录；import 无新增环；`MAX_METHODS` 未顶格 |
| J8 记录 | 本节；版本仍 1.2.4，未 push/tag；回滚点见 20.7 |
| S10 | Lower 两判别器改穷尽 `match`；OwnershipPlanner 有状态对象 + `Vec<行记录>` + `own_decide`；保留形态与理由见 20.6 |
| S11 | `tools/dogfood_metrics.py` 18 个域基线；C 风格只降、L2 只升；O3 后 `backend/emit` 的 `array_field` 23 → 13、导出的 `global_state` 3 → 0、`vec` 14 → 18、`match` 8 → 9 |

**行数**（`wc -l`）：`OwnershipPlanner.h.ct` 1,573 → 1,899（+326：窄入口
17 个 + `OwnDecision`/`own_decide` + 行记录/辅助；定长数组删除）；
`EmitExpr.h.ct` 5,554 → 5,494（-60：89 处 `g_sb` 直接读写改为入口调用、
return 决策移出）；`LowerExpr.h.ct` 1,273 → 1,304；`LowerStmt.h.ct`
1,613 → 1,638。`g_sb` 在 `backend/emit/**` 的引用数为 **0**。

**保留 C 形态并写理由**：

- `TStmtKind`/`TExprKind` 是 `NodeKind` 同形的“tag 视图”，不是第二套语义：
  变体表由 `tools/lower_kind_check.py` 从 `TS_*`/`TK_*` 编号逐值反推
  （缺口用 `UNUSED<n>`），漂移即红。`#define` 仍用于数值比较，因为
  Ct ADT 变体不能当整数常量引用；两套表示由同一棘轮绑定。
- `own_decide` 覆盖 **RETURN 处置**（原 `em_node_ret` 内联的
  `srk/smove/sretain` 分类与容器视图抑制）。`sb_decl` / `sb_assign` /
  `sb_jump_release` 等仍是“发射即决策”的入口，它们直接决定 C 语句序，
  强拆成枚举会改变发射顺序；本片不做半搬。
- 行表容量改为 `Vec` 的 grow，删除 256/128/512 的静默截断；`FldSnap`
  仍是 128 行的快照（if-merge 的既有契约），不是 `StrRetain` 的行表。
- `g_own` / `g_own_rows` 是单元私有单例（发射器单线程）；导出面仍是
  `sb_*` 窄入口 + `own_decide`，`StrRetain` 已降为私有。

### 20.7 回滚点（每片独立可退）

- Lower kind 视图：`git revert a59a1983` 回 2 个 `#define` 表；`dd634f02`
  工具可独立回退；`b5cbe7d6` / `6182a21d` 各自可退。
- Lower match：`git revert 4c233a51` 回 `switch`；`8e1df423` 工具独立；
  `c4c532b3` / `d5880315` 各自可退。
- S11：`git revert 7ca5e1fe` 删基线；`8f094874` 工具独立。
- O3 窄入口：`git revert 89f4441d` 回 `EmitExpr` 的 89 处 `g_sb`；
  `b9c6f864` 工具独立；`d70917c5` / `f6fa26f6` 各自可退。
- O3 S10：`git revert 6fd1976d` 回定长并行数组 + `g_sb`；`ddf30eb9`
  工具独立；`16b0acab` / `7afa116b` 各自可退；`9696cd59` 基线独立。

### 20.8 仍未做（下一窗口）

- `own_decide` 的其余上下文（DECL / ASSIGN / JUMP）；本片只把 RETURN
  的内联分类收进枚举，其余仍走既有 `sb_*` 入口。
- `Expr` 的 `TokenStream` + 优先级表；`Module::build_main` 的
  Command 化；`Symbols` 已收尾。
- `check-dist-install` 在本机按设计 skip（exit 77，Linux x64 专用）。

## 21 REV 收口与关闭（2026-12-03，EDITOR/REQ 落账）

### 21.1 复核链

| 批次 | 复核报告 | 结论 |
| --- | --- | --- |
| D0 / B0 | [2026-12-03-sh126-d0b0-rev.md](../../docs/reviews/2026-12-03-sh126-d0b0-rev.md) | `REV: 通过`（1 项记录层必改、3 项不阻断观察） |
| B1 | [2026-12-03-sh126-b1-rev.md](../../docs/reviews/2026-12-03-sh126-b1-rev.md) | `REV: 通过（verified）`（记录层 O1–O3） |
| B2 | [2026-12-03-sh126-b2-rev.md](../../docs/reviews/2026-12-03-sh126-b2-rev.md) | 实现与门禁通过（记录层 O1–O4；范围 O5/O6 已登记） |
| B3 Symbols | [2026-12-03-sh126-symbols-rev.md](../../docs/reviews/2026-12-03-sh126-symbols-rev.md) | 实现与门禁通过（记录层 O1–O2） |
| B4 | [2026-12-03-sh126-b4-rev.md](../../docs/reviews/2026-12-03-sh126-b4-rev.md) | 实现与门禁通过（记录层 O1–O3；S10/S11 已登记） |
| B4e / O3 / S10 / S11 | [2026-12-03-sh126-b4e-rev.md](../../docs/reviews/2026-12-03-sh126-b4e-rev.md) | 代码与门禁通过；记录层 A19/A20 见 §21.2 |

每条报告的独立复跑证据（1,254 语料、82 模块入口、seed 两轮逐字节、`check-all: OK
(9 hard gates green)`、`check-ast` 1,830–1,832 / 0 / 6、warnings 655/0、goldens 25/25、
p88 9/0、`g0`/`g1`/`g6`/`g8`）见各报告对应章节，本节不复述原始输出。

### 21.2 记录层未过的处置

- b4e 报告 A19（§20.2 计数与红证 `baseline`）已由 `003436cf`（Lower match / S11 / O3①
  baseline 校正与注记）、`4f013dfe`（提交分类补记）、`ea39945a`（去掉写死的提交总数）
  修正；§20.2 现列 19/43 的 O3 实跑计数与 S11 正文笔误。
- A20（§20 的 DEV 链 SHA 不是 replay HEAD 祖先）是环境性可追溯问题：复核已核
  `git diff --stat issue/sh126b4e HEAD` 为空，§20.3 的逐对 patch-id 全等（翻译表保留）；
  不以此改写历史 SHA。
- 结论：**代码与门禁通过；记录层差异已修正或按 §20.3 登记，不改变 A1–A18 的通过结论。**

### 21.3 剩余边界（如实登记，不阻断本条关闭）

- `own_decide` 只收 **RETURN** 处置；DECL / ASSIGN / JUMP 仍走既有 `sb_*` 入口
  （§20.6、§20.8 已写明“不做半搬”）。
- `StrRetain` 行表已 `Vec` 化；`FldSnap` 仍是 **128 行**的 if-merge 快照，是既有契约，
  不是未完成的行表（报告 §3.2）。
- `Expr` 的 `TokenStream` + 优先级表、`Module::build_main` 的 Command 化未做（§20.8）；
  `parse_primary` / `build_main` 的巨型函数风险由 SH-127 评估、未硬拆。
- `check-dist-install` 在 macOS 按设计 skip（exit 77，Linux x64 专用）。
- `parse_postfix` 的 `?` 段、探针覆盖缺口见 SH-127 报告；本条不重复。

### 21.4 状态变更

`open` → `verified`。依据：上表六份 REV 报告的独立复现 + 逐条对照；DEV 处置段
（§7–§20）保留为历史记录，§21 只落收口结论与边界。

## S11 fixed_buf/array_field 池 GB1（StmtCore.type.ct，2027-01-02，D-119/D-136）

- 范围：`selfhost/ct-ast/grammar/StmtCore.type.ct` 的 16 个 dogfood 指标命中
  （`fixed_buf` 1 + `array_field` 15）清零；对应 15 个字段改 core `Vec<int>`：
  `LabelRow.path/has`、`StmtMatchHost.yield_expr/line/col/count`、
  `StmtDefer.defer_head/tail/ids/block_err/break_base/cont_base`、
  `StmtJump.break_base/break_is_switch/cont_base`（`has` 行同时命中两项，故 16 处对应 15 个字段）。
  `const char *yield_type[16]` 不在此 16 命中内（正则不匹配无空格 `char *`），保留定长，
  避免新增 `char *` 棘轮与 const 丢弃告警；调用点改 `get`/`set`，行为不变。
- 切片红→绿（4 片，≤5 字段/片；阈值 11→6→1→0）：
  `32e9e9b50`→`30be53cf1`、`492494118`→`f8d465238`、`5c3b012f6`→`ebdf17313`、
  `4c9b1493f`→`bdd6fd19a`。
- 夹具：`test/gates/s11_grammar_fixedbuf.sh`（dogfood 同口径剥离注释/字面量后统计
  `StmtCore.type.ct` 两项，期望 0；接入 `selfhost/check-ast.sh` gate 8，`9acd7a100`）；
  终态 `sh test/gates/s11_grammar_fixedbuf.sh` → `OK (StmtCore.type.ct fixed_buf/array_field=0 <= 0)`。
- seed：`bash selfhost/gen-seed.sh` 重签 130 `.c` + 133 `.h` / 157303 行（`27698e055`）；
  `bash selfhost/check-seed.sh` → OK（两轮逐字节一致，负例全过）。
- p88：`emitted_after` 143487→143498（`5e119002a`）；`bash test/ast/p88_metrics.sh` → 9 passed / 0 failed。
- 行为：`p38_probe.sh`、`p70_return.sh`、`p84_match.sh`、`l29b5_match_expr.sh` 全绿；
  `sh195_d3_named_output.sh` → 3 golden corpora byte-identical。
- 门禁：`tools/check.sh ratchets` 全绿（charstr 6816、libc strcmp=593 realloc=17 snprintf=0、
  d2-tags B=7 C=10、ADT/trait-name 绿）；`g0/g1/g2/g4/g5/g6/g7/g8/g9` 全绿；`fmt-lock` OK；
  `ws-scope --task SH126-S11-GB1` OK（W1）；`lang73_census --check-expected` OK（25 rows）；
  `dogfood_metrics.py --check` 仍报继承项 `domain lint has no pinned baseline`（非本片引入，
  基线重 pin 留给 SH126-S11-CLOSE）。池剩余 grammar `fixed_buf=13 / array_field=28`（41）。

## S11 fixed_buf/array_field 池 GB2（ExprCore/ExprPure/ExprTypeParse，2027-01-02，D-119/D-136）

- 范围：`ExprCore.type.ct` 7 处（`ExprClosureHost.cl_stack/cl_pstart`、
  `ExprSubscriptHost.view_vi/view_cvi/view_bad`、`ExprTypesHost.try_cleanup_node/head`
  共 7 个数组字段）+ `ExprPure.type.ct` 2 处（局部 `char suf[8]`，fixed_buf+array_field 同点）
  + `ExprTypeParse.type.ct` 2 处（局部 `char apath[1024]`，同点）= **11 处**清零。
  `try_cleanup_node/head` 改 `Vec<int>` 后 `StmtDefer` 写点改 `set`，`emit/EmitterTry.type.ct`
  只读下标继续走 Vec subscript sugar（无需改 W4 文件，越界门禁绿）；`ExprPure`
  改输入切片索引；`ExprTypeParse` 改 1024 字节 `Vec<char>`（`at(0)` 传写口、`len` 作 cap、
  用完 `release`），保持 1024 截断口径。
- 切片红→绿（3 片，≤5 处/片；阈值 11→6→2→0）：
  `5589394ce`→`0e32f4cc3`、`245b8e6da`→`579652a31`、`3d4720c9b`→`c878075e1`。
- 夹具：`test/gates/s11_grammar_fixedbuf.sh` 扩展目标集为 StmtCore+ExprCore+ExprPure+
  ExprTypeParse（GB1+GB2）；终态 → `OK (GB1+GB2 fixed_buf/array_field=0 <= 0)`。
- seed：合并 origin/main（emit-B 已改 emit 四单元）后 `bash selfhost/gen-seed.sh` 重签
  130 `.c` + 133 `.h` / 158674 行（`232db3616`）；`bash selfhost/check-seed.sh` → OK
  （两轮逐字节一致，负例全过；tmp 编号随 ExprTypeParse 新增局部 Vec 全局 +1）。
- p88：`emitted_after` 144238→144252（`a5925c2c8`）；`bash test/ast/p88_metrics.sh /tmp/ctseed4`
  → 9 passed / 0 failed。
- 行为：`p38_probe.sh`、`p70_return.sh`、`p84_match.sh`、`l29b5_match_expr.sh` 全绿；
  `sh195_d3_named_output.sh` → 3 golden corpora byte-identical。
- 门禁：`tools/check.sh ratchets` 全绿（charstr 6816、libc strcmp=216 snprintf=0 realloc=17、
  d2-tags B=7 C=10、ADT/trait-name 绿）；`g0/g1/g2/g4/g5/g6/g7/g8/g9` 全绿；`fmt-lock` OK；
  `ws-scope --task SH126-S11-GB2 --range 6d4e5e17a..HEAD` OK（W1，65 changed，6 module-owned）；
  `lang73_census --check-expected` OK（25 rows）。池剩余 grammar `fixed_buf=11 / array_field=19`（30）。

## S11 fixed_buf/array_field 池 GB3（Expr.h/Stmt.h，2027-01-02，D-119/D-136）

- 范围：`Expr.h.ct` 6 处（`bind_outconv_rewrite`/`strview_rewrite` 的 `int anns[16]` ×2、
  `.ptr` 归一 `char rb[64]`、`template_expand` 的 `char one[2]`）+ `Stmt.h.ct` 5 处
  （`map_decode_str_text` 的 `char one[2]`、`parse_map_brace_init` 的 `int keys[1024]`、
  `stmt_ps_delete` 的 `char dn[160]`）= **11 处**清零。`anns`/`keys` 改 `Vec<int>`；
  `rb` 改 `Str::from_bytes` 字节视图（保留 `rn<64` 截断口径）；`one`/`dn` 改 `Vec<char>`
  （`at(0)` 传写口，`set(1,0)` 保 NUL）；`map_dup_key` 参数改 `Vec<int> *`、体内读改 `get`。
  行为不变。
- 切片红→绿（3 片，≤5 处/片；阈值 11→6→2→0）：
  `9bbb7b3f5`→`0cded8187`（切片1 5 处：Expr anns×2+rb + Stmt keys；补 `1fc69c3e0`
  修 `map_dup_key` 体内 7 处 `keys[j]`→`keys->get(j)`）、`f6b74ea91`→`27560435f`
  （切片2 4 处：Expr/Stmt `one[2]`）、`19613f238`→`62af05142`（切片3 2 处：Stmt `dn[160]`）。
- 夹具：`test/gates/s11_grammar_fixedbuf.sh` 目标集扩为 GB1+GB2+Expr.h+Stmt.h（GB1..GB3）；
  终态 → `OK (GB1..GB3 fixed_buf/array_field=0 <= 0)`。
- seed：`bash selfhost/gen-seed.sh` 重签 130 `.c` + 133 `.h` / 158788 行（`ff8c4f5bf`）；
  `bash selfhost/check-seed.sh` → OK（两轮逐字节一致，负例全过）。
- p88：`emitted_after` 144252→144363（`e3c69c3a3`）；`bash test/ast/p88_metrics.sh /tmp/ctseed4`
  → 9 passed / 0 failed。
- 行为：`p38_probe.sh`、`p70_return.sh`、`p84_match.sh`、`l29b5_match_expr.sh` 全绿；
  `sh195_d3_named_output.sh` → 3 golden corpora byte-identical。
- 门禁：`tools/check.sh ratchets` 全绿（charstr 6816、libc strcmp=216 snprintf=0 realloc=17、
  d2-tags B=7 C=10、ADT/trait-name 绿）；`g0/g1/g2/g4/g5/g6/g7/g8/g9` 全绿；`fmt-lock` OK；
  `ws-scope --task SH126-S11-GB3 --range 40549facb..HEAD` OK（W1，57 changed，2 module-owned）；
  `lang73_census --check-expected` OK（25 rows）。池剩余 grammar `fixed_buf=7 / array_field=12`（19）。

## S11 fixed_buf/array_field 池 GB4（ExprTypeText/StmtMatch/StmtSwitch/StmtLoop，2027-01-02，D-119/D-136）

- 范围：`ExprTypeText.type.ct` 6 处（`tnorm_text` / `tbase_text` / `subst_tparam_text`
  各一处 `char one[2]`，每处 fixed_buf+array_field 双命中）+ `StmtMatch.type.ct` 2 处
  （`MatchArmNs::pat_int_base` 的 `char buf[256]` 双命中）+ `StmtSwitch.type.ct` 2 处
  （`parse_switch_body` 的 `long case_lo[64]` / `case_hi[64]`）+ `StmtLoop.type.ct` 1 处
  （`parse_loop` 的 `int bounds[2]`）= **11 处**清零。`one` 改 `Vec<char>`
  （`at(0)` 传 C 写口、`set(1,0)` 保 NUL）；`buf` 改 `Vec<char>`（保留 256 截断口径、
  改名读取走 `at(0)`，折叠循环改 `get`/`set`）；`case_lo/hi` 改 `Vec<long>`、
  `bounds` 改 `Vec<int>`（读写走 `get`/`set`，保留 `ncase < 64` 口径）。行为不变。
- 切片红→绿（3 片，≤5 命中/片；阈值 11→7→3→0）：
  `f96756159`→`46e4ad851`（切片1 4 命中：ExprTypeText tnorm/tbase）、
  `146f42dc5`→`c454183dd`（切片2 4 命中：ExprTypeText subst + StmtMatch buf）、
  `524220715`→`d4c866394`（切片3 3 命中：StmtSwitch case_lo/hi + StmtLoop bounds）。
- 夹具：`test/gates/s11_grammar_fixedbuf.sh` 目标集扩为 GB1..GB4（新增 ExprTypeText/
  StmtMatch/StmtSwitch/StmtLoop）；终态 → `OK (GB1..GB4 fixed_buf/array_field=0 <= 0)`。
- seed：`bash selfhost/gen-seed.sh` 重签 130 `.c` + 133 `.h` / 158987 行（`ddccd8e11`，
  较上版 +199）；`bash selfhost/check-seed.sh` → OK（两轮逐字节一致，负例全过）。
- p88：`emitted_after` 144363→144549（`48cb811e4`）；`bash test/ast/p88_metrics.sh /tmp/ctseed4`
  → 9 passed / 0 failed。
- 行为：`p38_probe.sh`、`p70_return.sh`、`p84_match.sh`、`l29b5_match_expr.sh` 全绿；
  `sh195_d3_named_output.sh` → 3 golden corpora byte-identical。
- 门禁：`tools/check.sh ratchets` 全绿（charstr 6816、libc strcmp=216 snprintf=0 realloc=17、
  d2-tags B=7 C=10、ADT/trait-name 绿）；`ws-scope --task SH126-S11-GB4 --range 0b653e368..HEAD`
  OK（W1，70 changed，4 module-owned）；`lang73_census --check-expected` OK（25 rows，未涉 `.h.ct` 行数）。
  池剩余 grammar `fixed_buf=3 / array_field=5`（8）。

## S11 fixed_buf/array_field 池 GB5（CallSite/MapBuild/ParseSupport，2027-01-02，D-119/D-136）

- 范围：`CallSite.type.ct` 4 处（`io_names` fixed_buf 1 + `io_owner/io_known/io_line`
  array_field 3）+ `MapBuild.h.ct` 2 处（`check_static_call` 的 `char prevbuf[2]` 双命中）
  + `ParseSupport.h.ct` 2 处（`ps_map_include` 的 `char hdr[64]` 双命中）= **8 处**清零。
  `io_names` 改 `Vec<char>`（4096×64 扁平表，行宽 64，`set(nio*64+63,0)` 撑开行长、
  `at`/`copy_into` 读写）；`io_owner/io_known/io_line` 改 `Vec<int>`（`set`/`get`）；
  调用方 `Expr.h.ct` / `ParseUnit.h.ct` / `Parser.h.ct` 加 `CallSite` import 并走
  Vec 读写；`prevbuf` 改 `Vec<char>`（`at(0)` 取 NUL 终结视图）；`hdr` 改 `Vec<char>`
  （`set(n,0)` 撑出 n+1 长，保留 64 字节截断口径）。行为不变。
- 切片红→绿（2 片，≤5 命中/片；阈值 8→4→0）：
  `382b8ee69`→`79012bd1a`（切片1 4 命中：CallSite 4 处；p88 探针改为核对新声明
  `Vec<char> io_names;` 与 `nio >= 4096`）、
  `53307370c`→`7cd37c635`（切片2 4 命中：MapBuild + ParseSupport）。
- 夹具：`test/gates/s11_grammar_fixedbuf.sh` 目标集扩为 GB1..GB5（新增 CallSite.type.ct/
  MapBuild.h.ct/ParseSupport.h.ct）；终态 → `OK (GB1..GB5 fixed_buf/array_field=0 <= 0)`。
- seed：`bash selfhost/gen-seed.sh` 重签 130 `.c` + 133 `.h` / 159046 行（`d1b42e8bc`，
  较上版 +59）；`bash selfhost/check-seed.sh` → OK（两轮逐字节一致，负例全过）。
- p88：`emitted_after` 144549→144599（`74135589d`）；`bash test/ast/p88_metrics.sh
  .temp/gb5/ct-final` → 9 passed / 0 failed。
- 行为：`p38_probe.sh`、`p70_return.sh`、`p84_match.sh`、`l29b5_match_expr.sh` 全绿；
  `sh195_d3_named_output.sh` → 3 golden corpora byte-identical；`p66_io_detect/emit/empty/
  boundary`、`p65_map`、`p65_include` 全绿；io 表边界实测 4096 不同调用接受（rc=0）、
  4097 拒绝（`too many distinct calls in unit 'io_over.ct' (limit 4096)`）。
- 门禁：`tools/check.sh ratchets` 全绿；`g0/g1/g2/g4/g5/g6/g7/g8/g9` 全绿；`fmt-lock` OK；
  `ws-scope --task SH126-S11-GB5 --range 03f910391..d1b42e8bc` OK（W1，6 module-owned）；
  `lang73_census --check-expected` OK（25 rows，Expr/Parser/MapBuild 行数重 pin，`d6ed0da9c`）；
  `limits_sync --check` 0 drift；`layering_check --check` 0 forbidden；`unit-name-lint` 绿。
  grammar 池 `fixed_buf=0 / array_field=0`（0），GB1..GB5 清零；收口留给 SH126-S11-CLOSE。
