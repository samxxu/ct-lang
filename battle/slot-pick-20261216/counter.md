# battle `slot-pick-20261216` · 反方席（REV，`seat-b-rev`）

## 立场

只认独立复现；台账说「已做」不算，台账说「未到」也不算。默认假设排期文档陈旧
（`post-oo-queue-ordering.md` 执行纪律「防台账陈旧，历史教训 #6」）。

## F1 — 方法学纠错（写进账，避免下一轮重犯）

1. **不能用 front-matter 扫状态**：519 张卡中 466 张的状态只在 `| 状态 |` 表格行里，
   按 `^status:` 扫会得出「全部已关」的假结论。必须扫表格行。
2. **M0 签收行不在 `memory-model.md`**：那里 `:3-4` 只有 EDITOR `judge-p39-2` 2026-12-12
   的 **LANG-70 文档**签收，M0 的 REQ/ARCH 两行只在 `m0-prep-answers.md:74/:88`。
   我第一遍读错，已更正。

## F2 — CI-21 反证成立

卡片 `ci-21:9` 写 `12-15～17（master-schedule §5.1）`，而
`master-schedule.md:90` 与 `task-dispatch:46` 都是 `01-17～21`，改动来自 `9528c20b7`（D-19）。
卡自 `48794f8ac`（12-14）未动。**§5.2 胜**：它是后改的机械表，§5.1 是快照。
旁证：`sh159-163` 五张兄弟卡仍挂 `01-15～20（起点微调待 REV 裁决 5）`，同样是陈旧窗-
（`rev-review-window-2026-12.md` 裁决 5 已径行定为顺延，卡片未回写）。

## F3 — SH-193 反证：**未收口**，但剩余动作是复核

已在 HEAD 复跑（rc=0）：

```console
$ bash tools/check.sh g1
g1: OK (phase IDs all v<M>-PH-<n>, window W2; 81 card(s), 81 ledger row(s))
g1: OK (12 active phase cards: title/status/tasks/exit-criteria/version-minor)
free_fn_check: OK (23 unit(s), 0 legacy free function(s), 130 tagged exception(s))
type_level_check: OK (239 behaviour type(s), 1 pinned type(s), 0 new free instance/factory)
```

接线在 `selfhost/check-all.sh:49`；负例 `test/gates/sh193_g1_negative.sh` 存在并接入
`ci.yml:193`。修复提交 `cecde107e` 是 HEAD 祖先。

但卡本身按 §5.4 不成立为「已收口」：处置段留 `⟨待最终链值⟩` 占位、未写修复 sha、
验收要求的负例没有贴原始输出。**所以它是 open，且过期。**

## F4 — 收敛

两席在「SH-193 是唯一到期未收口项」上一致；分歧只在**执行形态**：
A 说「只做复核」，F3 说「复核 + 把占位补成实测」。合成裁定：**复核并把证据补进卡**，
不动源码、不动门禁、不放宽基线。

## F5 — 什么能推翻

`cecde107e` 若不在 HEAD 祖先，或 `check.sh g1` 在干净归档上红 → SH-193 退回 DEV 任务。
