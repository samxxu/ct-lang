# 对《selfhost 大文件梳理》评审报告的评估

> 评估对象：[2026-11-30-selfhost-large-files-review.md](2026-11-30-selfhost-large-files-review.md)（REVIEW 席位，基线 `97c8ce70`）。
> 核对基线：本仓 `main`（`6f080f28` 已含该报告；行数与工作树一致）。
> 方法：逐项重算行数；用 `ct build` 实测“一个 trait 能否跨 unit 拆分”；对照
> [SH-94](../../issues/selfhost/sh94-giant-units-duplicate-constants.md) 与
> [sh94-m1-core-layout §4](../design/sh94-m1-core-layout.md#4-剩余拆分计划2026-11-25) 的已落地状态；核对门禁与 pin。
> 结论先行：**数据全对、方法基本对，但“进度”与“工期/顺序/判据”需要修正**——
> 报告未引用已 `verified` 的 SH-94，而 SH-94 的 Expr/Stmt/Emitter 拆分计划在 v1.2.0 已全部落盘；
> 报告里“沿用 `impl EmitExpr for Emitter` 的分片模式”是错误前提；三批工期与单文件估算相差 2–3 倍；
> Pkg 的排位前后矛盾；门禁清单缺 SH-94 的切片审计、p88 live pin 与 `check-all`。
> 处置：报告的**新增价值**（Pkg / Module / Symbols / Lower / TBuilder / TypeCheck / Driver 与
> “大函数残余”）由 [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) 承接；
> 已完成的 Expr/Stmt/Emitter 部分不再重排。

## 1 数据核对（全部通过）

| 断言 | 复算 | 结论 |
| --- | --- | --- |
| `selfhost/ct-ast` 共 72 个 `.ct`、85,585 行 | `find … -name '*.ct' \| wc -l` = 72；`wc -l` 合计 85,585 | ✓ |
| 22 个文件 >1000 行 | 第 22 名 `MapBuild` 1,151；第 23 名 `ExprTypes` 972 | ✓ |
| 22 个合计 66,263 行、占 77% | 逐项相加 = 66,263；66,263/85,585 = 77.4% | ✓ |
| 22 个文件的行数（§1 表） | 逐个 `wc -l` 与表一致（`Lower` 6,666、`Expr` 6,425、`EmitExpr` 6,303 … `MapBuild` 1,151） | ✓ |
| `PkgIndex` 已独立 | `tool/pkg/PkgIndex.h.ct:2` 自述 “moved out of Pkg.h.ct (PH-85 S85c M0)” | ✓ |
| 基线 `97c8ce70` 存在 | `git cat-file -t` = commit | ✓ |
| seed 重生成脚本名 | `selfhost/gen-seed.sh` 存在且职责正确（生成 `bootstrap/ct-ast` + `MANIFEST.sha256`） | ✓ |

## 2 方法核对（关键前提正确）

### 2.1 “一个 impl 不能跨 unit”是对的——实测

报告 §2.1 的核心判断成立。实测（`/tmp/multi`，两个 unit 各实现同一 trait 的一半）：

```console
$ ct build main.ct
./part_a.h.ct:2:14: error: trait method 'b' is not implemented for struct 'S'
ctc: 1 error(s) generated
```

即：同一 trait 的 impl 必须在**一个 unit 内完整**，拆文件必须先拆成多个 Ops trait（改接口）、
或抽自由函数（改签名）、或只搬独立类型/表。这条决定了“不是机械 `split`”，报告是对的。

### 2.2 Windows 驱动的 Pkg 优先级有据

[Windows 支持评估](2026-11-30-windows-support-assessment.md) 把 `ct get` / `ct install` 列为
“基本能力、不进入可选后置”，并给出 3–4 人周；报告把 `Pkg` 放在高优先级的理由成立。

## 3 需要修正的五处

### F1（阻断采纳）报告未引用已 `verified` 的 SH-94，且对 Emit* 的现状判断是错的

[SH-94](../../issues/selfhost/sh94-giant-units-duplicate-constants.md) 在 v1.2.0 S1a-1 已把
[sh94-m1-core-layout §4](../design/sh94-m1-core-layout.md#4-剩余拆分计划2026-11-25) 的
**A1–A7 / B1–B5 / C1–C5 / D1–D6 全部落盘**（设计文档原文：“本表保留为设计出处，不再是待办”）：

- 当前 `frontend/parse/` 已有 `ExprCore` / `ExprTypes` / `ExprSubscript` / `ExprOptional` /
  `ExprTraitInst` / `ExprRecvMut` / `ExprTry` / `ExprBinding` / `ExprCallCheck` / `ExprClosure` /
  `ExprInstantiate` / `ExprTypeParse` / `ExprStaticType`，以及 `StmtCore` / `StmtControl` /
  `StmtDefer` / `StmtLoop` / `StmtMatch` / `StmtScope` / `StmtSwitch` / `StmtUninit`；
  发射侧已有 `EmitterCore` / `EmitHeader` / `EmitHoist` / `EmitInit` / `EmitInvariant` /
  `EmitDecl` / `EmitShell` / `EmitExpr`。
- 所以报告“可以拆，但要先拆 trait/接口”里的 `EmitDecl` / `EmitShell` / `StmtMatch` /
  `ExprTypeParse` / `ExprStaticType`，**拆分已经发生**；它们今天仍 >1000 行是“拆完一轮后的残余”。
- §1 第 3 行写“沿用 `impl EmitExpr for Emitter` 的**分片模式**”不成立：
  `pub trait EmitExpr` 只有 **一个** 25 方法的 impl（`EmitExpr.h.ct:417`），并没有“同一 impl 的
  多 unit 分片”模式可沿用（也违背报告 §2.1 自己刚证明的规则——正是 D6 把方法抽成新 trait、
  搬出 `Emitter.h.ct`，才有了今天的 `EmitExpr` 单元）。**再拆 `EmitExpr` 等于再拆一轮 trait，
  难度应与 `Parser` 同级，而不是“中”。**

结论：报告把“已完成的拆分”当成“待拆”，把“再拆一轮”当成“沿用现成模式”，会误导排期。

### F2（阻断采纳）三批工期与单文件估算对不上

按报告 §1 自己的“难度”列相加（串行）：

| 批次 | 报告写的合计 | 行内估算相加 |
| --- | --- | --- |
| 第 1 批（4 个） | 约 1–2 周 | 约 1.5–2 周（2–4 天 ×4）✔ |
| 第 2 批（8 个） | 约 3–5 周 | **约 7–12.5 周** |
| 第 3 批（9 个） | 约 6–10 周 | **约 16.5–30 周** |

要么把“并行人数/并行度”写明（例如 3 人并行才有 3–5 / 6–10 周），要么按单文件相加重写。
当前写法会让决策方以为“10–17 周能拆完全部”，实际串行是 **25–45 周** 量级。

### F3（阻断采纳）顺序自相矛盾

- §3 把 `Pkg` 放在**第 3 批**（最后），又说“Pkg 优先级最高”；
- §5 又说“建议先做第 1 批 + `EmitExpr`/`Pkg` 两块”。

同一份报告给出两个互斥次序。既然 Windows 是下一优先级、Pkg 是 Windows 的硬门槛，正确顺序应是
**第 1 批 → Pkg → 其余**（`EmitExpr` 与其它高耦合项后移），不能把 Pkg 留在最后一批。

### F4（需补）门禁与 pin 清单不完整

§2.2 只列 `check-seed` / `check-ast` / `check-goldens-ast` / `check-warnings`，漏了：

- **SH-94 自己的验收工具**：`tools/sh94_slice_audit.py`（函数体多重集不变）、
  `tools/limits_sync.py --check`（上限镜像零漂移）；
- `check-all`（8 硬门）、`check-docs` + `--selftest`、`g1` / `g6` / `g8`、`archive-manifest`；
- **`p88_metrics` 的 live pin `emitted_after`**：任何 selfhost 源码行数/形状变化都会改它
  （[p88_metrics](../history/p88_metrics.md) 已记录 LANG-36 F2 后 101,705 → 101,870 的复测），
  每片拆分必须同批回填；
- `selfhost/unit-name-lint.sh`、`selfhost/check-dist-install.sh`（单元名/安装冒烟）、
  `ct build --emit-map` 的单元清单变化；
- 拆分前后对同一语料 `--emit-c` 的**逐字节 diff 口径**（允许哪些变化、如何证明只是搬移）。

少了这些，“拆分不改语义”没有可执行的判据。

### F5（需补）没有退出判据

报告 §4 只列“不建议做的事”，§5 只给一句口号；没有“每批做到什么算完成”的可勾选条件
（行数目标、trait 方法数上限、环数 0、pin 回填、回滚方式）。SH-94 §4.6 已有每切片判据，
新计划应直接复用而不是另起一套。

## 4 报告真正的新增价值（其余按已完成处理）

去掉 SH-94 已完成的部分，仍未被覆盖、且确实值得拆的是：

| 单元 | 行数 | 说明 |
| --- | ---: | --- |
| `tool/pkg/Pkg.h.ct` | 5,673 | Windows 包管理的直接前置；`PkgIndex` 已独立，余 git/lock/store/install/meta |
| `frontend/module/Module.h.ct` | 5,139 | import/unit/builtin/cc 命令行 |
| `frontend/sym/Symbols.h.ct` | 3,954 | 类型/函数/scope/ADT |
| `backend/lir/Lower.h.ct` | 6,666 | TIR→LIR；SH-94 未覆盖 |
| `backend/tir/TBuilder.h.ct` | 2,827 | AST→TIR |
| `frontend/type/TypeCheck.h.ct` | 1,729 | 类型推断 |
| `tool/driver/Driver.h.ct` | 1,585 | CLI 子命令 |
| 低风险声明/表类 | `TModule` 1,291（0 impl）、`LModule` 1,278（0 impl） | 纯声明，可最先做 |
| 残余大函数 | `Expr.h.ct` 6,425（剩 17 个文法方法）、`Stmt.h.ct` 3,410（剩 8 个）、`EmitExpr.h.ct` 6,303 | 不是“方法多”，是**单个函数大**；拆法要先按函数边界（如 `parse_primary` / `parse_expr`）切，不能再靠 trait 计数 |
| `Diag.h.ct` / `ParseSupport.h.ct` | 1,182 / 1,223 | 各含 1 个 impl（`DiagStore` / `SupportOps`），不是“纯声明”；表与逻辑分离要连 impl 一起搬 |

## 5 修正后的顺序与工期（串行、含门禁/pin）

| 批次 | 内容 | 串行估计 |
| --- | --- | ---: |
| B0（tag 后、纯声明） | `TModule` + `LModule`（0 impl，纯搬类型/枚举） | 1–1.5 周（含 seed + pin） |
| B1（Windows 前置） | `Pkg`：`PkgGit` / `PkgLock` / `PkgStore` / `PkgInstall` / `PkgMeta` | 3–4 周 |
| B2（中间层） | `Diag`、`ParseSupport`、`Driver`、`TypeCheck` | 4–6 周 |
| B3（高耦合） | `Module`、`Symbols`、`TBuilder`、`Stmt` | 8–12 周 |
| B4（大函数残余） | `Expr`（17 文法方法）、`Stmt` 收尾、`Lower`、`EmitExpr` | 10–16 周 |

每一批的前提都是「`check-all` 8 门 + seed 两轮 + `p88` pin 回填 + `sh94_slice_audit`（或等价函数体
多重集）+ 拆分前后 `--emit-c` diff 只含搬移」。以上是**串行**口径；若要并行，须按人数折算并写明。

## 6 处置

| 项 | 决定 |
| --- | --- |
| 报告数据/方法 | **采纳**（数字与 §2.1 判断正确） |
| 已完成项（Expr/Stmt/Emitter 的第一轮拆分） | 按 SH-94 已 `verified` 处理，**不重排**；报告需补 SH-94 引用 |
| F1–F5 | 作为 [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md) 的修订前置；其中 F2/F3/F4 必须在开工前排期表里改掉 |
| 新计划 | [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)：v1.2.0 tag **之后**的维护批次；B0 可作 v1.2.x 首个纯搬移批次，B1 与 Windows 同批 |
| 不进 1.2 | 与 LANG-36（C20）同一棵树上做 22 个单元拆分，会污染 tag 前的 byte-identical 证据链 |

**一句话**：这份梳理可当“待拆单元清单”用，但不能当“当前进度 + 工期 + 顺序”用；补齐 SH-94 的
已完成面、按单文件重算工期、把 Pkg 前移，才是可执行的排期。
