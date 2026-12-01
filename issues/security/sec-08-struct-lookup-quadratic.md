# SEC-08 · struct 名查找二次复杂度

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（符号表） |
| 定性 | DoS：单文件 CPU/时间放大 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P2** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Symbols.h.ct:2021](../../selfhost/ct-ast/frontend/sym/Symbols.h.ct#L2021) |
| 任务卡 | [F11](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F11） |
| 报告项 | [SEC-08](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

struct 名查找线性扫描，链式 struct 规模翻倍时间约 4 倍。

## 证据

12.5k 用时 3.14s、25k 12.77s（≈4.07×）；报告 50k 为 54s/164MB。

## 根因

`Symbols.h.ct:2021-2038` 的 `find_struct` 线性；`add_struct` 不复用索引。

## 修复建议

struct 名查找改哈希索引；`add_struct` 维护索引；保持后声明遮蔽语义。

## 验收判据

50k 链 ≤5s；25k/12.5k ≤2.5×；输出与基线逐字节一致。

## 处置

- 已实现（2026-12-01，部分）：`add_struct` 维护 FNV-1a 名称索引（`sindex`），类型名同理（`tindex`），查找不再线性扫描；保持后声明遮蔽语义。
- 提交 `4af177c0`；`check-ast` 与 `test/pkg/run.sh` 绿。性能基线（5 万链 ≤5s）本轮未重测，报告 §G4 的测量口径仍适用。

## 关联

- 任务卡 F11（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-08（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3（P2）

