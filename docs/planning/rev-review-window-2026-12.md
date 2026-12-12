# REV 复核窗 2026-12-18 ～ 12-24 · 裁决清单卡

| 项 | 值 |
| --- | --- |
| Owner | REV `review-p42` |
| 窗口 | 12-18 ～ 12-24（[master-schedule](master-schedule.md) §5.1） |
| 性质 | 裁决/复核清单，不改源码 |
| 来源 | 2026-12-12 障碍梳理（USER 批准立卡） |

## 背景

本窗口的五项裁决互有依赖且共享同一个人/窗口：1–2 决定 12-18～31 源码线分工，
3–4 决定发布线，5 卡着 DEV 的基线更新。**漏任何一项，对应下游的
"上一项收口"前提即悬空**；01-13 GATE-SEC 批（01-01～12 M2 之后）的直接前置是第 1 项。

> 2026-12-12 状态更新：S1-05 验收口径已裁定（strict 0 failed，A/B 不再必要）；
> S1-06 评审已入库（`2026-12-12-oo-s1-06-rev.md`）；S2-01 CallTemps DDR 已提前开工
> 且文档线 ARCH/REV 签收完毕。清单按此现状编写。

## 五项裁决（逐条勾选）

| # | 裁决 | 证据锚点 | 解锁 | 逾期影响 |
| --- | --- | --- | --- | --- |
| 1 | **M1 vs S1-05/06 先后顺序**（12-18～31 源码窗分工；S2-01 提前开工后，需一并确认 S2-01 实现是否占用本窗，若是则 M1 顺延点明） | [memory-model-roadmap](memory-model-roadmap.md) §3、[oo-task-board](oo-task-board.md) | 12-18～31 分工定案；M2（01-01～12）与 GATE-SEC（01-13～20）开工前提 | M2/GATE-SEC 前置悬空，01-01 起点失守 |
| 2 | **M1→M2 交接确认**：M2（01-01～12，首项 LANG-72）由"默认生效"转正式 | [memory-model-roadmap](memory-model-roadmap.md) M2 行 | M2 开工许可；LANG-72 开工红证 | M2/LANG-72 悬空 |
| 3 | **SH-181 处置**：护栏路径（不 bump）或行为修复（v1.7.12），二选一落定并回链 | [D-091](../decisions/D-091.md) §5、[SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md) 处置段 | 测试卫生修复收口；版本动作定案 | 护栏文件持续未入库，strict 模式卫生问题开放 |
| 4 | **CI-22/23 复核回链**：正例绿 + 负例红逐条贴输出 | [release-closeout-plan](release-closeout-plan.md) | publish 门（01-12）前提 | 发布线阻塞 |
| 5 | **D-090 复签** | [D-090](../decisions/D-090.md) §4 | DEV 的 TModule 基线单行更新 + 第 94 个方法列名（S1-06 收口内） | type-cap 红着收不了口 |

## 收口口径

- 每项裁决在对应文档回链（勾选 + 日期 + 结论一句话）；
- 本卡整体收口时 `git status -sb` 必须 `0 ahead / 0 dirty`（[D-092](../decisions/D-092.md) 第 3 条）；
- 五项全部落定后，本卡转 REV 复核记录归档。
