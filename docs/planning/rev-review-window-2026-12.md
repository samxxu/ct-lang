# REV 复核窗 2026-12-18 ～ 12-24 · 裁决清单卡

| 项 | 值 |
| --- | --- |
| Owner | REV `review-p42` |
| 窗口 | 12-18 ～ 12-24（[master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) §5.1） |
| 性质 | 裁决/复核清单，不改源码 |
| 来源 | 2026-12-12 障碍梳理（USER 批准立卡） |

## 背景

本窗口的五项裁决互有依赖且共享同一个人/窗口：1–2 决定 12-18～31 源码线分工，
3–4 决定发布线，5 卡着 DEV 的基线更新。**漏任何一项，对应下游的
"上一项收口"前提即悬空**；01-13 GATE-SEC 批（01-01～12 M2 之后）的直接前置是第 1 项。

> 2026-12-12 状态更新：S1-05 验收口径已裁定（strict 0 failed，A/B 不再必要）；
> S1-06 评审已入库（`2026-12-12-oo-s1-06-rev.md`）；S2-01 CallTemps DDR 已提前开工
> 且文档线 ARCH/REV 签收完毕。清单按此现状编写。
>
> 2026-12-14 状态更新（本次重写）：①S1 线全部收口、S2-01 实现（S4-04 R2 PASS）；
> ②OO 线远超排期（S4/S5/S5.5/S6-01/02 已完，S6-01 第十九批）；③**LANG-73 的 M1
> （文件类型迁移）全线后置至 OO 完全收口后**（USER 裁定，[LANG-73](../../issues/lang/lang-73-file-type-family.md)），
> 原"裁决 1（M1 vs S1-05/06）"与"裁决 2（M1→M2 交接）"中涉及 LANG-73-M1 的部分失效；
> **注意：记忆模型 M1（SH-156/153/155/165/166）不在后置之列**，但其原窗 12-18～31 正被
> OO S6/S7 收尾实际占用——窗口重排成为新裁决；④pass-2 四卡进快赢包（01-13～15，
> 9→12 项）后与 GATE-SEC 01-15 起点重叠一天，此前明确登记"待本窗确认重排"；
> ⑤积压 12 提交已由计划线代推（D-092 违规事实，D-12 已发）。清单按此现状重写为五项。
>
> 2026-12-15 状态更新：①**M0 双签完成**（`679996b8b`，D-14 三裁定落地——Q1 签收、
> SH-207 kind 初裁、LowerSession/Parser 拆分定标），M3–M5 可定序；②**CI-22/23 终记**
> （v1.7.15 发布成功 + 首飞四返工 + 双触发教训入账）——**裁决 3 降级为确认转 verified**；
> ③版本号现状：v1.7.12～15 已连发（SH-210 修复 + S7 冲刺段），**SH-181 若 bump 只能拿
> 1.7.16，与 V-3 SEC 序列（原定 1.7.13 起）并轨**——裁决 2 须连带理顺号位；④OO S7
> 仅剩 SH-178 批次（批1 已红）+ SH-131 parity 收口——裁决 1/5 按"原窗确认"基调裁。

## 两档授权协议（USER 2026-12-15 批准）

| 档 | 范围 | 处置 |
| --- | --- | --- |
| **REV/ARCH 径行** | 裁决 3、4、6 全部；裁决 5 框架内微调（不动 01-24 B3/A3 / 01-27 SH-170 边界）；裁决 1 **确认 12-18～31 原窗或微调 ≤3 天** | battle 完直接落库推送（D-092 当次推），事后给 USER 一页纸摘要 |
| **呈 USER** | 裁决 1 改窗 >3 天；裁决 5 动 01-24/01-27 边界；裁决 2 的 **V-3 号位规则修订**（D-005 归 USER） | 遇之暂停该项呈报，其余照常过，不空转 |

## 六项裁决（2026-12-14 重写，逐条勾选）

| # | 裁决 | 证据锚点 | 解锁 | 逾期影响 |
| --- | --- | --- | --- | --- |
| 1 | **记忆模型 M1 窗口重排 + M2 分段开工**：12-18～31 被 OO S6/S7 收尾实占（OO 提前 ~5 个月），记忆模型 M1（SH-156 Drop / SH-153 race / SH-155 OOM / SH-165/166）顺延点明——裁定新窗（OO 收口后立即 / 1 月空隙 / 与 M2 对调）；M2（01-01～12）**首项 LANG-72 独立于 M1 可先行**，RC 家族部分待 M1（依赖链 M0→M1→M2 不变） | [memory-model-roadmap](memory-model-roadmap.md) §1/§3、[post-oo-queue-ordering](post-oo-queue-ordering.md) | M1 新窗定案；LANG-72 开工红证；排期-事实一致 | M1 四卡悬空；M2 的 RC 部分前提松动 |
| 2 | **SH-181 处置 + 号位理顺**：护栏路径（不 bump）或行为修复（bump，号位顺延至 1.7.16——v1.7.12～15 已被 SH-210/S7 段占用），二选一落定并回链；号位规则修订（V-3）若需改动则呈 USER | [D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md) §5、[SH-181](../../issues/selfhost/sh181-strict-boundary-test-helpers.md) 处置段、CHANGELOG v1.7.12～15 | 测试卫生修复收口；版本动作定案 | 护栏文件持续未入库，strict 模式卫生问题开放 |
| 3 | **CI-22/23 复核回链 → 确认转 verified**（v1.7.15 发布成功已越过原验收要求） | [release-closeout-plan](release-closeout-plan.md)、CI-22/23 终记（`de60e32cf`） | publish 门（01-12）前提 | 发布线阻塞 |
| 4 | **D-090 复签** | [D-090](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-090.md) §4 | DEV 的 TModule 基线单行更新 + 第 94 个方法列名（S1-06 收口内） | type-cap 红着收不了口 |
| 5 | **GATE-SEC 重叠重排**：快赢包 12 项（01-13～15）与 GATE-SEC 起点 01-15 重叠一天——裁定顺延 GATE-SEC 至 01-16～21，或压缩快赢窗；SH-167/154/B3/A3 相应微调（整体不得越过 01-24 B3/A3 与 01-27 SH-170 边界；若裁决 1 把 M1 塞进 1 月空隙，本项须连带考虑） | [master-schedule](https://github.com/samxxu/ct-governance/blob/main/docs/planning/master-schedule.md) §5.2/§5.4 归位补充（2026-12-13 两条） | 1 月源码线日历定案 | 快赢包与 GATE-SEC 撞车，DEV 无所适从 |
| 6 | **B0/A0/B1/A1 归位**（2026-12-12 版清单登记过的日历缺口，重写时遗漏，现补回）：四批次卡仍挂旧 provisional（B0/A0 `2027-01-05～07`、B1/A1 `01-26～30`）而 master-schedule 无行——裁定 tools 并行线归位（盘点/门禁搭建不占 selfhost 单写者，理论上可与源码线并行；B0/A0 与 M2、B1/A1 与 B3/A3 尾+SH-170 的实撞与否按 tools 线认定） | [boot-c-quality](boot-c-quality.md) §B0/B1、[abi-c-audit](abi-c-audit.md) §A0/A1 | BOOT-C/ABI-AUDIT 质量线开工许可 | 四批次持续"无主无窗"，1 月末突然到期无人认领 |

## 裁决执行状态（2026-12-15 首批，两档协议径行档）

| # | 状态 | 结论 |
| --- | --- | --- |
| 1 | ✅ 径行·确认原窗 | M1 维持 12-18～31：OO S7 实际剩余仅 SH-178 批次（批 1 已红绿进行中）+ SH-131 parity 收口，预计 ≤12-24 让位，不再构成占窗；微调 0 天。 |
| 2 | ✅ USER 裁定（2026-12-15） | **护栏路径**采纳：修 6 个测试夹具（改公开 API/受控 shim），**不 bump、不占号**；1.7.16 按 M0 裁定 §5.6 序列由 SH-178 批 1 占用，SEC 快赢包自 1 月起按发布时序取号；行为修复（动 SH-158 规则面）不采。6 夹具修复本体仍挂 DEV 队列（批 2 前空隙执行，纯测试卫生，不占版本槽）。**REV 落定（2026-12-18 窗）**：该项**无可做工作**——六夹具在 canonical 口径（包装件 `$work/ct-ast` + 仓外 TMPDIR）下**全 PASS**（`lang32_r2: OK (20 checks)`；`p64_freestanding`/`lang32_t`/`lang37_format`/`lang43_payload_drop` 亦 PASS），6 项红仅出现在仓内 TMPDIR 这一非文档化环境；护栏双入口已入库（`a018502c4`、`4dd4ebc68`）并在 `check-ast.sh:230-232`/`:259`/`:2183` 注册。SH-181 `status` → **`rejected`**（非缺陷；护栏作为测试卫生修复随本条关闭）。 |
| 3 | ✅ 径行·完成 | CI-22/23 复核回链，两卡转 **verified**（实证：v1.7.15 Release + 17 条目产物 + attestation 81317540 + 防重发护栏）；顺带 SH-212 同判（v1.7.13 线上端到端已验）。 |
| 4 | ✅ 径行·完成 | D-090 EDITOR 复签落笔（`judge-p39-2` 席位，2026-12-15）；DEV 前提核验通过：`tir TModule row 6 94` 与 S1-06 `delta=+0`。 |
| 5 | ✅ 径行·框架内 | GATE-SEC 起点顺延 **01-16～21**（快赢包保持 01-13～15 不压缩）；SH-167（01-21～22）、SH-154（01-23）、B3/A3（01-24 后）、SH-170 群（01-27～02-02）边界一律不动（协议红线）。 |
| 6 | ✅ 径行·完成 | B0/A0 归位 **01-16～18**（GATE-SEC 窗前 3 天，tools 并行线，让开 M2）；B1/A1 定稿 **01-26～30**（与本线 B3/A3 同窗同线）；两卡 provisional 标记摘除、回链本卡。 |

> 本批为径行档执行；按协议事后给 USER 一页纸摘要（即上表）。裁决 2 已由 USER 2026-12-15 裁定为护栏路径（「接受你的建议」引用裁决 2 的 REV 建议行），全六项至此落定。

## 12-18 窗执行记录（2026-12-18，REV `review-p42` 席位，D-43）

原窗清单与 12-17 后新增事项逐项裁定；全部属径行档（不动 01-24/01-27 边界与 1 月窗）：

| # | 事项 | 裁定 | 证据锚点 |
| --- | --- | --- | --- |
| 1 | **O7.0 证据复核** | ✅ PASS：`type_cap_report --check` OK（84 pinned / 41 over-cap / 35 row-with-methods / 0 removed），baseline 与 pinned 一致；O7.1～O7.11 已全部交付，原「O7.1 开工许可」条款失效化，复核记录化 | `tools/type_cap_report.py --check` 实跑 |
| 2 | **CI-22/23 复核** | ✅ 已于 12-15 径行档转 verified（裁决 3），本窗零新增 | rev 卡裁决 3 行 |
| 3 | **SH-203 红证门槛 + 修复复核** | ✅ **verified**（卡已翻）：T-7 红证合规（受控副本 ASan 6508 逐字节对上，修复后 rc=0）+ 四项验收全过；第②条复算修正认可；MAX_FIELDS 双定义不另立卡；版本动作随 M1 批收口补 | [SH-203 卡](../../issues/selfhost/sh203-lowertypes-latent-bounds.md) REV 段 · `eeeafb2ac` |
| 4 | **SH-206 红证门槛裁定**（D-35 待裁项） | ✅ 裁定：按 **SH-203 同款 T-7 受控红证口径**执行（battle `t7-red-evidence-1` 适用）——红证 commit 先于修复 commit 入卡；SH-206 三缺陷无 64 闸掩蔽，卡面负例（空键提取 → release → `ct_str_live_count()` 不下溢）可直接构造，无需放宽掩蔽；维持 12-17～24 随批清，余量不变 | [SH-206 卡](../../issues/selfhost/sh206-string-map-edge-cases.md) · D-35 |
| 5 | **M0 签收** | ✅ **verified**：规范 accepted + REV 终审（`ef2a32d48`）+ M0 双签（12-15，`679996b8b`）+ 定标三件（`02c03e5d3` REQ-1/2/5）+ 七要素放置表判据可复跑（`test/memory/README.md`）；**M3–M5 provisional 转正式（P4 行日期不变）**，M6 挂 2.0 维持 | [memory-model.md](../memory-model.md) §12 · [test/memory/README.md](../../test/memory/README.md) |
| 6 | **D-23 p88 重 pin 签收** | ✅ PASS：链尾 191151 权威口径在案；演进链完整（191151 → SH-205 +20 → 191171 → 段 0 拆分 192278 → p88 9/9 现值 192392）；初始行 191152 仅存历史 | [p88_metrics.md](../history/p88_metrics.md) L902-912 |
| 7 | **DOC-118 / SH-193 / SH-194 / TEST-34** | ✅ 均已闭环（verified/rejected），本窗零新增 | master-schedule §5.1 |
| 8 | **段 0 交付顺带确认**（D-38 前移件） | ✅ 三项齐：loader 双扩展名（v1-PH-8 已含，N3 歧义验收）+ 一文件一 trait 收紧（`680a87403`）+ FieldRow.trait.ct 示范（`81c81cc31`）；段 0 完成，段 1（02-16～20）就绪核对 13/13 | `680a87403` · `81c81cc31` · [普查报告](lang73-census-report.md) |
| 9 | **版本合规缺口（打回，不阻塞）** | SH-155/165/203/217 已修未发版——按 V-3/D-20④ **打回 DEV 于 M1 批收口（12-25～01-02）补 CHANGELOG+tag**，与 SH-166 残留同批按序取号（v1.8.3 起） | D-20④ 收口三件套 |

> 窗内余项：SH-190 复现实验（DEV 线 12-18～24）与 SH-206 施工（随批清）由 DEV 推进，REV 不再插手；本窗 REV 裁决面至此清空。

## 收口口径

- 每项裁决在对应文档回链（勾选 + 日期 + 结论一句话）；
- 本卡整体收口时 `git status -sb` 必须 `0 ahead / 0 dirty`（[D-092](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-092.md) 第 3 条）；
- 五项全部落定后，本卡转 REV 复核记录归档。
