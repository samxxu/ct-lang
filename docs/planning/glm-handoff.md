# GLM 排期交接（2026-12-12）

> 对象：GLM（排期/计划/文档执行者）。  
> 原则：GLM 只做排期、计划、任务卡、验收口径、状态归一；不写源码。  
> 代码归 DEV `dev-v136`；复核归 REV `review-p42`；签收归 EDITOR `judge-p39-2`。

## 1 当前事实（不要再重复做）

已完成：

- S0：done；
- S0.5：done（517/517 DDR，REV PASS）；
- S1-01～S1-04：done；
- LANG-63：verified（`--deny-deprecated` 已实现）；
- LANG-67：verified（Rc 别名/2.0 硬切）；
- LANG-70：verified（memory-model accepted）；
- LANG-71：verified（unsafe 调用边界）。

仍未完成：

- S1-05、S1-06；
- S2–S7（28 个任务）；
- LANG-66、LANG-69；
- CI-22、CI-23；
- 最终 publish 门。

## 2 任务顺序

### H-01 状态归一（S）

- 核对 `oo-task-board.md`、`blocker-resolution-plan.md`、`oo-refactor-schedule.md` 三者状态一致；
- 确认 LANG-63/67/70/71 不再出现在“待签/待做”；
- 确认 S0.5 已关闭，S1-05/S1-06 仍 open；
- 交付：更新后的三份文档 + `check-docs` 输出；
- 禁止改源码。

### H-02 S1 收口卡（S）

- 写 `docs/planning/s1-closeout.md`：
  - S1-05：strict `CT_C_BOUNDARY` 下 6 条已知红（`p64_freestanding`、`lang32/r2`、`lang32/t`、`lang37/format`、`lang43/payload`、`PH-72-R1 maxcalls`）；
  - 归因：SH-158 strict 边界，不属 S1-03；
  - S1-06：REV 复核 `c8e16c4f9`/`ae8185482`/`a2d0c3a72` 的 revert 演练；
  - 结论：S1 是否可收口、是否另立 SH-158 后续；
- 交付：收口卡 + 证据引用；
- 不写代码、不签 issue。

### H-03 S2 CallTemps 卡（M）

- 为 S2-01～S2-04 补：owner、effort、start/end、依赖、verify 命令；
- 数字：7 实例方法、109 调用点、0 `g_calltemps`/`ct_CallTempsNs`；
- 交付：更新 `oo-task-board.md` 或 `docs/planning/oo-batches/B2-calltemps.md`；
- 验收：`check-docs` + 每项 verify 可执行。

### H-04 S3 facade 批 1 卡（M）

- S3-01～S3-04，TIR/TGraph、Expr、grammar 前 10 个 facade；
- 每项 owner/effort/verify/回滚；
- 交付：S3 卡。

### H-05 S4 facade 批 2 卡（M）

- S4-01～S4-04，LIR/semantics/source/build；
- 每项 owner/effort/verify/回滚；
- 交付：S4 卡。

### H-06 S5 accessor/global 卡（M）

- S5-01～S5-04，98 accessor、140 `g_*`；
- 明确 owner 表、view/behavior 分类、写穿清零；
- 交付：S5 卡。

### H-07 S5.5 c_name 卡（M）

- S5.5-01～S5.5-04；
- 37 个 raw C 名、ABI baseline、3 条负例；
- 交付：S5.5 卡。

### H-08 S6 命名卡（M）

- S6-01～S6-04；
- `ct_[a-z]`/`ct_[A-Z]`、B6a、ABI 回归；
- 交付：S6 卡。

### H-09 S7 门禁卡（M）

- S7-01～S7-04；
- naming/oo checker 接 CI、B6b 三条容量、check-all、回滚；
- 交付：S7 卡。

### H-10 LANG-66 TypeId 决策（S）

- 只做 decision 记录：
  - accepted：TypeId 图/迁移排 v2；
  - deferred：触发条件=深泛型/`MAX_TEXT=160` 实地阻塞；
- 交付：`docs/decisions/D-088.md` 或 issue 决策段；
- 不写实现。

### H-11 LANG-69 DX 决策（S）

- 只做 decision：
  - 1.x 最小 LSP/fmt/test 范围；
  - 或 deferred + 触发条件；
- 交付：decision/issue 决策段。

### H-12 CI-22/23 发布链收口计划（M）

- 只写计划，代码归 DEV：
  - CI-22：release 复用 `make-dist`/`check-dist-install`/`check-seed`，固定 tag，含 LICENSE/lib/core；
  - CI-23：seed/installer 校验 `MANIFEST.sha256`，文档 tag-pinned；
  - 3 条负例/条；
- 交付：`docs/planning/release-closeout-plan.md`；
- 验收：最终 publish 门清单。

### H-13 总排期/发布门更新（S）

- 更新 `oo-refactor-schedule.md`、`blocker-resolution-plan.md`、`roadmap`；
- 写明 S1 收口后 S2 才能开始；
- 最终 publish 门：CI-22/23 + release env/signing + dist/seed 全绿；
- 交付：更新文档 + check-docs。

## 3 GLM 禁止

- 不改 `selfhost/**`、`tools/**`、测试源码；
- 不替 DEV 实现；
- 不把 open 写成 verified；
- 不自行签 EDITOR/REV；
- 不删旧证据；
- 不碰 `docs/history/p88_metrics.md` 等他人未提交改动；
- 不新增 phase、不 bump/tag/push。

## 4 验收

每个 H 任务：

- 有唯一交付物；
- 有命令/阈值；
- 可单独提交、可回滚；
- `python3 test/docs/check-docs.py` 绿；
- 文档 ≤300 行。

## 5 提示词（复制给 GLM）

```text
你在 /Users/samxx/dsh-ws/ct-lang 工作。先读：
- docs/planning/glm-handoff.md
- docs/planning/oo-task-board.md
- docs/planning/blocker-resolution-plan.md
- docs/planning/oo-refactor-schedule.md
- docs/reviews/2026-12-12-oo-s0-freeze-rev3.md（S0/S0.5 已完成）
- docs/decisions/D-087.md

你的职责：只做排期、计划、任务卡、验收口径、状态归一和文档落库；不写源码，不改 selfhost/**、tools/**、测试源码，不替 DEV 实现，不自签 issue。

按 H-01→H-13 顺序做：
1) 先归一状态，确认 LANG-63/67/70/71 已 verified、S0/S0.5 done、S1-05/06 仍 open；
2) 写 S1 收口卡，列出 strict 6 红与 SH-158 归因，不写代码；
3) 为 S2–S7 的 28 个任务补 owner/effort/日期/依赖/verify/回滚；
4) 给 LANG-66、LANG-69 各写一个 decision（accepted 或 deferred+触发条件）；
5) 写 CI-22/23 发布链收口计划（代码归 DEV，你只写计划/负例/验收）；
6) 更新总排期与最终 publish 门。

每一步：一次提交只做一件事；提交前跑 `python3 test/docs/check-docs.py`；不碰他人未提交改动；完成后返回：
- 改了哪些文件；
- 每个 H 任务的状态；
- 剩余需 DEV/REV/EDITOR 的动作；
- 是否存在阻塞。
```
