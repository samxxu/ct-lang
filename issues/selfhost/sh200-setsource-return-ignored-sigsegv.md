# SH-200 · `BndCfg::set_source` 返回值丢弃（OOM 注入实跑 SIGSEGV）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/build/Module.h.ct` |
| 严重度 | **P1**（内存安全：live-repro） |
| 状态 | open |
| 窗口 | **S7 后队列**（OO 化改造完成后定序；USER 裁定 [D-098](../../docs/decisions/D-098.md)） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-02（LD_PRELOAD OOM 注入 live-repro；本地抽验属实） |

## 现象

Module.h.ct:582 与 :717 裸调用 `BndCfg::set_source(...)` 丢弃 `int` 返回值。
`ct_cname_scan`（ParseUnit.c:1320）malloc 失败返回 `-1` →
`grammar_g_pe_stream.src == NULL`，调用方返回 0（成功），下一步 lexer 解引用 NULL
→ **SIGSEGV**（`oom_inject.so`：greeter `fail_at=60`、match_adt `fail_at=43`，两处同根因）。

## 修复方向

- 两处均改为 `if (BndCfg::set_source(...) != 0) return -1;`；:582 失败路径补 `free(buf)`。

## 验收

- OOM 注入 fail_at=60/43 复现红 → 修复后干净失败（rc≠0 无 SIGSEGV）；
- seed 两轮逐字节；`check-all` 绿；独立 PATCH。
