# PKG-16 · index 契约面书面确认（3 项）

| 项 | 值 |
| --- | --- |
| 模块 | packages（跨仓契约确认） |
| 定性 | 契约面确认；不管理 index 的数据面与运营面 |
| 严重度 | Low（P2） |
| 锚点 | v0.79.0（2026-11-20）；2026-12-07 按所有者边界重定界 |
| 文件 | [契约 §11](../../docs/planning/ct-pkg-get-contract.md#L492-L504)、[评估](../../docs/reviews/2026-11-20-pkg-contract-proposal-eval.md) §5/§7 |
| 状态 | verified |
| 窗口 | **v1.3.5（已提前完成，2026-12-07）**：C-1…C-3 已书面确认并回填契约 §11/§12 |
| 处置证据 | **verified（2026-12-07）**：index 仓书面回复 C-1…C-3；五字段旧行 2026-11-20 已清零，index CI 当前不调用 `ct`，产物消费接受 `ct-linux-x64.tar.gz + .sha256` 且按具体版本固定 |
| 负责人 | REQ（对外索取）；EDITOR（契约 §11/§12 回填） |
| 关联 | [PKG-13](pkg-13-legacy-five-field-row-hard-error.md)、[PKG-14](pkg-14-ph83-index-verify-and-binary.md)、[D-014](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-014.md) |

## 1 边界（2026-12-07 重定界）

- **ct-lang 负责契约面**：索引行格式、`ct index verify` 语义、版本解析、产物 URL/摘要格式、废弃窗口。
- **ct-pkg/index 负责数据面与运营面**：包清单、行内容、发布节奏、脚本实现、凭据模型、内部废弃计划。
- 本卡只确认契约面；**不要求 index 提供内部排期、脚本实现细节或凭据模型**，也不替对方排期（DB-5 / CF-1）。
- 契约 §11 已按此边界分配归属；本卡只是把仍缺书面确认的契约面收口。

## 2 书面确认结果（2026-12-07）

| 编号 | 契约面 | 结论 | 证据 |
| --- | --- | --- | --- |
| C-1 | 五字段旧行清零的生效日期 | **已完成**：2026-11-20 21:53 (+0800)；该提交后 `index` 26 行全部六字段，五字段 0 行；当前 `origin/main` 用 ct v1.3.4 复核 `ct index verify` → `OK (11 rows)` | [index commit `3c636d59`](https://github.com/ct-pkg/index/commit/3c636d59e605d4a259c2e0ef1609263b9d15bb3f) |
| C-2 | index CI 如何钉 `ct` 版本 | **当前不钉**：index CI 只跑 shell，不安装/调用 `ct`；`gates.yml` 有 `no-ct` job 显式断言 runner 上没有 `ct`/`ct-ast`。若将来引入 ct，按 C-3 固定具体版本并校验 `.sha256`，不匹配即失败 | [index.yml](https://github.com/ct-pkg/index/blob/main/.github/workflows/index.yml) · [gates.yml](https://github.com/ct-pkg/index/blob/main/.github/workflows/gates.yml) |
| C-3 | `ct-linux-x64.tar.gz + .sha256` 是否作为契约化消费方式 | **接受**：作为 index CI 消费 ct 的唯一方式；按具体版本固定（如 1.3.4），必须校验同名 `.sha256`；不接受无摘要或滚动 `latest`，不匹配即失败 | 2026-12-07 index 仓书面回复 |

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

## 5 验收结果

1. index 仓已对 C-1…C-3 给出书面回复（日期 2026-12-07）。
2. REQ 已把结论回填到契约 §11 归属与 §12 修订记录，只记录契约面事实。
3. 本卡转 `verified`；index 内部脚本/凭据/包清单仍不纳入本仓验收。

## 6 历史

- 2026-11-20：随 v0-PH-83 立卡，原范围包含提案事实核实与跨仓时间表。
- 2026-11-22：REV 复核，确认索引 5 行六字段、`ct index verify` OK；因缺书面确认转 `deferred`。
- 2026-12-07：所有者裁定“ct-lang 决定契约，index 决定实现，靠契约保持一致”；本卡重定界为契约面 3 项，移出脚本废弃、凭据模型与包清单口径。无代码改动。
- 2026-12-07：index 仓书面回复 C-1…C-3；契约 §11/§12 回填完成，本卡转 `verified`。
