# OO 重构任务板（2026-12-12）

> 状态：active。  
> 唯一排期：[oo-refactor-schedule.md](oo-refactor-schedule.md)；唯一类型表：[type-spec.tsv](../design/oo-type-spec.tsv)。

## 1 席位

| 角色 | 席位 |
| --- | --- |
| ARCH/REQ | `lead` |
| DEV | `dev-v136` |
| REV | `review-p42` |
| EDITOR | `judge-p39-2` |

## 2 S0 冻结（12-12～12-18）

| ID | 任务 | Owner | 交付 | 验收 |
| --- | --- | --- | --- | --- |
| S0-01 | baseline 冻结 | ARCH | `oo-s0-freeze.md`：HEAD、TSV sha、6 红原文、check 输出 | **done**（2026-12-12，命令逐条贴出） |
| S0-02 | 审计附录 | ARCH | D-087 §3 八项映射到判据/命令/阈值/责任 | **done**（八项无空项，见 `oo-s0-freeze.md` §5） |
| S0-03 | DDR schema + join | ARCH | `ddr`/`ddr_signed` 列；**不交 checker**（checker 归 S0.5-03/DEV） | **schema done**；checker 归 S0.5-03 |
| S0-04 | view/naming checker | DEV | `tools/check-oo-view.py`、`tools/check-naming.py` | **done**（已入库；不接 CI） |
| S0-05 | 6 张批次卡 | ARCH | [oo-batches/](oo-batches/) 7 卡冻结（含 B5.5） | **done**（冻结日期/签字/锚点 + verify/回滚） |
| S0-06 | `#c-name` 规范 | ARCH | D-087/S5.5 的语法、raw 映射、ABI 对照 | **done**（37 名/464 次、511 行 baseline、4 负例、normative） |
| S0-07 | B6b 立案 | REV | `Parser`/`LowerSession`/`PkgInstall` 三个 issue | file:line + 复现 |
| S0-08 | S0 冻结评审 | REV/EDITOR | 冻结结论 | **done**（2026-12-12，`review-p42` REV 复核 + `judge-p39-2` EDITOR 复签；[rev3](../reviews/2026-12-12-oo-s0-freeze-rev3.md)）；S0.5 可整体启动，S0.5-03 先行 |

## 3 S0.5 DDR（12-21～02-05）

| ID | 任务 | Owner | 起止 | 验收 |
| --- | --- | --- | --- | --- |
| S0.5-01 | TSV 数据修复 | ARCH | 12-21～12-25 | 存活类型无 `owner='-'`/`c_name='-'` | **done**：`c_name`/`owner` 均 0（见 [报告](oo-s0.5-01-owner-report.md)） |
| S0.5-02 | W1 DDR：TModule/S1–S3 类型 | DEV+ARCH | 12-28～01-15 | **in progress**：TModule+TGraph+Tir*/S1 宿主 + Build/Pkg/Diag/Lex 行批 DDR 已交，245/517 covered |
| S0.5-03 | DDR checker | DEV | 12-21～01-08 | **部分通过**：`--check` 517/38，selftest 10；缺 `--strict` 模板/截断检查 |
| S0.5-04 | W2 DDR：其余类型 | DEV | 01-16～02-05 | **覆盖完成、质量未过**：48 处截断、10 处 owner 错 |
| S0.5-05 | 抽样复核 | REV | 01-11～02-05 | **PASS**：host/session 101/101、row 27/27（[rev6](../reviews/2026-12-12-oo-s0.5-ddr-rev6.md)）；见 [复核](../reviews/2026-12-12-oo-s0.5-ddr-rev.md) |
| S0.5-06 | S0.5 收口 | REV/EDITOR | 02-05 | **done**：五条 exit（[closeout](../reviews/2026-12-12-oo-s0.5-closeout.md)） |

## 4 S1 TModule（02-08～03-05）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S1-01 | TModule DDR/6 view | ARCH | 48 方法、6 const view、graph_has_cycle | **done**：6 const view + graph_has_cycle（`5eac6e567`） |
| S1-02 | 删 6 facade | DEV | `grep ct_Tmod` = 0 | **in progress**：B1 `ct_TmodAdt`、B2 `ct_TmodInsts` 已删（`8c6962149`），B3–B6 待做；[计划](oo-s1-facade-plan.md) |
| S1-03 | 141 写穿归零 | DEV | `check-oo-view.py` view_writes=0 |
| S1-04 | 调用点迁移 | DEV | 724 `.ct` 引用 |
| S1-05 | 编译 green | DEV | `check-ast` 0 failed |
| S1-06 | S1 复核 | REV | 单提交可 revert |

## 5 后续

| 阶段 | 起止 | Owner |
| --- | --- | --- |
| S2 CallTemps | 03-08～03-19 | DEV |
| S3 facade 1 | 03-22～04-09 | DEV |
| S4 facade 2 | 04-12～04-30 | DEV |
| S5 accessor/global | 05-03～05-14 | DEV |
| S5.5 c_name | 05-17～06-04 | DEV+ARCH |
| S6 命名 | 06-07～06-25 | DEV+ARCH |
| S7 门禁 | 06-28～07-10 | DEV+REV |

## 6 关键路径

```text
S0-03 → S0.5-03 → S0.5-06 → S1-05 → S2 → S3/S4 → S5.5 → S6 → S7
```

S0.5-01/02 未完成，S1 不开工；S5.5 未完成，S6 不改名。

## 7 状态

当前：

- S0 可执行；
- S0.5 等 S0-02/03/05；
- S1 等 S0.5-06；
- E1/E3/E4/E5 按 battle 路由。

## 8 S2 CallTemps（03-08～03-19）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S2-01 | CallTemps DDR | ARCH | 责任/不变量/生命周期/无 get |
| S2-02 | 7 实例方法 | DEV | `ct_CallTempsNs`/`g_calltemps` = 0 |
| S2-03 | 109 调用点 | DEV | 按 parser/session 迁移 |
| S2-04 | 编译/复核 | DEV/REV | `check-ast` 0 failed |

## 9 S3 facade 批 1（03-22～04-09）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S3-01 | TIR/TGraph facade | DEV | 2 个 facade 删除 |
| S3-02 | Expr/grammar A | DEV | 4 个 facade 删除 |
| S3-03 | Expr/grammar B | DEV | 4 个 facade 删除 |
| S3-04 | 批 1 编译 | DEV | check-ast 0 failed |

## 10 S4 facade 批 2（04-12～04-30）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S4-01 | LIR facade | DEV | 4 个 facade 删除 |
| S4-02 | semantics/ownership | DEV | 3 个 facade 删除 |
| S4-03 | source/build | DEV | 3 个 facade 删除 |
| S4-04 | 批 2 编译 | DEV | check-ast + IR |

## 11 S5 accessor/global（05-03～05-14）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S5-01 | 98 accessor 分类 | ARCH/DEV | view/behavior 逐项 |
| S5-02 | 140 `g_*` owner 表 | ARCH | owner 唯一 |
| S5-03 | const view / 写穿清零 | DEV | check-oo-view 0 |
| S5-04 | 批复核 | REV | 无新 `g_*` |

## 12 S5.5 c_name（05-17～06-04）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S5.5-01 | `#c-name` parser | DEV | 指令可解析 |
| S5.5-02 | emitter/37 个 raw C 名映射 | DEV | C 名对照 |
| S5.5-03 | ABI baseline | ARCH/DEV | 符号不变 |
| S5.5-04 | 负例 | REV | 3 条变红 |

## 13 S6 命名（06-07～06-25）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S6-01 | `ct_[a-z]` 清理 | DEV | 0 |
| S6-02 | `ct_[A-Z]` 清理 | DEV | 0 |
| S6-03 | B6a AmalgamTrim/OwnDecl | DEV | 2 条关 |
| S6-04 | C ABI 回归 | REV | 源名/C 名分离 |

## 14 S7 门禁（06-28～07-10）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S7-01 | naming/oo checker 接 CI | DEV | 负例先红 |
| S7-02 | B6b 三条容量 | DEV | type-cap 0 |
| S7-03 | check-all 全绿 | DEV | exit 0 |
| S7-04 | 回滚/收口 | REV/EDITOR | 单批可 revert |
