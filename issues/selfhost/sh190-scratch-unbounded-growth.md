# SH-190 · scratch 分配器无界增长（自举 RSS 上界）

| 项 | 值 |
| --- | --- |
| 模块 | source / Sh（scratch）、main |
| 严重度 | **待复现定性**（报告 P1；本地未复现其量级） |
| 状态 | **open** |
| 触发 | DEV 在受控容器（≤1 GiB RAM，GCC 12，Linux）复现外部报告的 OOM；复现 → P1 插队源码线；不复现 → P2，`scratch_mark()/scratch_reset()` 设计并入 M2 OOM 语义（与 [SH-155](sh155-oom-policy.md) 邻接评估） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-1（外部报告 P1-1） |

## 现象（机制属实，量级未复现）

- 机制：`Sh.c` 的 `scratch_dup/scratch_alloc/scratch_fmt` 每次 `malloc` 后入
  `keep` 列表；`main.c:707` 仅进程退出调用一次 `scratch_free_all`；
  parser/emitter 热路径每次调用分配满 `TEXT_LIMIT`（64 KiB）缓冲；
- 外部报告：954 MiB 容器（GCC 12）自举构建 718.2 MiB RSS 被 OOM-kill（rc=-9）；
- **本地复现（2026-12-13）**：同基线 `cdaad5296` 与当前 worktree 两版 seed，
  同命令 `ct build --emit-c -I selfhost/ct-ast selfhost/ct-ast/main.ct` 均
  **峰值 RSS ≈ 101 MiB、11.5s、rc=0**；完整 `check-seed.sh`（含两轮 fixpoint）全绿；
- **pass-2 审计补证（2026-12-13）**：机制进一步坐实——`scratch_alloc(TEXT_LIMIT)`
  在 `EmitWriters.c` 出现 **14 处**（HEAD `155caf583`；报告点位 `:1794`/`:2575` 为
  `cdaad5296` 行号）；`TypeInfer.c:1014` `tc_expr_type_text` 报告称 64 KiB
  `malloc/free` 1.3 万+ 次（Hello World ~870 MiB churn）。**churn（流量）≠ 峰值 RSS**，
  与本地 101 MiB 不矛盾但需实测裁决——DEV 受控容器复现仍为最终裁判，触发条件不变。

## 修复方向（定性后细化）

- 按编译单元 / 按函数发射设 scratch mark/reset 检查点；
- 短字符串路径避免分配满 `TEXT_LIMIT` 缓冲。

## 验收（定性后按 P1/P2 分别定）

- 复现环境红证 → 修复后峰值 RSS 显著下降且不再 OOM；
- 不复现 → 设计改进 + 大输入压力测试（合成 10× 自举语料）RSS 有界。
