# battle/s225-c2-tostring 归档（closed）

| 项 | 值 |
| --- | --- |
| 状态 | `closed`（判决与 ADR 已落盘；不再开轮） |
| 争点 | 见 question.md |
| 轮次 | 1 |
| 判决 | 判决：**C2 的“恒等”前提不成立；在获得独立深拷贝替换 API 与完整调用点迁移方案前，保留 `String::to_string()` 的当前深拷贝语义**。不要把 `copy()` 当作删除后的替代（它是共享引用，会改变 p81 语义），也不要未经调用点迁移就删除。 |
| ADR | [（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）](../../（未登记 ADR：按 §7.12 补 docs/decisions/D-<n>.md）) |
| 用户裁定 | EDITOR 裁决：C2 前提不成立，保留 String::to_string 深拷贝；REQ 修订卡片/另立迁移方案后再删除 |
| 关联 Issue | 见 question.md |
| 归档人 | EDITOR（2026-12-20） |
