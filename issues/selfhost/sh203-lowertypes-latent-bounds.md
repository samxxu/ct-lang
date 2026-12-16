# SH-203 · `LowerTypes` 三处潜在越界（当前被 `nitem < 64` 掩蔽）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/lir/LowerTypes.h.ct` |
| 严重度 | P2（latent：边界解除即触发；write-then-advance 反模式家族，SH-196 之外的又一处） |
| 状态 | open |
| 窗口 | **12-17～24 源码线空窗随批清（提前执行），余量 M1/M2 批间空隙，兜底 SH-195 窗（03-09～04-24）**（D-28 2026-12-16 USER 批准提前：PH-8 已收口、M1 未启动，空窗 8 天不浪费；原 D-25 归置"M1/M2 批间"作废） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-07（248 文件反模式全量扫查：59 处 offset-snprintf，经典型仅 SH-196 两处） |

## 现象

一处函数内三个缺陷（LowerTypes.h.ct:874-898）：

1. `:874` 预算把 `(e0 - fs)` 计一次，但 `t + fs` **写两次**（memcpy + snprintf），且
   `used += snprintf(...)` 无返回值检查；
2. `:883` `pl = strlen(prefix) + 10`，实际 `"ct_%s_retain(&"` 静态 12 字节，少留 2 字节；
3. `:896-898` 追加 `" }"` + NUL 共 3 字节，前置检查只保证剩 1 字节。

当前被 `LowerTypes.c:1806`（`nitem >= 64` 提前返回）与 `cap = 3*len + 4096` 掩蔽。

## 修复方向

- 预算改 `2*(e0-fs)`；`+10` → `+12`；`used + 3 >= cap` 前置检查；
- 统一检查 `snprintf` 返回值 `< 0 || >= cap - used`。

## 验收

- 压制解除负例：临时放宽 `nitem < 64`，`nf=140..180` 结构体过 ASan 无越界；
- 恢复掩蔽后 seed 两轮逐字节；`check-all` 绿；独立 PATCH。
