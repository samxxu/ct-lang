---
id: LANG-80
title: "D4b 载荷 ADT/match 语义债（SH-195 分层收口）：synthetic cast 63→0、payload enum≥6/arm≥50"
status: open
area: lang
severity: P1
opened: 2026-12-27
confirmed-by: battle sh195-d4-caliber C′ + D-109（2026-12-27，REQ+EDITOR 签收；排期/编号由 planning 于 02-03 复核确认）
window: 02-03 锁形复核时定窗（D-104 M2–M5 / D-78 Wave 1/2）
---

# LANG-80 · D4b 载荷 ADT/match 语义债

## 背景

[battle `sh195-d4-caliber`](../../battle/sh195-d4-caliber/verdict.md) 判 C′：SH-195
D4 必须拆成 **D4a 源码形态**（16 域 `switch=0`、`match` 判别已落地）与 **D4b 载荷
ADT/match 语义**。D4a 不是语义完成；当前实测：

- `switch=0`（16 域）；`match=75`，其中 `synthetic_match_cast=63`、非合成构造 12
  （75−63；12 不等于 `payload_match_arms`，后者为 0）；
- `payload_adt_enums=0`、`payload_match_arms=0`（SH-230 目标 ≥6 / ≥50）；
- SH-230 五信号 pin：`63/32/2156/0/0`，只降/只升方向不变，**本卡不重钉**。

本卡是 D4b 的**单一 carrier**，承接 63 个 synthetic cast 的清除路径、payload
enum/arm 目标与 M2–M5 / Wave 1/2 / E6a 的交叉依赖；不进入 SH-195 当前窗的必须
完成集合，也不并入 D2 的 18 处 B/C 挂账（D2 已按 [D-84](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)
与 D-84 附表收口）。

## 范围

- 清除 `match ((Enum){ .tag = ... })` 合成 cast：建立 63 处清单（`tools/dogfood_metrics.py
  --print` 的 `synthetic_match_cast` per-domain）与逐处替代路径；目标 `0`。
- payload ADT/match 语义：`payload_adt_enums≥6`、`payload_match_arms≥50`；
  与 [D-104](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-104.md) (a)/(b) 的 AST Node 冻结、TIR/LIR
  六行载荷 ADT、M2–M5，以及 [D-78](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)
  Wave 1/2、E6a、[LANG-79](lang-79-adt-match-ergonomics-wave0.md)、
  [LANG-15](lang-15-qualified-enum-member-value.md) 对齐。
- 度量口径：SH-230/tools 线维护五信号与 pin；本卡不改 63/32/2156/0/0。

## Owner / 到期

- **实施 owner**：D-104 M2–M5 / LANG-79 的 owner（02-03 锁形复核后按实际窗口指派）。
- **度量 owner**：SH-230 / tools 线（`tools/dogfood_metrics.py`、`dogfood-adt-baseline.json`）。
- **验收签收**：REQ + EDITOR。
- **复核点**：02-03 锁形复核确认 D4b 插窗与 owner；此后在 M2–M5 / Wave 1/2 对应
  里程碑报告 `synthetic_match_cast`、`payload_adt_enums`、`payload_match_arms`。
- 02-03 前本卡停在“carrier 登记”；不关闭，不改变 SH-195 当前窗的 D4a 验收。

## 验收（后续）

- [ ] `synthetic_match_cast` 63→0（历史基线；M3/LANG-77 后 pin=51，当前 51→0；SH-230 pin 只降；不得借重置 pin 规避）；
- [ ] `payload_adt_enums≥6`、`payload_match_arms≥50`（按 D-104 M2–M5 / D-78 Wave）；
- [ ] 每项替代路径的行为、seed/p88 与对应门禁证据；
- [ ] 02-03 复核点与 owner 记录在卡/排期。

## 2027-01-02 派发分析（W3 席，未实施）

**实测快照**（`python3 tools/dogfood_metrics.py --print`，HEAD `03d589176`；
`tools/gates/dogfood-adt-baseline.json`）：`synthetic_match_cast=51`（emit 23 / semantics 10 /
tir 8 / lir 6 / grammar 4）、`payload_adt_enums=1`（仅 `LStmtBody`，M3 已落）、
`payload_match_arms=51`（已达 ≥50，pin 46）、`wildcard_kind=38`、`tag_define_copies=2156`。

**51 处合成 cast 的枚举目标与消除前提**：

| 域 | 数量 | cast 目标 | 消除前提 | W3-only？ |
| --- | --- | --- | --- | --- |
| W3 `lir` | 6（`lir/LowerTypes.type.ct:1069,1143,1199,1268`；`lir/LowerExpr.type.ct:1504`；`lir/LowerStmt.type.ct:797`） | `TExprKind` 5 + `TStmtKind` 1 | M5 TIR 三行载荷 ADT（`tir/TModuleTypes.type.ct`） | 是 |
| W3 `tir` | 8（`tir/TBuilder.type.ct:656,848,864,1347,1435,1573,1959,2523`） | `NodeKind`（AST 扁平枚举） | M6 类型化 NodeKind（W1 定义侧） | 否 |
| W4 `emit` | 23（`emit/LirPrint.type.ct` 15 处 `LExprKind`；`emit/EmitWriters.h.ct` 7 + `emit/DeclWriter.type.ct:287` `NodeKind`；`emit/EmitWriters.h.ct:6650` `OwnDecision`） | `LExprKind`/`NodeKind`/`OwnDecision` | `LExprKind`→M4；`NodeKind`→M6；`OwnDecision`→W2 类型化 | 否 |
| W2 `semantics` | 10（`TypeInfer.type.ct` 5 / `Memory.type.ct` 4 / `OwnershipPlanner.type.ct:1126`，全 `NodeKind`） | `NodeKind` | M6 类型化 NodeKind | 否 |
| W1 `grammar` | 4（`ExprTypes.h.ct:1064`、`Expr.h.ct:1645`、`Stmt.h.ct:1763,2350`，全 `NodeKind`） | `NodeKind` | M6 类型化 NodeKind（W1 定义侧） | 否 |

- 29 处 `NodeKind`（7+10+8+4）对应 D-104 配套裁定「M6 灭 29 处合成 cast」；剩余 1 处
  `OwnDecision` 归 W2+W4；15 处 `LExprKind` 归 M4；6 处 `TExprKind/TStmtKind` 归 M5。
- **载荷 enum 缺口**（1→≥6）：D-104 六行 = M3 `Lstmt`（已落）+ M5 TIR 三行
  （`Tdecl`/`Tstmt`/`Texpr`）+ M2 `Lblock.term` + M4 `Lexpr.body`。W3-only 上限 = 1+3 = **4**；
  达 6 必须落 M2/M4，而 `Lblock`/`Lexpr` 的消费者 `emit/LirPrint.type.ct`（W4）大量读旧字段
  （`Lblock` term/ret_* `:1836-2045,2375`；`Lexpr` 约 50 处字段读 + 15 处 `LExprKind` cast），
  改 LIR 行结构即须同步改 W4，W3 单域不可闭合。
- **TIR 三行（M5）确认只落 W3**：`Texpr`/`Tstmt`/`Tdecl` 在 tir/lir 之外仅
  `emit/LirPrint.type.ct:21-23` 三条未使用 import，无字段读；`LirPrint` 之外的 emit/build/cli
  只 import `lir::LModule`/`LPlan` 等壳层，不碰核心行字段。
- `tools/lower_kind_check.py` 断言 `(TStmtKind){ .tag = s->kind }` / `(TExprKind){ .tag = t->kind }`
  与 `TExprKind`/`TStmtKind` 枚举，M5 落地时必须同步改门禁与负例（G8 门禁变更要求）。

待裁决: LANG-80-D4B 整卡目标在 W3 单域（tir+lir，`docs/planning/workspace-map.tsv`）不可闭合——`synthetic_match_cast 51→0` 中 45 处在 W1/W2/W4（29 NodeKind + 1 OwnDecision + 15 LExprKind），`payload_adt_enums≥6` 的 M2/M4 必须同步改 W4 `emit/LirPrint.type.ct`（W3 可达上限仅 4）。请计划线/用户裁定按域拆队列行并排期：①**LANG-80-D4B-TIR**（W3，M5 TIR 三行 `Tdecl/Tstmt/Texpr`，当下即可独立交付：enum 1→4、synthetic 51→45、arms 51↑、seed 重签）；②**LANG-80-D4B-LIR**（W3+W4 协调或 multi，M2 `Lblock.term` + M4 `Lexpr.body`：enum 4→6、synthetic 45→30）；③**LANG-80-D4B-NODEKIND**（W1 定义 + W1/W2/W3/W4 消费，M6 类型化 NodeKind：清 29 cast）；④**LANG-80-D4B-OWN**（W2+W4，`OwnDecision` 类型化：清最后 1 cast）。推荐按 ①→②→③→④ 拆片（①先落 W3 可独立完成；②③④需跨域协同/接口演进，属计划线排期口径，超出 DEV 单域预授权包络）。本轮未改源码，`done` 保持 0、待轮转让位。
