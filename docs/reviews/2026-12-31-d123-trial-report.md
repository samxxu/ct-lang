# D-123 试行报告 · 轮次制 + dev-loop 队列消费（首 26 小时实测）

- 日期：2026-12-31
- 试行段：2026-12-30 14:22（首次派发）→ 2026-12-31 16:04（本报告时点），约 26 小时
- 数据源：`.temp/dev-loop.log`（派发/完成时戳）、git 提交账、CI run 记录、心跳日志
- 关联：[D-122](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-122.md)（轮次制）、[D-128](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-128.md)（队列机制）、[D-119](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-119.md)（捆绑）

## 1 四项监控指标（D-123 主验收口径）

| 指标 | 实测值 | 说明 |
| --- | --- | --- |
| **轮次均时** | 中位 ≈ 2h50m；快速轮 51m（DG09-INFLIGHT）～重型轮 5h49m（DG09-TOZERO，53 条清账含等裁） | 7 轮完成 + 1 轮在途；轮时长与任务体量正相关，符合预期 |
| **红轮占比** | **1/7 ≈ 14%**（LANG-74 全库 sweep 产三平台红） | 其余 6 轮 CI 全绿或绿后标记 |
| **返工面** | **2/7 ≈ 29%**：① FMT-CT 自我 battle（轮1打回→轮2过，未出 CI 红）；② LANG-74 → CI-HEAD-FIX 专片清账（含 REV 打回重开一次） | 返工均被台账捕获、无静默 |
| **平台红漏检** | **1 起**（LANG-74 三平台红未被 PI 即时响应，REV 经心跳发现；且 PI 曾在红存在时标记 LANG-75 done——纪律破口 1 次） | 已修复：done 硬判据（HEAD ci 全绿 + run 锚点）入任务书 |

## 2 试行段战果（吞吐事实）

26 小时完成 7 个队列任务：DG-09 收口（129/130 条，g_pkg 例外 D-129）→ FMT-MVP →
首次锁形（fmt-lock 门禁落地）→ FMT-CT（ct fmt Ct 版交付）→ LANG-75 语料前置 →
LANG-74 全库 methods 迁移。**原排期铺至 2 月中的链条，两天走完 80%**；对标
D-72～D-77 人工排期（每项 2～6 天），加速比 ≈ 5～8×。

## 3 机制问题账（全部已修复或入闸）

| # | 问题 | 处置 |
| --- | --- | --- |
| 1 | pi 不在 launchd PATH（rc=127） | 全路径 PI_BIN |
| 2 | `@file` 参数粘连、pi 进程 argv 自改写、pgrep 自引用误报 | 逐项修 + `pgrep -x pi` |
| 3 | PI 单实例互斥弱（PI 自行加固） | D-130 pidfile 锁 |
| 4 | **FMT-MVP 3 分钟完成异常**（REV 核对 2026-12-31：主体在库、验收全绿——实质违规 = done 置位先于交付落库 `692d086dd`，与 D-130 捆绑提交） | REV 待办闭环（[LANG-69 卡 REV 核对节](../../issues/lang/lang-69-dx-tooling.md)）+ 引入"完成时长合理性"人工抽查 |
| 5 | **LANG-75 部分完成即标 done**（只做语料前置） | 补 LANG-75-BODY 行（high 档）承接主体 |
| 6 | **LANG-74 虚判 CI-HEAD-FIX done**（红未清即标完成） | done 硬判据 + REV 打回重开 + 病因入行描述 |
| 7 | launchd 重启风暴（21:48–22:17，约 36 次 30 秒级重启） | 未根因定位、自愈；入观察清单 |
| 8 | 单提交全库 sweep（LANG-74）绕过 D-119 分片纪律 | 建议入任务书（待 USER 批，见 §5） |

## 4 根因定性（LANG-74 红事件）

四处回归（p86 诊断 / p209 探针账 / p72+IR 树 / 告警泄漏）**全部是本地门禁本会拦的
账目类失守**——根因是单提交 sweep 使"跑全本地门禁"的激励失衡，而非推理能力缺口
（同档位前一天完成过更难的 DG-09 数字账对齐）。推理档位至多是放大器；已落地
自动档位（队列第 7 列，日常 low / 复杂 high）+ 硬 done 判据双保险。

## 5 结论与建议

1. **试行判定：通过**——四指标在真实事故（含 1 次虚判 + 1 次三平台红）中表现出
   完整的发现-打回-修复闭环，无静默失败；
2. 建议将试行转**常态运行**（四指标改为持续采集，01-31 起按周滚动而非一次性报告）；
3. ~~待 USER 批~~ **已批（2026-12-31）**：**迁移级任务（全库 sweep）禁止单提交，
   必须按 D-119 分片**——本次唯一深红的结构性根因；连同轮次制转常态、done 判据
   顺序硬化、验证线运行环境自适应四项一并落库（[D-131](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-131.md)，
   任务书 `tools/dev-prompt.md` 纪律节同步）；
4. 遗留观察项：launchd 重启风暴根因、PI token 消耗持续监控（summary-only 纪律 +
   thinking 分档已缓解）。

## 6 指标口径备忘

- "轮"= 一次队列派发至该行 done=1（或 REV 打回）；
- "红轮"= 该轮产生的 push 使 HEAD ci 出现非 churn 失败；
- churn 伪红（同 commit 重复 run / cancelled）不计入红轮与漏检。
