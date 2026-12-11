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
| S0-01 | baseline 冻结 | ARCH | `oo-s0-freeze.md`：HEAD、TSV sha、5 红原文、check 输出 | 命令逐条贴出 |
| S0-02 | 审计附录 | ARCH | D-087 §3 八项映射到判据/命令/阈值/责任 | 无空项 |
| S0-03 | DDR schema + join | ARCH | `ddr`/`ddr_signed` 列；`check-oo-ddr.py` | 负例 3 条变红 |
| S0-04 | view/naming checker | DEV | `tools/check-oo-view.py`、`tools/check-naming.py` | 试点脚本不直接接 CI |
| S0-05 | 6 张批次卡 | ARCH | [oo-batch-cards.md](oo-batch-cards.md) 冻结 | 每卡有 verify/回滚 |
| S0-06 | `#c-name` 规范 | ARCH | D-087/S5.5 的语法、raw 映射、ABI 对照 | 含负例 |
| S0-07 | B6b 立案 | REV | `Parser`/`LowerSession`/`PkgInstall` 三个 issue | file:line + 复现 |
| S0-08 | S0 冻结评审 | REV/EDITOR | 冻结结论 | 未签不启 S0.5 |

## 3 S0.5 DDR（12-21～02-05）

| ID | 任务 | Owner | 起止 | 验收 |
| --- | --- | --- | --- | --- |
| S0.5-01 | TSV 数据修复 | ARCH | 12-21～12-25 | 存活类型无 `owner='-'`/`c_name='-'` |
| S0.5-02 | W1 DDR：TModule/S1–S3 类型 | DEV+ARCH | 12-28～01-15 | 逐行 `ddr_signed` |
| S0.5-03 | DDR checker | DEV | 12-21～01-08 | 517 覆盖/38 排除/负例 |
| S0.5-04 | W2 DDR：其余类型 | DEV | 01-16～02-05 | 517 全覆盖 |
| S0.5-05 | 抽样复核 | REV | 01-11～02-05 | host/session 100%；row/dto ≥10% |
| S0.5-06 | S0.5 收口 | REV/EDITOR | 02-05 | 五条 exit 全过 |

## 4 S1 TModule（02-08～03-05）

| ID | 任务 | Owner | 验收 |
| --- | --- | --- | --- |
| S1-01 | TModule DDR/6 view | ARCH | 48 方法、6 const view、graph_has_cycle |
| S1-02 | 删 6 facade | DEV | `grep ct_Tmod` = 0 |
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
