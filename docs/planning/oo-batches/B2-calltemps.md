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
