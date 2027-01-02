# tag 候选清单草稿（01-12 publish 门 USER 拍板用）

| 项 | 值 |
| --- | --- |
| 状态 | **draft**（USER 2026-12-14 授权预备；01-12 publish 门拍板，tag 属所有者动作不代打） |
| 依据 | [D-005](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-005.md) V-3、[D-091](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-091.md)、[release-closeout-plan](release-closeout-plan.md)（PUBLISH_TAGS 白名单 + v1.7.0 后首 tag 走新链实测） |
| 基线 | 当前 worktree `1.7.11`；`v1.7.0` 之后尚无新 tag |

## 一、01-12 publish 门时点的候选（按 V-3 排队，号顺延）

| 序 | 内容 | 状态依赖 |
| --- | --- | --- |
| 下一 PATCH 号 | ~~SH-181~~ → **SH-178 批 1** | 裁决 2 已定护栏路径（USER 2026-12-15）：SH-181 不 bump 不占号；下一号 **v1.7.16 = SH-178 拆分批 1**（M0 裁定 §5.6），SEC 快赢包 1 月按序取号 |
| 再下一号 | **LANG-72**（`?` owning payload 泄漏，M2 首项） | 编译器行为变化 → 附 CHANGELOG + seed 重钉（D-091 同款要求） |
| （视裁决 1） | 记忆模型 M1 若被排进 01-12 前：SH-156/153/155/165/166 各一号 | REV 裁决 1；默认假定在 publish 后 |

> publish 白名单：`PUBLISH_TAGS` 固定为 01-12 实际发布的 tag（v1.7.0 后首 tag 走新链实测一次）。

## 二、01-12 之后的候选流（逐窗，号顺延）

| 窗 | 内容 | 预计 tag 数 |
| --- | --- | --- |
| 01-13～15 | 快赢包 12 项（SH-183~188/196/197/198） | 12（V-3 逐个） |
| 01-15～20 | GATE-SEC 6 项（SH-159~163 + CI-21；CI-21 为 CI 基建不产 tarball，是否打 tag 列待定） | 5–6 |
| 01-21～26 | SH-167、SH-154、B3/A3（含 LANG-64 `#line`，seed 重钉） | 4 |
| 01-27～02-06 | SEC 批 SH-170~174 + LANG-65 | 6 |
| 02-09～20 | SH-178/179/180 | 3 |
| tools-only（SH-194/208、DOC-86 等） | 门禁/工具/文档 | **0（推定豁免，待 USER 确认）**——先例：REF-3c 纯文档"不 bump 不打 tag" |

合计至 02-20：约 **30 个 tag**（V-3 原样）。

## 三、节奏三选一（01-12 拍板）

| 方案 | 内容 | 利 | 弊 |
| --- | --- | --- | --- |
| **甲（V-3 原样）** | 一修复一 PATCH 一 tag | 粒度细、单修复可 pin/回滚、零纪律改动 | 02-20 前 ~30 个 tag，CHANGELOG/白名单维护频繁 |
| **乙（攒批）** | 按窗合并（如快赢包 12 项 = 1 个 PATCH） | tag 压到 ~8 个 | **违反 V-3"不同 issue 不得合并"字面**，需 USER 明示修订；回滚粒度粗 |
| **丙（折中，建议）** | 安全修复（SEC/快赢包）保持 V-3 逐个；**tools/门禁/文档类明确豁免不打 tag**（写入 V-3 豁免条款） | 追溯性保留、tag 数降 ~1/4、纪律只加豁免不破原则 | 需在 D-005 补一行豁免条款 |

## 四、拍板清单（01-12 当日）

1. 节奏选甲/乙/丙（选乙或丙需同步修 [D-005](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-005.md) V-3）；
2. tools-only 豁免是否成立；
3. CI-21（CI 基建）是否打 tag；
4. SH-181 走哪条路（联动 REV 裁决 2）；
5. 确认 publish 白名单 tag 号与首 tag 新链实测安排；
6. **首 tag 发布演练时点**：release-closeout-plan §4 要求"一次真实 tag 发布演练"但无明确窗——建议 01-05～09（publish 前），或随 CI-22/23 验证顺带，拍板时定；
7. CHANGELOG 维护：文件已有（v1.7.3–v1.7.11 先例），确认"DEV 随每个 PATCH 附 CHANGELOG 条目"写入 V-3 或发布流程，避免 ~30 个 tag 时漏记。
