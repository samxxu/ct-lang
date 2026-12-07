# PKG-16 · index 契约面书面确认（3 项）

| 项 | 值 |
| --- | --- |
| 模块 | packages（跨仓契约确认） |
| 定性 | 契约面确认；不管理 index 的数据面与运营面 |
| 严重度 | Low（P2） |
| 锚点 | v0.79.0（2026-11-20）；2026-12-07 按所有者边界重定界 |
| 文件 | [契约 §11](../../docs/planning/ct-pkg-get-contract.md#L492-L504)、[评估](../../docs/reviews/2026-11-20-pkg-contract-proposal-eval.md) §5/§7 |
| 状态 | deferred |
| 窗口 | **v1.3.5（已排期，2026-12-07）**：C-1…C-3 对外索取与回填；书面确认到位才转 verified |
| 处置证据 | **deferred（REQ，2026-11-22；2026-12-07 重定界：只保留契约面 3 项）**；触发：index 仓对 C-1…C-3 给出书面确认（工单/链接 + 日期） |
| 负责人 | REQ（对外索取）；EDITOR（契约 §11/§12 回填） |
| 关联 | [PKG-13](pkg-13-legacy-five-field-row-hard-error.md)、[PKG-14](pkg-14-ph83-index-verify-and-binary.md)、[D-014](../../docs/decisions/D-014.md) |

## 1 边界（2026-12-07 重定界）

- **ct-lang 负责契约面**：索引行格式、`ct index verify` 语义、版本解析、产物 URL/摘要格式、废弃窗口。
- **ct-pkg/index 负责数据面与运营面**：包清单、行内容、发布节奏、脚本实现、凭据模型、内部废弃计划。
- 本卡只确认契约面；**不要求 index 提供内部排期、脚本实现细节或凭据模型**，也不替对方排期（DB-5 / CF-1）。
- 契约 §11 已按此边界分配归属；本卡只是把仍缺书面确认的契约面收口。

## 2 待书面确认（3 项）

| 编号 | 契约面 | 为什么需要确认 | 可接受回复 |
| --- | --- | --- | --- |
| C-1 | 五字段旧行清零的生效日期 | ct 侧会对旧行按行硬错（PKG-13），消费方需要知道从哪天起不能再出现旧行 | 完成日期 / 承诺日期 + 工单或链接 |
| C-2 | index CI 如何钉 `ct` 版本 | 契约 §11 规定 Linux x64 产物归 ct-lang、index CI 钉版本；需要 URL/摘要与稳定性承诺 | 产物 URL、sha256、稳定性承诺、失败处理 |
| C-3 | `ct-linux-x64.tar.gz + .sha256` 是否作为契约化消费方式 | 这是 ct-lang 与 index CI 之间的产物接口，需要双方认可 | 接受；或给出替代产物形式与校验方式 |

## 3 已核实基线（不再要求对方重复提供）

- 索引基线：`ct-pkg/index` @ `0cdb132a179a9cfab5e339da9fec856ec4f29fcc`（`main`，2026-11-20）。
- `tools/` 清单与 `package-check.sh` / `gen-index.sh` / `verify-index.sh` 可按该 sha 取回。
- 2026-11-22 实测官方索引 5 行，全部六字段；`ct index verify` 返回 `OK (5 rows)`，五字段清零在事实层面已满足。
- [PKG-13](pkg-13-legacy-five-field-row-hard-error.md) 与 [PKG-14](pkg-14-ph83-index-verify-and-binary.md) 均已 `verified`。
- Linux x64 产物消费方式已记录在 [dist.md](../../docs/dist.md)：每个 MINOR 的 `ct-linux-x64.tar.gz` + `.sha256` 稳定 URL。

## 4 明确移出本卡（index 内部事务）

以下内容不再作为 ct-lang 的验收条件：

- `package-check.sh` / `gen-index.sh` / `refresh-index.sh` / `verify-index.sh` 的废弃责任人与版本；
- push tag / 建仓库的凭据模型与最小权限；
- “20+ 个包”的清单与字段分布（数据面；提案口径差异由提案方解释，不作为 ct-lang 门禁）。

契约 §11 已写明“index 仓脚本废弃 / CI 改造由 ct-pkg/index 确认时间表；本仓只提供契约与二进制”。

## 5 验收与转 verified

1. index 仓对 C-1…C-3 给出可引用的书面回复（工单/链接 + 日期）；口头确认不算。
2. REQ 把结论回填到契约 §11 归属与 §12 修订记录，只记录契约面事实，不记录对方内部排期。
3. 回填完成即转 `verified`；若某项暂未确认，记录“未确认 + 预计日期”，保持 `deferred`。

## 6 历史

- 2026-11-20：随 v0-PH-83 立卡，原范围包含提案事实核实与跨仓时间表。
- 2026-11-22：REV 复核，确认索引 5 行六字段、`ct index verify` OK；因缺书面确认转 `deferred`。
- 2026-12-07：所有者裁定“ct-lang 决定契约，index 决定实现，靠契约保持一致”；本卡重定界为契约面 3 项，移出脚本废弃、凭据模型与包清单口径。无代码改动。
