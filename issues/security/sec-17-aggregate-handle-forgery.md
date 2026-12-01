# SEC-17 · 聚合字面量伪造句柄头

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（聚合初始化）+ lib/core |
| 定性 | 内存安全：句柄 ABI 字段可写 |
| 严重度 | **Medium（S2）** |
| 优先级 | **P1** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [String.h.ct:43](../../lib/core/String.h.ct#L43)、[Vec.h.ct:52](../../lib/core/Vec.h.ct#L52) |
| 任务卡 | [F06](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F06） |
| 报告项 | [SEC-17](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

聚合字面量可写句柄内部字段，伪造 `String`/`Vec` 头，无 `unsafe` 即可越界读写/错误释放。

## 证据

`String s = { .ptr=buf, .len=4 }; s.release();` 被接受；ASAN `stack-buffer-underflow`，`String_release` 读 `buf-8`。

## 根因

聚合初始化未套用成员访问的句柄字段守护；`String.h.ct:43-46`、`Vec.h.ct:52-61` 的 ABI 字段可直接命名。

## 修复建议

O3：句柄命名字段聚合拒绝；非容器句柄位置聚合拒绝；`Vec/Map` 元素列表与 `{0}` 保留；普通结构体不受影响。F06 先落并独占 `E-TYPE-001`；LANG-45 后落、用 `E-TYPE-002`，共用检查器入口且不得放宽守护。

## 验收判据

命名字段/位置伪造均编译失败；正常聚合与 `Vec` 元素字面量可用；ASAN 探针干净；`check-ast`/`check-semantics` 绿。

## 处置

- 已实现（2026-12-01）：`use Drop` 句柄的命名字段/位置聚合在入口被拒；本次把既有守护映射为 `E-TYPE-001` 并登记码表。
- 提交 `6fb84aa6`；`bash test/security/run.sh` 的 `SEC-17` PASS；`test/ast/p_lang45.sh` 断言 `E-TYPE-001`。

## 关联

- 任务卡 F06（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-17（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B2（P1）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-17`（聚合伪造句柄现在编译期拒绝）。

签收条件满足，状态置 `verified`。
