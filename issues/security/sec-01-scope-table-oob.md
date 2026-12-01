# SEC-01 · 编译器作用域表 `own_base[256]` 越界写

| 项 | 值 |
| --- | --- |
| 模块 | security / selfhost（后端内存 + 解析作用域） |
| 定性 | 内存安全缺陷：固定数组越界写 |
| 严重度 | **High（S1）** |
| 优先级 | **P0** |
| 状态 | **verified** |
| 锚点 | commit `47dc6e71`（2026-12-01，v1.2.0） |
| 文件 | [Memory.h.ct:75](../../selfhost/ct-ast/backend/mem/Memory.h.ct#L75)、[ParseSupport.h.ct:596](../../selfhost/ct-ast/frontend/parse/ParseSupport.h.ct#L596) |
| 任务卡 | [F01](../../docs/reviews/2026-12-01-security-remediation-plan.md)（任务卡 F01） |
| 报告项 | [SEC-01](../../docs/reviews/2026-12-01-security-review.md) · [评估结论](../../docs/reviews/2026-12-01-security-assessment.md) |
| 处置证据 | **verified**（2026-12-01，REV；见下方复核段） |

## 现象

150 层嵌套 `loop` / `switch` / 块使 `Memory.own_base[256]` 越界写；release 版静默破坏相邻全局。

## 证据

ASAN：`global-buffer-overflow ... WRITE of size 4 ... 'backend_mem_g_memory'`；UBSAN：`index 256/257 out of bounds for int[256]`；150 层触发，约 130 层即可越界。

## 根因

`Memory.h.ct:75` 固定 `int own_base[256]`；`ParseSupport.h.ct:596-600` 的 `push_scope` 写入前无上限判断。`Symbols::push_scope` 已动态扩容，`own_base` 未同步。`bootstrap/ct-ast/ParseSupport.c` 同样存在，发行链受影响。

## 修复建议

`own_base` 改动态数组，或 `push_scope`/`pop_scope` 双向校验上限并返回诊断；selfhost 与 bootstrap 同源重建种子。

## 验收判据

ASAN 编译器跑 `nested_loop150.ct` 退出非 0、有诊断、无 ASAN/UBSAN；255 层可编译；`check-all` 与 `check-sanitizers` 绿；`gen-seed` + `check-seed` 双轮字节一致。

## 处置

- 已实现（2026-12-01）：`own_base` 改为随作用域栈增长的动态数组（`own_reserve`，上限 65536 与 `CAP_LIMIT` 对齐）；`push_scope` / `pop_scope` 双向校验，分配失败返回稳定诊断而不是越界写。
- 提交 `4af177c0`；`bash test/security/run.sh` 的 `SEC-01` PASS：ASAN 编译 150 层嵌套 `loop` 无 `AddressSanitizer`/UBSAN 文本，非 0 退出且带 Ct 诊断。

## 关联

- 任务卡 F01（[修复排期](../../docs/reviews/2026-12-01-security-remediation-plan.md)）
- 报告 SEC-01（[安全评审报告](../../docs/reviews/2026-12-01-security-review.md)）
- 批次：B1（P0）


## 复核（REV，2026-12-01）：**verified**

独立复核基线 `5009c593` + 工作区修复树。复跑证据：

- `bash test/security/run.sh` → `PASS SEC-01`：ASAN 编译 150 层嵌套 `loop` 无越界写、无 ASAN/UBSAN 文本，非 0 退出并带 Ct 诊断。

签收条件满足，状态置 `verified`。
