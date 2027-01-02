# B2 CallTemps

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：03-08～03-19
- Owner：DEV `dev-v136`
- 范围：`CallTemps` + 109 调用点
- owner：Parser/ParseUnit session，无 `CallTemps::get()`
- 验收：`grep ct_CallTempsNs|g_calltemps` = 0；`check-ast` 0 failed
- 回滚：按 parser/session 调用方分批

## 派工明细（H-03，GLM 2026-12-12；不改冻结字段）

> 批内 DEV-day 合计对齐 [oo-refactor-schedule.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/oo-refactor-schedule.md) §2 的 7–10。
> 开工闸门：S1 收口（[s1-closeout.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/s1-closeout.md) §4 四项完成）后开工；S2-02 依赖 S2-01 签收。

| ID | 任务 | Owner | effort（DEV-day） | 起止 | 依赖 | verify 命令 | 回滚 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| S2-01 | CallTemps DDR 补签：责任/不变量/生命周期/无 `get` | ARCH `lead`（签收 REV `review-p42`） | 1–2 | 03-08～03-09 | S1 收口 | [oo-calltemps-ddr.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/oo-calltemps-ddr.md) 签字段 + `python3 tools/check-oo-ddr.py --check`（CallTemps 行 ddr_signed 非空） | DDR 单文件 revert |
| S2-02 | 7 实例方法落 `CallTemps` | DEV `dev-v136` | 2–3 | 03-10～03-13 | S2-01 | `grep -rn 'ct_CallTempsNs\|g_calltemps' selfhost/ct-ast/ | wc -l` = 0；`python3 tools/check-naming.py --check` rc=0 | 单提交 revert；`check-ast` 回退验证 |
| S2-03 | 109 调用点迁移（按 parser/session 分片） | DEV `dev-v136` | 3–4 | 03-12～03-17 | S2-02 | 每片 `bash selfhost/check-ast.sh` 0 failed；`grep -c 'CallTemps::' selfhost/ct-ast/**/*.ct` 只降不升 | 按调用方分片，每片独立提交/回退 |
| S2-04 | 编译/复核收口 | DEV + REV `review-p42` | 1 | 03-18～03-19 | S2-03 | `bash selfhost/check-ast.sh` 0 failed；`python3 test/docs/check-docs.py` 绿；REV 确认 diff 只含本批 | 批级 revert 演练一次 |

批出口（D-087 §3 全项）：DDR 签、调用点迁完、`check-ast` 0 failed、`check-docs` 绿、无新 facade/`g_*`/`ct_` 源类型、可单独回滚。

**S2-01 R2/R3 补充出口（2026-12-12，REV FAIL 修订）**：`CallTemps` 由 row 改
host（`selfhost/types.tsv` + type-spec 的 kind/action/7 方法、`globals: none`）+
type-spec 三行更正（`CallTemps` 7 方法、`ct_CallTempsNs` 删除/并入、
`ct_ParserScratch` 10→11 字段）+ `python3 tools/check-oo-ddr.py --check` 绿 +
`python3 tools/type_cap_report.py --check` 仍为原 6 条（无新增容量红）。
落点与入口见 [oo-calltemps-ddr.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/oo-calltemps-ddr.md) §归属与注入。
