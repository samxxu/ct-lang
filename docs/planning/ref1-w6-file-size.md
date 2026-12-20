# REF-1 R6-5 文件大小评估（改造后，不作本阶段门禁）

| 项 | 值 |
| --- | --- |
| 席位 | REQ 裁定；DEV 采集 |
| 性质 | **评估报告，不是门禁**；不新增 `wc -l` 阈值、不改 `check-all` |
| 基线 | `2e7a5ace7`（W5 P4 交付，W6 开工前） |
| 时点 | R6-1 / R6-4a 落地后、R6-4 DoD 复跑前 |
| 依据 | [REF-1 路线 §6](../planning/selfhost-refactor-roadmap.md)、[REF-1 卡 §8](../planning/ref1-workstream.md)（本阶段不设文件大小门禁） |
| 口径 | 只扫 `selfhost/ct-ast/**/*.ct`；总行数含注释/空行，代码行按“去注释、去空行”计 |

## 0 一页结论

- 本阶段维持**不设文件大小门禁**（D-040 D1、路线 §8）：R6-4 的通过判据是
  14 模块 / 108 类型 / 类型 ≤12/12 / 函数 ≤250 / 直读 = 0，不含文件行数。
- 文件总量与基线基本持平：108 个 `.ct`，**100,685** 行（基线 100,486，+199），
  代码行 **80,161**（基线 80,026，+135）。增量来自 R6-1 的 `Command`/子命令
  框架与 R6-4a 的共享决策表/适配器，没有新增 `.ct` 文件。
- 12 个文件 >2,000 行；前四个（`Expr.h.ct`、`EmitWriters.h.ct`、
  `Module.h.ct`、`Parser.h.ct`）合计 26,915 行，占全树 26.7%。这些文件
  同时是 R6-4 DoD 仍未结清的函数/类型债（见 [W6 报告](ref1-w6-report.md)）。
- **建议**：下一阶段若引入文件门禁，先按“单文件 ≤2,000 行、单模块 ≤15,000 行”
  试算（当前分别有 12 个 / 4 个模块超标），再走 REQ/EDITOR 提案；
  本阶段不据此判红，也不为压行数做机械搬运。

## 1 总量（基线 vs R6-4a 后）

| 指标 | 基线 `2e7a5ace7` | R6-4a 后 | 差 |
| --- | ---: | ---: | ---: |
| `.ct` 文件数 | 108 | 108 | 0 |
| 总行数（含注释/空行） | 100,486 | 100,685 | +199 |
| 代码行（去注释/空行） | 80,026 | 80,161 | +135 |
| >2,000 行文件 | 12 | 12 | 0 |
| 1,001–2,000 行文件 | 19 | 19 | 0 |
| 501–1,000 行文件 | 18 | 18 | 0 |
| ≤500 行文件 | 59 | 59 | 0 |

## 2 最大的 20 个文件（R6-4a 后）

| 行数 | 代码行 | 文件 |
| ---: | ---: | --- |
| 7,118 | 5,464 | `selfhost/ct-ast/frontend/parse/Expr.h.ct` |
| 7,020 | 5,789 | `selfhost/ct-ast/backend/emit/EmitWriters.h.ct` |
| 6,471 | 5,153 | `selfhost/ct-ast/build/Module.h.ct` |
| 6,306 | 5,118 | `selfhost/ct-ast/frontend/parse/Parser.h.ct` |
| 4,971 | 3,696 | `selfhost/ct-ast/frontend/sym/Symbols.h.ct` |
| 3,817 | 2,949 | `selfhost/ct-ast/frontend/parse/Stmt.h.ct` |
| 2,824 | 2,446 | `selfhost/ct-ast/backend/tir/TBuilder.type.ct` |
| 2,536 | 2,055 | `selfhost/ct-ast/build/RuntimeAmalgam.h.ct` |
| 2,478 | 2,316 | `selfhost/ct-ast/backend/emit/LirPrint.type.ct` |
| 2,292 | 2,046 | `selfhost/ct-ast/frontend/parse/StmtMatch.h.ct` |
| 2,230 | 1,834 | `selfhost/ct-ast/backend/emit/EmitShell.h.ct` |
| 2,154 | 1,760 | `selfhost/ct-ast/backend/emit/EmitDecl.h.ct` |
| 1,983 | 1,684 | `selfhost/ct-ast/semantics/OwnershipPlanner.type.ct` |
| 1,659 | 1,390 | `selfhost/ct-ast/backend/lir/LowerStmt.type.ct` |
| 1,654 | 560 | `selfhost/ct-ast/backend/emit/Emitter.h.ct` |
| 1,641 | 1,427 | `selfhost/ct-ast/backend/lir/LowerExpr.type.ct` |
| 1,627 | 1,485 | `selfhost/ct-ast/tool/pkg/PkgInstall.type.ct` |
| 1,586 | 1,233 | `selfhost/ct-ast/frontend/parse/ParseSupport.h.ct` |
| 1,452 | 1,080 | `selfhost/ct-ast/tool/driver/Driver.h.ct` |
| 1,345 | 1,068 | `selfhost/ct-ast/frontend/parse/ExprTypeParse.h.ct` |

> `Driver.h.ct` 在 R6-1 前为 1,312 行；拆 `run` 后 1,452 行（+140，来自
> `Command`、7 个子命令的签名/注释与参数循环按职责分段的调用点）。行数
> 上升不等于颗粒度变差：`run` 从 866 降到 54，全部子命令 ≤239。

## 3 模块级（按现有目录）

| 一级目录 | 文件数 | 行数 |
| --- | ---: | ---: |
| `frontend/` | 45 | 44,515 |
| `backend/` | 26 | 32,294 |
| `tool/` | 14 | 9,817 |
| `build/` | 7 | 9,793 |
| `semantics/` | 3 | 2,856 |
| `runtime/` | 7 | 993 |
| `program/` | 5 | 239 |
| `main.ct` | 1 | 178 |
| **合计** | **108** | **100,685** |

> 表按当前目录（W6 开工态的 19 个 `module.toml` 声明）统计，不代表 G1 的
> 14 模块目标；G1 的模块计数与目录收口归 R6-4，本评估不替代它。

## 4 建议（供 R6-4 之后另行裁定）

1. **本阶段不加门禁**：把文件行数纳入 `check-all` 会让“拆分”退化为压行数，
   与 D-040 D1（先拆类型/函数，文件不是判据）冲突。
2. **下一阶段候选阈值**：单文件 ≤2,000 行、单模块 ≤15,000 行；先做 3 个
   试算提交，确认不会诱发机械搬运，再由 REQ 提案、EDITOR 签收。
3. **优先对象**：`Expr.h.ct` / `EmitWriters.h.ct` / `Module.h.ct` /
   `Parser.h.ct`。四者已各自超过 6,000 行，且都还有 >250 行的函数
   （见 W6 报告的 DoD 表），应先按函数/类型拆，不按行数切文件。
4. **不列入本阶段**：不把“文件 <800 行”写成承诺；不为达标新建空壳单元
   （路线 §8）。
