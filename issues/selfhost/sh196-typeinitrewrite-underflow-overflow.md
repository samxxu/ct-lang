# SH-196 · TypeInitRewrite `cname`/`fn_cn` 写出无边界检查（size_t 下溢堆溢出）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/semantics/TypeInitRewrite.h.ct`（bootstrap `TypeInitRewrite.c`） |
| 严重度 | **P1**（内存安全：截断后 `w > cap` → 下轮 `(size_t)(cap - w)` 下溢至 ~2^64 → 越界写） |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 503aabd48（红证）、ebbeeef56（修复）；REV 复核窗签收挂账。
| 窗口 | **01-13～15**（审计快赢包扩容，pass-2 审计 2026-12-13 USER 批准） |
| 锚点 | `b44096aff`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | bootstrap 审计第二轮报告（外部，抽验属实） |

## 现象

HEAD seed（`155caf583` 重钉）实测：`TypeInitRewrite.c:908`（`cname`）与 `:936`（`fn_cn`）
均为 `snprintf((out + w), (size_t)((cap - w)), "%s", ...)` 后直接 `w += (int)strlen(...)`，
**无前置 `w + n >= cap` 检查**——与相邻 `id` 分支（`:894` / `:943`，各有 cap 检查）形成对照
（报告基线 `cdaad5296` 行号 921/950，按 HEAD 重录）。

## 修复方向

- 两处写出前各加：`int clen = (int)strlen(cn); if (w + clen >= cap) return -1;`；
- 禁改 `bootstrap/**`（冻结 seed），修复落在 `selfhost/` 后 `gen-seed.sh` 重钉。

## 验收

- 负例：构造超长 `cname`/`fn_cn` 触发 `return -1` 路径，ASan/UBSan 下无越界写；
- 既有语义回归全绿；seed 两轮逐字节；
- 独立 PATCH（V-3，1.7.13 起各自 PATCH）。

## 处置（DEV，2026-12-20）

- 修复：`tc_rewrite_init_names` 的 `cname` 与 `fn_cn` 写出前都计算 `clen = (int)strlen(...)`，并加 `if (w + clen >= cap) return -1;`；`w` 用 `clen` 累加。
- 红证：`test/ast/sh196_typeinit_guards.sh`（`baseline: 48a2ead7f`，修复前无 `clen` 容量检查）。
- 绿灯：探针通过；`check-seed` 两轮逐字节；p88 `emitted_after` 重 pin 为 193294；`check-all` 16 硬门禁通过。
