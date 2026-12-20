# battle/s5-audit-gate-placement 裁决（EDITOR）

判决：**采 A（有限）**——source-audit 继续归属 `g1-source-audit`，但执行点允许放在 `selfhost/check-all.sh` 的 gate 8 之后，复用已构建的 `CT_AST_KEEP`；`tools/check.sh g1` 在 `CT_AST`/`CT_AUDIT_FACTS` 可用时调用同一 H 检查。该步骤必须作为硬 gate 出现在 check-all 输出中，缺编译器/缺 facts 不得静默绿；CI governance job 的覆盖缺口须在报告中显式声明，作为 S5 的已知边界，不伪装成 G1 全覆盖。

## 理由

- G1 在 check-all 顶部执行，编译器在 gate 8 才产生；不重复构建是硬约束；
- check-all 的 H 结论仍可阻断，且不会新增门禁编号；
- 但 D-074 的治理覆盖不能在报告里消失：必须注明 governance job G1 仅做无编译器门禁，source-audit 由 check-all/gate8 后执行。

## 后续

1. 增加/接线 source-audit gate（facts/cache/diff + baseline）；
2. CI/报告显式记录 governance 与 check-all 的覆盖差；
3. 完成后再进入 S5 验收。
