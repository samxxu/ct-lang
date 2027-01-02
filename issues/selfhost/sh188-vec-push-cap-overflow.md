# SH-188 · `Vec::push` 容量倍增无上限（有符号 int 溢出 UB）

| 项 | 值 |
| --- | --- |
| 模块 | `lib/core` / Vec |
| 严重度 | **P1**（UB：`cap == 2^30` 时有符号溢出） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查 R2）**：验收项逐条对应提交 79f3750fd（红证）、48a2ead7f（修复：push 2^30 guard + goldens/p85 重钉）；REV 复核窗签收挂账。
| 窗口 | **01-13～01-15（正式）**（审计快赢包扩容 [D-10](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)；2026-12-16 USER 前移预案执行：SH-201 01-22～23、SH-195 D2 03 起，**本卡为硬前置**） |
| 锚点 | `v1.7.11` worktree，2026-12-13 |
| 来源 | [bootstrap C 审计处置](../../docs/reviews/2026-12-13-bootstrap-c-audit-disposition.md) R-9（外部报告 P1-3，本地复核确认） |

## 现象

`bootstrap/ct-ast/ct_runtime.c:622`（`ct_Vec_char_p_push`）与 `:709`
（`ct_Vec_int_push`，上游 `lib/core/Vec.h.ct`）：push 路径倍增
`nc = cap * 2` 前无上限检查；`set` 路径 `:585` 有
`if (i > 1073741823)` guard，push 缺失——`cap` 达 `2^30` 时有符号 `int`
溢出为 UB。另见 OOM 处理不一致（header 分配 `abort()`，data `realloc`
返回 0），该面归 [SH-155](sh155-oom-policy.md)。

**pass-2 审计补证（2026-12-13）**：报告独立复核同结论（报告基线点位
`ct_runtime.c:646-656`/`733-743`），并确认 `set` guard 常量为 `1073741823`
——与本卡修复方向完全一致，两源交叉印证。

## 修复方向

倍增前加 `if (self->h->cap > 1073741823) return 0;`（与 set guard 对齐；
返回策略随 SH-155 定稿统一）。

## 验收

- guard 存在且与 `set` 路径口径一致（上限常量单处定义或对齐说明）；
- 正常路径行为不变（小容量 push 语义不变）；
- 上游 `.ct` 修改 + seed 再生成；`check-all` 绿；ASan/UBSan 下大容量负例不触发 UB。

## 处置（DEV，2026-12-20）

- 修复：`Vec::push` 在 len==cap 且 `cap > 1073741823` 时返回 0，不再执行 `cap * 2` 有符号溢出；与 `set` 的 2^30 上限口径一致。
- 红证：`test/ast/sh188_vec_push_cap.sh`（`baseline: 5def2ee77`；构造 len=cap=2^30 的 `Vec<int>`，旧实现 abort）。
- 绿灯：探针通过；`check-seed` 两轮逐字节；p88 `emitted_after` 重 pin 为 193285；更新受影响的 sh130 goldens、34_loops golden、codegen goldens 与 P85 corpus manifest；`check-all` 16 硬门禁通过。
