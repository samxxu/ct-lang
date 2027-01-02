# B6 命名/门禁

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：06-07～07-10
- Owner：DEV `dev-v136` / REV `review-p42`
- 范围：`ct_[a-z]` → `ct_[A-Z]` → Pascal；`naming_check`/`oo_check`
- 验收：源名 `ct_` 0；`c_name` ABI 对照；门禁负例
- 回滚：命名批次独立

## S6 派工明细（H-08，GLM 2026-12-12；不改冻结字段）

> S6 段 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 12–18。
> 开工闸门：S5.5-04 收口后开工（S5.5 未完成，S6 不改名）。基线计数（2026-12-12 S0-04）：`ct_lower=48`、`ct_upper=337`、`ct_unique=323`；只降不升。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S6-01 | `^ct_[a-z]` 48 个清理 | DEV `dev-v136` | 4–6 | 06-07～06-13 | S5.5-04 | `python3 tools/check-naming.py --check` 输出 `ct_lower=0`；`bash selfhost/check-ast.sh` 0 failed | 按类型分批提交/回退 |
| S6-02 | `^ct_[A-Z]` 337 个清理 | DEV `dev-v136` | 5–7 | 06-14～06-21 | S6-01（顺序按 D-087 §9.1：先小写后大写） | 同上 `ct_upper=0`、`ct_unique` 只降不升 | 按类型分批提交/回退 |
| S6-03 | B6a：`AmalgamTrim` / `OwnDecl` 改名关闭 | DEV `dev-v136` | 2–3 | 06-22～06-24 | S6-02 + type-cap 6 红处置（D-087 §9.2） | `python3 tools/type_cap_report.py --check` 该两行解除；`check-naming` `target_non_pascal=0` | 单提交 revert |
| S6-04 | C ABI 回归 | REV `review-p42` | 1–2 | 06-25 | S6-03 | 源名/C 名分离：`.abi.h` 与 [oo-cname-abi-baseline.tsv](../../design/oo-cname-abi-baseline.tsv) diff rc=0；goldens 不变 | 回归报告回链本文档 |

## S7 派工明细（H-09，GLM 2026-12-12；不改冻结字段）

> S7 段 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 6–9。
> 开工闸门：S6-04 收口后开工；S7 最后，不得提前接硬门禁（[oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §4）。
> B6b 前置：SH-178/179/180（Parser/LowerSession/PkgInstall）容量必须在 S7-01 接 CI 前清零（D-087 §9.2）。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S7-01 | naming/oo checker 接 CI（负例先红） | DEV `dev-v136` | 2–3 | 06-28～07-01 | S6-04 + B6b 清零 | 负例（facade、`ct_` target、非 owner `g_*`）在 CI 先红后绿；`bash selfhost/check-all.sh` exit 0 | 门禁开关单独 revert |
| S7-02 | B6b 三条容量收尾 | DEV `dev-v136` | 2–3 | 06-29～07-03（可与 S7-01 并行至 07-01） | SH-178/179/180 处置方案 | `python3 tools/type_cap_report.py --check` 0 violations；禁止 `--write-baseline` 掩盖 | 逐条单提交 revert |
| S7-03 | check-all 全绿收口 | DEV `dev-v136` | 1–2 | 07-06～07-08 | S7-01 + S7-02 | `bash selfhost/check-all.sh` exit 0；goldens/seed 两轮绿 | 批级 revert |
| S7-04 | 回滚演练/收口报告 | REV `review-p42` + EDITOR `judge-p39-2` 复签 | 1 | 07-09～07-10 | S7-03 | 每批单提交 revert 演练记录；收口报告回链 [oo-task-board.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-task-board.md)；OO 程序总收口 | — |

> 缓冲 07-13～07-17（失败重跑、回滚演练）见 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2。
