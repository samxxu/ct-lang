# phase-ID 编号账本（PN-6）

window: W2

> 迁移：DOC-74 / DOC-83，裁定 [D-019](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-019.md)；脚本 `tools/migrate-phase-ids.py`。
> 版本列是 PN-2 的规范化映射 `v<M>.<n>.0`；已收口的历史 tag 保留原偏移，见 [version-legacy-offsets.tsv](version-legacy-offsets.tsv)，迁移不改任何版本号。
> `battle/**`、历史 tag、历史提交信息与代码/测试字符串为原始证据，不在迁移范围（PN-5/PN-6）。
> `v1-PH-5` 于 2026-12-05 撤销：REF-1 归 `v1-PH-3` 第三阶段维护工作流，不新增 phase、不 bump。
> `v1-PH-5` 于 2026-12-09 按 [D-057](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-057.md) §2.7 恢复为正式 phase（静态方法统一为 `::`，`v1.5.0`）；V-1 要求 `MINOR == n` 且相对上一 phase 恰好 +1，故恢复原号而非改用 `v1-PH-6`。这是对 PN-7 的登记偏离（所有者已确认），2026-12-05 的撤销记录保留在本行。
> `v1-PH-4` 于 2026-12-08 恢复为正式 phase（trait C ABI adapter，`v1.4.0`）；原 vararg 糖取消记录保留在 `docs/history/revoked/v1-PH-4.md`。
> `v1-PH-7`（`v1.7.0`）为 LANG-61 指针型临时接收者的正式 phase，2026-12-10 已解冻并收口；卡已落库，故账本按 live 卡记 `migrated`，开工/收口记录见 [卡](../phases/v1-PH-7/card.md) 与 [selfhost 单写者队列](https://github.com/samxxu/ct-governance/blob/main/docs/planning/selfhost-writer-queue.md)。

> `v1-PH-8`（`v1.8.0`）为 LANG-73 编译器支持面（`.type.ct` / `.trait.ct` 形态硬错 + OO 门禁子节灰度）的正式 phase，2026-12-16 USER 批准方案 A 开卡，S0/S1 已交付、目标 12-24 前收口；见 [卡](../phases/v1-PH-8/card.md) 与 [任务派工](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md) D-21。

> `v1-PH-9`（`v1.9.0`）为 SH-225 字符串转换 API 对称化的**追溯登记卡**：版本 bump 于 2026-12-22 由 SH-225 A6 直接完成（USER 批准，收口提交 `32883685e` + tag `v1.9.0` + Release run `50975045022`），当时未开卡；2026-12-26 审计发现 V-1 登记缺口（MINOR 未挂 `v<M>-PH-<n>` 收口）后 USER 批准补卡。卡为登记性，不重做交付、不改 tag；交付证据单一事实源 = [SH-225 卡](../../issues/selfhost/sh225-string-conversion-symmetry.md) A6；一次性追溯，不开「先 bump 后补卡」先例。

| 旧 ID | 新 ID | 旧路径 | 新路径 | 版本 | 状态 |
| --- | --- | --- | --- | --- | --- |
| PH-5 | v0-PH-5 | docs/history/design/phase5.md | docs/phases/v0-PH-5/card.md | v0.5.0 | migrated |
| PH-6 | v0-PH-6 | docs/history/design/phase6.md | docs/phases/v0-PH-6/card.md | v0.6.0 | migrated |
| v1-PH-1 | v1-PH-1 | docs/design/v1-phase1-draft.md | docs/phases/v1-PH-1/card.md | v1.1.0 | migrated |
| v1-PH-2 | v1-PH-2 | docs/design/v1-phase2-draft.md | docs/phases/v1-PH-2/card.md | v1.2.0 | migrated |
| v1-PH-3 | v1-PH-3 | docs/design/v1-phase3-draft.md | docs/phases/v1-PH-3/card.md | v1.3.0 | migrated |
| v1-PH-4 | v1-PH-4 | — | docs/phases/v1-PH-4/card.md | v1.4.0 | migrated |
| v1-PH-5 | v1-PH-5 | — | docs/phases/v1-PH-5/card.md | v1.5.0 | migrated |
| v1-PH-6 | v1-PH-6 | — | docs/phases/v1-PH-6/card.md | v1.6.0 | migrated |
| v1-PH-7 | v1-PH-7 | — | docs/phases/v1-PH-7/card.md | v1.7.0 | migrated |
| v1-PH-8 | v1-PH-8 | — | docs/phases/v1-PH-8/card.md | v1.8.0 | migrated |
| v1-PH-9 | v1-PH-9 | — | docs/phases/v1-PH-9/card.md | v1.9.0 | migrated |
| PH-8 | v0-PH-8 | docs/history/design/phase8.md | docs/phases/v0-PH-8/card.md | v0.8.0 | migrated |
| PH-9 | v0-PH-9 | docs/history/design/phase9.md | docs/phases/v0-PH-9/card.md | v0.9.0 | migrated |
| PH-10 | v0-PH-10 | docs/history/design/phase10.md | docs/phases/v0-PH-10/card.md | v0.10.0 | migrated |
| PH-12 | v0-PH-12 | docs/history/design/phase12.md | docs/phases/v0-PH-12/card.md | v0.12.0 | migrated |
| PH-17 | v0-PH-17 | docs/history/design/phase17.md | docs/phases/v0-PH-17/card.md | v0.17.0 | migrated |
| PH-18 | v0-PH-18 | docs/history/design/phase18.md | docs/phases/v0-PH-18/card.md | v0.18.0 | migrated |
| PH-19 | v0-PH-19 | docs/history/design/phase19.md | docs/phases/v0-PH-19/card.md | v0.19.0 | migrated |
| PH-20 | v0-PH-20 | docs/history/design/phase20.md | docs/phases/v0-PH-20/card.md | v0.20.0 | migrated |
| PH-21 | v0-PH-21 | docs/history/design/phase21.md | docs/phases/v0-PH-21/card.md | v0.21.0 | migrated |
| PH-22 | v0-PH-22 | docs/history/design/phase22.md | docs/phases/v0-PH-22/card.md | v0.22.0 | migrated |
| PH-23 | v0-PH-23 | docs/history/design/phase23.md | docs/phases/v0-PH-23/card.md | v0.23.0 | migrated |
| PH-24 | v0-PH-24 | docs/history/design/phase24.md | docs/phases/v0-PH-24/card.md | v0.24.0 | migrated |
| PH-25 | v0-PH-25 | docs/history/design/phase25.md | docs/phases/v0-PH-25/card.md | v0.25.0 | migrated |
| PH-26 | v0-PH-26 | docs/history/design/phase26.md | docs/phases/v0-PH-26/card.md | v0.26.0 | migrated |
| PH-27 | v0-PH-27 | docs/history/design/phase27.md | docs/phases/v0-PH-27/card.md | v0.27.0 | migrated |
| PH-28 | v0-PH-28 | docs/history/design/phase28.md | docs/phases/v0-PH-28/card.md | v0.28.0 | migrated |
| PH-29 | v0-PH-29 | docs/history/design/phase29.md | docs/phases/v0-PH-29/card.md | v0.29.0 | migrated |
| PH-30 | v0-PH-30 | docs/history/design/phase30.md | docs/phases/v0-PH-30/card.md | v0.30.0 | migrated |
| PH-31 | v0-PH-31 | docs/history/design/phase31.md | docs/phases/v0-PH-31/card.md | v0.31.0 | migrated |
| PH-32 | v0-PH-32 | docs/history/design/phase32.md | docs/phases/v0-PH-32/card.md | v0.32.0 | migrated |
| PH-33 | v0-PH-33 | docs/history/design/phase33.md | docs/phases/v0-PH-33/card.md | v0.33.0 | migrated |
| PH-34 | v0-PH-34 | docs/history/design/phase34.md | docs/phases/v0-PH-34/card.md | v0.34.0 | migrated |
| PH-35 | v0-PH-35 | docs/history/design/phase35.md | docs/phases/v0-PH-35/card.md | v0.35.0 | migrated |
| PH-36 | v0-PH-36 | docs/history/design/phase36.md | docs/phases/v0-PH-36/card.md | v0.36.0 | migrated |
| PH-37 | v0-PH-37 | docs/history/design/phase37.md | docs/phases/v0-PH-37/card.md | v0.37.0 | migrated |
| PH-38 | v0-PH-38 | docs/history/design/phase38.md | docs/phases/v0-PH-38/card.md | v0.38.0 | migrated |
| PH-39 | v0-PH-39 | docs/history/design/phase39.md | docs/phases/v0-PH-39/card.md | v0.39.0 | migrated |
| PH-40 | v0-PH-40 | docs/history/design/phase40.md | docs/phases/v0-PH-40/card.md | v0.40.0 | migrated |
| PH-41 | v0-PH-41 | docs/history/design/phase41.md | docs/phases/v0-PH-41/card.md | v0.41.0 | migrated |
| PH-42 | v0-PH-42 | docs/history/design/phase42.md | docs/phases/v0-PH-42/card.md | v0.42.0 | migrated |
| PH-43 | v0-PH-43 | docs/history/design/phase43.md | docs/phases/v0-PH-43/card.md | v0.43.0 | migrated |
| PH-44 | v0-PH-44 | docs/history/design/phase44.md | docs/phases/v0-PH-44/card.md | v0.44.0 | migrated |
| PH-45 | v0-PH-45 | docs/history/design/phase45.md | docs/phases/v0-PH-45/card.md | v0.45.0 | migrated |
| PH-46 | v0-PH-46 | docs/history/design/phase46.md | docs/phases/v0-PH-46/card.md | v0.46.0 | migrated |
| PH-47 | v0-PH-47 | docs/history/design/phase47.md | docs/phases/v0-PH-47/card.md | v0.47.0 | migrated |
| PH-48 | v0-PH-48 | docs/history/design/phase48.md | docs/phases/v0-PH-48/card.md | v0.48.0 | migrated |
| PH-49 | v0-PH-49 | docs/history/design/phase49.md | docs/phases/v0-PH-49/card.md | v0.49.0 | migrated |
| PH-50 | v0-PH-50 | docs/history/design/phase50.md | docs/phases/v0-PH-50/card.md | v0.50.0 | migrated |
| PH-51 | v0-PH-51 | docs/history/design/phase51.md | docs/phases/v0-PH-51/card.md | v0.51.0 | migrated |
| PH-52 | v0-PH-52 | docs/history/design/phase52.md | docs/phases/v0-PH-52/card.md | v0.52.0 | migrated |
| PH-53 | v0-PH-53 | docs/history/design/phase53.md | docs/phases/v0-PH-53/card.md | v0.53.0 | migrated |
| PH-54 | v0-PH-54 | docs/history/design/phase54.md | docs/phases/v0-PH-54/card.md | v0.54.0 | migrated |
| PH-57 | v0-PH-57 | docs/history/design/phase57.md | docs/phases/v0-PH-57/card.md | v0.57.0 | migrated |
| PH-59 | v0-PH-59 | docs/history/design/phase59.md | docs/phases/v0-PH-59/card.md | v0.59.0 | migrated |
| PH-62 | v0-PH-62 | docs/history/design/phase62.md | docs/phases/v0-PH-62/card.md | v0.62.0 | migrated |
| PH-63 | v0-PH-63 | docs/history/design/phase63.md | docs/phases/v0-PH-63/card.md | v0.63.0 | migrated |
| PH-64 | v0-PH-64 | docs/history/design/phase64.md | docs/phases/v0-PH-64/card.md | v0.64.0 | migrated |
| PH-65 | v0-PH-65 | docs/history/design/phase65.md | docs/phases/v0-PH-65/card.md | v0.65.0 | migrated |
| PH-66 | v0-PH-66 | docs/history/design/phase66.md | docs/phases/v0-PH-66/card.md | v0.66.0 | migrated |
| PH-67 | v0-PH-67 | docs/history/design/phase67.md | docs/phases/v0-PH-67/card.md | v0.67.0 | migrated |
| PH-68 | v0-PH-68 | docs/history/design/phase68.md | docs/phases/v0-PH-68/card.md | v0.68.0 | migrated |
| PH-69 | v0-PH-69 | docs/history/design/phase69.md | docs/phases/v0-PH-69/card.md | v0.69.0 | migrated |
| PH-70 | v0-PH-70 | docs/history/design/phase70.md | docs/phases/v0-PH-70/card.md | v0.70.0 | migrated |
| PH-71 | v0-PH-71 | docs/history/design/phase71.md | docs/phases/v0-PH-71/card.md | v0.71.0 | migrated |
| PH-72 | v0-PH-72 | docs/history/design/phase72.md | docs/phases/v0-PH-72/card.md | v0.72.0 | migrated |
| PH-73 | v0-PH-73 | docs/history/design/phase73.md | docs/phases/v0-PH-73/card.md | v0.73.0 | migrated |
| PH-74 | v0-PH-74 | docs/history/design/phase74.md | docs/phases/v0-PH-74/card.md | v0.74.0 | migrated |
| PH-75 | v0-PH-75 | docs/history/design/phase75.md | docs/phases/v0-PH-75/card.md | v0.75.0 | migrated |
| PH-76 | v0-PH-76 | docs/history/design/phase76.md | docs/phases/v0-PH-76/card.md | v0.76.0 | migrated |
| PH-77 | v0-PH-77 | docs/design/phase77.md | docs/phases/v0-PH-77/card.md | v0.77.0 | migrated |
| PH-78 | v0-PH-78 | docs/design/phase78.md | docs/phases/v0-PH-78/card.md | v0.78.0 | migrated |
| PH-79 | v0-PH-79 | docs/design/phase79.md | docs/phases/v0-PH-79/card.md | v0.79.0 | migrated |
| PH-80 | v0-PH-80 | docs/design/phase80.md | docs/phases/v0-PH-80/card.md | v0.80.0 | migrated |
| PH-81 | v0-PH-81 | docs/design/phase81.md | docs/phases/v0-PH-81/card.md | v0.81.0 | migrated |
| PH-82 | v0-PH-82 | docs/design/phase82.md | docs/phases/v0-PH-82/card.md | v0.82.0 | migrated |
| PH-83 | v0-PH-83 | docs/design/phase83.md | docs/phases/v0-PH-83/card.md | v0.83.0 | migrated |
| PH-84 | v0-PH-84 | docs/design/phase84.md | docs/phases/v0-PH-84/card.md | v0.84.0 | migrated |
| PH-85 | v0-PH-85 | docs/design/phase85.md | docs/phases/v0-PH-85/card.md | v0.85.0 | migrated |
| PH-86 | v0-PH-86 | docs/design/phase86.md | docs/phases/v0-PH-86/card.md | v0.86.0 | migrated |
| PH-87 | v0-PH-87 | docs/design/phase87.md | docs/phases/v0-PH-87/card.md | v0.87.0 | migrated |
| PH-88 | v0-PH-88 | docs/design/phase88.md | docs/phases/v0-PH-88/card.md | v0.88.0 | migrated |
| v1-PH-0 | v1-PH-0 | docs/design/v1-phase0.md | docs/phases/v1-PH-0/card.md | v1.0.0 | migrated |

## 窗口推进

- **W0**（迁移前）：卡片位于 `docs/design/phaseNN.md` / `docs/history/design/phaseNN.md`，裸 `PH-<n>` 为唯一形态。
- **W1**（脚本预检）：账本先建、迁移脚本以双认窗口 discover 旧卡；本仓与重命名同批落地，不单独提交 W1 中间态。
- **W2**（本提交）：重命名落地，只认 `v<M>-PH-<n>`；裸 `PH-<n>` 负例见 `test/gates/phase_id_test.sh`（先红后绿）。
- **W3**：`v1.0` 开卡后由 REQ 推进；W3→W2 不回溯。
