# B1 TModule

| 项 | 值 |
| --- | --- |
| 卡状态 | **frozen** |
| 冻结日期 | 2026-12-12 |
| 签字 | ARCH `lead`（D-087 §9 / EDITOR 代签） |
| 锚点 | `3571d363e`；type-spec sha256 `2aa8a31e187163c49b58811e3768d4a7ca934d9e5dc3cbacd852688bda9f32c7` |


- 起止：02-08～03-05
- Owner：ARCH `lead` / DEV `dev-v136` / REV `review-p42`
- 范围：`TModule` + 6 个 `ct_Tmod*`
- 交付：48 方法、6 const `*_view`、`graph_has_cycle`、141 写穿归零
- 验收：`check-ast` 0 failed；`grep ct_Tmod` = 0；`check-oo-view` view_writes=0
- 回滚：TModule/TBuilder/Verifier + 文档单提交
