# SEC-19 · `lib/core` Vec `n*sizeof` / `cap*2` 溢出

| 项 | 值 |
| --- | --- |
| 模块 | security / lib/core + selfhost |
| 定性 | 内存安全：整型溢出致欠分配 |
| 严重度 | **Low（S3，疑似）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Vec.h.ct:101](../../lib/core/Vec.h.ct#L101)、[Vec.h.ct:175](../../lib/core/Vec.h.ct#L175) |
| 任务卡 | [F17](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F17） |
| 报告项 | [SEC-S3](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`lib/core` Vec 的 `n*sizeof` 与 `cap*2` 用 `int` 运算，超大容量欠分配。

## 证据

`Vec.h.ct:101`、`175-207`；无溢出检查。

## 根因

同 SEC-18，出现在自举运行时副本。

## 修复建议

统一 `size_t` + 上界检查。

## 验收判据

超大容量受控失败；正常扩容不变；`check-sanitizers` 绿。

## 处置

- 已实现（2026-12-01）：`Vec` 尺寸乘法统一 `size_t` 并加上界检查，超大容量受控失败；正常扩容路径不变。
- 提交 `4af177c0`（`lib/core/Vec.h.ct` 与重建的 `bootstrap/ct-ast/Vec.c`）；`bash selfhost/check-sanitizers.sh` OK（709 checks，无 sanitizer 报告）。

## 关联

- 任务卡 F17（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-S3（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3+（本迭代收口）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `Vec` 尺寸乘法统一 `size_t` 并带上界；`bash selfhost/check-sanitizers.sh` 709/0。

签收条件满足，状态置 `verified`。
