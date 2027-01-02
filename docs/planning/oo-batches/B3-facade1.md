# B3 facade 批 1

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：03-22～04-09
- Owner：DEV `dev-v136`
- 范围：TIR/TGraph、Expr、grammar 前 10 个 facade
- 验收：每批 `check-ast`；无空 facade；无新 `g_*`
- 回滚：按 subsystem

## 派工明细（H-04，GLM 2026-12-12；不改冻结字段）

> 批内 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 10–14。
> 开工闸门：S2-04 收口后开工（[oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §4：S2 未完整编译不进入批量 facade）。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S3-01 | TIR/TGraph 2 facade 并入 host | DEV `dev-v136` | 2–3 | 03-22～03-25 | S2-04 | 该 facade 名 `grep -rn 'ct_<Facade>' selfhost/ct-ast/` = 0；`bash selfhost/check-ast.sh` 0 failed | 单提交 revert |
| S3-02 | Expr/grammar A 4 facade | DEV `dev-v136` | 3–4 | 03-26～03-31 | S3-01 | 同上逐 facade = 0；无新 `g_*`（对照 `tools/check-naming.py --check` rc=0） | 按 facade 独立提交/回退 |
| S3-03 | Expr/grammar B 4 facade | DEV `dev-v136` | 3–4 | 04-01～04-06 | S3-02（同文件集不并行） | 同上；`python3 tools/check-oo-view.py --check` 数值不劣化 | 按 facade 独立提交/回退 |
| S3-04 | 批 1 编译/复核 | DEV + REV `review-p42` | 2–3 | 04-07～04-09 | S3-03 | `bash selfhost/check-ast.sh` 0 failed；`python3 test/docs/check-docs.py` 绿；REV 确认 diff 只含本批 10 facade | 批级 revert 演练一次 |

批出口：D-087 §3 全项；每批先补该批类型 DDR（缺则回补，不跳签）。

> 批内 facade 清单以 `type-spec.tsv` 当时的 `host-facade` 行为准（GLM 不在此逐名列全，避免漂移）；开工前 DEV 从 TSV 导出核对一次。
