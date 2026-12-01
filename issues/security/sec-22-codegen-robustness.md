# SEC-22 · 生成 C 的转义/mangle/保留名缺口

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（codegen） |
| 定性 | 产物健壮性：非法 C/碰撞/透传 |
| 严重度 | **Low（S3）** |
| 优先级 | **P3（下一迭代）** |
| 状态 | **open** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [EmitShell.h.ct](../../selfhost/ct-ast/backend/emit/EmitShell.h.ct) |
| 任务卡 | [F19a](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F19a） |
| 报告项 | [§6.2](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | 待修复（open）。修复后在「处置」段记录提交/测试，状态保持 `open` 直到 REV 复核为 `verified`。 |

## 现象

trigraph/裸换行生成非法 C；mangle 碰撞；C 关键字/宏名/保留前缀/attribute 透传无诊断。

## 证据

`??/` 吞闭引号；裸换行 cc 报 `missing terminating "`；`a::b::c` 与根 `a_b_c` 都生成 `a_b_c`；`inline`/`NULL`/`__attribute__((constructor))` 原样发出。

## 根因

emit 层未转义/未消歧；mangle 只做分隔符替换；无保留名诊断。

## 修复建议

转义或拒绝 trigraph/裸换行；mangle 加长度或哈希；关键字/宏/保留前缀诊断或改写；attribute 至少诊断。

## 验收判据

`b1_tri`/`b1_nl` 安全生成或拒绝；`b2_ns`/`b2_root` 不再碰撞；`b2_id_inline` 有诊断；`check-warnings` 绿。

## 处置

- 已实现（2026-12-01）：字面量中的裸换行与连续 `??` 被拒（`E-PARSE-017/018`）；声明名为 C 关键字/标准宏（`inline`、`NULL`、`errno` 等）被拒（`E-PARSE-021`）；`test/ast/p_sec19a.sh` 覆盖。
- 残余（未完成，保持 S3）：命名空间 `a_b_` 与根 `a_b_c` 的 mangle 碰撞未改命名（生成 C 命名契约冻结），也未对 `__attribute__` 透传加诊断；建议下一迭代引入保留前缀或链接期碰撞检测。提交 `6fb84aa6`。

## 关联

- 任务卡 F19a（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 §6.2（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：下一迭代（P3）

