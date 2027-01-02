# B4 facade 批 2

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：04-12～04-30
- Owner：DEV `dev-v136`
- 范围：LIR、semantics、source/build 其余 facade
- 验收：`check-ast`；`test/ir/run.sh <ct-ast>`；无空 facade
- 回滚：按 subsystem

## 派工明细（H-05，GLM 2026-12-12；不改冻结字段）

> 批内 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 10–14。
> 开工闸门：S3-04 收口后开工。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S4-01 | LIR 4 facade 并入 host | DEV `dev-v136` | 3–4 | 04-12～04-16 | S3-04 | 逐 facade `grep -rn 'ct_<Facade>' selfhost/ct-ast/lir/` = 0；`bash selfhost/check-ast.sh` 0 failed | 单提交 revert |
| S4-02 | semantics/ownership 3 facade | DEV `dev-v136` | 3–4 | 04-17～04-21 | S4-01 | 同上；`test/ir/run.sh <ct-ast>` 0 failed | 按 facade 独立提交/回退 |
| S4-03 | source/build 3 facade | DEV `dev-v136` | 2–3 | 04-22～04-25 | S4-02 | 同上；`python3 tools/check-naming.py --check` rc=0 | 按 facade 独立提交/回退 |
| S4-04 | 批 2 编译/复核 | DEV + REV `review-p42` | 2–3 | 04-26～04-30 | S4-03 | `bash selfhost/check-ast.sh` 0 failed；`test/ir/run.sh <ct-ast>` 0 failed；`python3 test/docs/check-docs.py` 绿；REV 确认 diff 只含本批 | 批级 revert 演练一次 |

批出口：D-087 §3 全项；IR 路径以 `test/ir/run.sh <ct-ast>` 为独立闸门（`<ct-ast>` 参数缺失是 REV rev3 §2 已点名的夹具问题，开工前由 DEV 修复夹具调用，不改 run.sh 语义）。
