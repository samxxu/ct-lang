# B5 accessor/global

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：05-03～05-14
- Owner：DEV `dev-v136`
- 范围：98 accessor、140 `g_*` owner
- 验收：`*_view` const；写穿 0；非 owner `g_*` 0
- 回滚：按 owner 组

## 派工明细（H-06，GLM 2026-12-12；不改冻结字段）

> 批内 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 8–12。
> 开工闸门：S4-04 收口后开工；S5-01/S5-02 可并行（不同文件集），S5-03 依赖两者。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S5-01 | 98 accessor 逐项分类：view / behavior | ARCH `lead` 分类 + DEV `dev-v136` 落表 | 3–4 | 05-03～05-07 | S4-04 | 分类表逐行有 `view`/`behavior` 判定；behavior 项有宿主方法挂点；REV 抽样 ≥10% | 分类表单文件 revert |
| S5-02 | 140 `g_*` owner 表（owner 唯一） | ARCH `lead` | 2–3 | 05-03～05-06 | S4-04（与 S5-01 并行） | owner 表 140 行逐行有唯一 owner；`grep -rn '^static .* g_[a-z]' selfhost/ct-ast/` 计数入表 | owner 表单文件 revert |
| S5-03 | const view 落地 / 写穿清零 | DEV `dev-v136` | 2–3 | 05-08～05-12 | S5-01 + S5-02 | `python3 tools/check-oo-view.py --check` rc=0（`view_writes=0`）；`bash selfhost/check-ast.sh` 0 failed | 按 accessor 组分批提交/回退 |
| S5-04 | 批复核（无新 `g_*`） | REV `review-p42` | 1–2 | 05-13～05-14 | S5-03 | owner 表计数 140 只降不升；diff 只含本批；`python3 test/docs/check-docs.py` 绿 | 批级 revert 演练一次 |

批出口：D-087 §3 全项；非 owner 访问 `g_*` 记违规清单，随 S7 门禁红。
