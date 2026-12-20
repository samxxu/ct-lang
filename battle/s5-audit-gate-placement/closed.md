# battle/s5-audit-gate-placement 归档（closed）

| 项 | 值 |
| --- | --- |
| 状态 | `closed`（判决与 ADR 已落盘；不再开轮） |
| 争点 | 见 question.md |
| 轮次 | 1 |
| 判决 | 判决：**采 A（有限）**——source-audit 继续归属 `g1-source-audit`，但执行点允许放在 `selfhost/check-all.sh` 的 gate 8 之后，复用已构建的 `CT_AST_KEEP`；`tools/check.sh g1` 在 `CT_AST`/`CT_AUDIT_FACTS` 可用时调用同一 H 检查。该步骤必须作为硬 gate 出现在 check-all 输出中，缺编译器/缺 facts 不得静默绿；CI governance job 的覆盖缺口须在报告中显式声明，作为 S5 的已知边界，不伪装成 G1 全覆盖。 |
| ADR | [（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）](../../（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）) |
| 用户裁定 | EDITOR 采 A 有限：check-all gate8 后执行 g1-source-audit，G1 在 compiler/facts 可用时调用；CI coverage gap 必须显式 |
| 关联 Issue | 见 question.md |
| 归档人 | EDITOR（2026-12-20） |
