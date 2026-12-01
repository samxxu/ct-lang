# SEC-18 · 种子 `Vec.c` 容量 `int` 乘法溢出

| 项 | 值 |
| --- | --- |
| 模块 | security / bootstrap（冻结种子）+ selfhost |
| 定性 | 内存安全：整型溢出致欠分配 |
| 严重度 | **Low（S3，疑似）** |
| 优先级 | **P2** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Vec.c:260](../../bootstrap/ct-ast/Vec.c#L260) |
| 任务卡 | [F17](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F17） |
| 报告项 | [SEC-S1](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

`Vec` 容量按 `int` 相乘，超大元素/索引可整型溢出导致欠分配。

## 证据

`bootstrap/ct-ast/Vec.c:260` 起 `(size_t)(nc * (int)sizeof(v))` 先按 `int` 乘；容量倍增可溢出。

## 根因

`int` 运算后再转 `size_t`，无上界检查。

## 修复建议

容量与 `n*sizeof` 用 `size_t` + 上界检查；失败返回错误/受控 abort。

## 验收判据

`set(INT_MAX)`、`from(a, INT_MAX)` 不挂起；UBSAN 无 `signed-integer-overflow`；正常路径不变。

## 处置

- 已实现（2026-12-01）：`Vec` 的容量与字节计算改 `size_t`，并加 `(size_t)-1/sizeof` 与 `1<<30` 上界；`set` 的增长用 `1073741823` 上限防 `nc * 2` 回绕；越界改受控 `abort()` 而不是溢出后挂起。
- 提交 `4af177c0`（`lib/core/Vec.h.ct` 与重建的 `bootstrap/ct-ast/Vec.c`）；`bash selfhost/check-sanitizers.sh` OK（709 checks，无 sanitizer 报告）。

## 关联

- 任务卡 F17（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-S1（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B3+（本迭代收口）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `lib/core/Vec.h.ct` 容量/字节改 `size_t` 并加 `(size_t)-1/sizeof`、`1<<30` 上界；`bash selfhost/check-sanitizers.sh` 709/0。

签收条件满足，状态置 `verified`。
