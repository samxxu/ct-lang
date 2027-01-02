# SH-186 · EmitWriters `rtag` 未初始化（`-Wmaybe-uninitialized`）

| 项 | 值 |
| --- | --- |
| 模块 | emit / EmitWriters |
| 严重度 | P2（代码卫生；逻辑上受 `cur_ret` 不变性保护，属"也许未初始化"） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 e1edcb047（红证）、991e947dd（修复：rtag = 0）；REV 复核窗签收挂账。
| 窗口 | **审计快赢包**（GATE-SEC 窗前置段，见 §5.2；[D-094](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-094.md)） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-7（外部报告 P2-5，本地复核确认） |

## 现象

`bootstrap/ct-ast/EmitWriters.c:6152`：`const char * rtag;` 声明无初始化，
赋值发生在 `cur_ret != "void"` 分支内，使用在其后的 `else` 路径且隔着
`emit_expr` / `emit_node` 间接调用；GCC `-O1` 无法证明 `cur_ret` 跨调用不变，
报 `-Wmaybe-uninitialized`（EmitWriters.c 4 处使用点）。

## 修复方向

声明处初始化：`const char * rtag = 0;`（上游 `EmitWriters.h.ct`）。

## 验收

- `-O1` / `-O2` 下 0 警告（GCC 环境；clang 侧无回归）；
- 正常路径生成输出逐字节不变；
- 上游 `.ct` 修改 + seed 再生成；`check-all` 绿；seed 两轮逐字节。

## 处置（DEV，2026-12-20）

- 修复：`EmitWriters.ct` 的 `const char *rtag;` 改为 `const char *rtag = 0;`。
- 红证：`test/ast/sh186_rtag_init.sh`（`baseline: e1edcb047`，修复前缺少初始化）；测试通过生成 EmitWriters.c 的声明形态检查。
- 绿灯：探针通过；`check-seed` 两轮逐字节；p88 指标不变；`check-all` 16 硬门禁通过。
