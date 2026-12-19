# battle/s3-w-facts-gap 归档（closed）

| 项 | 值 |
| --- | --- |
| 状态 | `closed`（判决与 ADR 已落盘；不再开轮） |
| 争点 | 见 question.md |
| 轮次 | 1 |
| 判决 | 判决：**允许以 additive / schema-minor 方式扩展 ct-audit/v1 的 selected node facts**，用于 S3 的 W1/W3/W5/W6；不得改既有字段语义、不得把规则写进编译器、不得用源码正则/第二 parser 替代 AST facts。W2/W4 可先用现有 facts 实施；补 facts 的提交必须保留 S1 facts 夹具全绿并记录 schema minor。 |
| ADR | [（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）](../../（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）) |
| 用户裁定 | EDITOR 裁决：允许 additive/schema-minor 扩展 selected node facts；W2/W4 先走现有 facts，W1/W3/W5/W6 补 facts 后实施 |
| 关联 Issue | 见 question.md |
| 归档人 | EDITOR（2026-12-20） |
