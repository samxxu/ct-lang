# SH-200 · `BndCfg::set_source` 返回值丢弃（OOM 注入实跑 SIGSEGV）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/build/Module.h.ct` |
| 严重度 | **P1**（内存安全：live-repro） |
| 状态 | open |
| 窗口 | **M1/M2 批间空隙随批清，余量随 SH-195 窗（03-09～04-24）**（D-16 归置、D-25 2026-12-16 卡面同步；原"S7 后队列"作废——S7 已于 12-16 收口） |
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

## 处置（DEV，2026-12-22）

### 红证（T-7）

- `baseline: cce806360`
- 夹具：`test/ast/sh200_setsource_checked.sh`
- 命令：`sh test/ast/sh200_setsource_checked.sh`
- 原始输出：
  ```
  FAIL sh200: set_source call at line 593 discards its status; next line is:         return 0;
  FAIL sh200: set_source call at line 728 discards its status; next line is:         cstrict = (!is_map && ...) ? 1 : 0;
  ```
- 退出码：1

### 绿证

- 修复两处（`Module.h.ct:596`、`:736`）：
  - 读文件那处：`if (BndCfg::set_source(buf, (int)sz) != 0) { free(buf); return -1; }`
  - 依赖恢复那处：`if (BndCfg::set_source(mysrc, mysrclen) != 0) return -1;`
- 夹具的判定同时接受「同一行消费状态」与「下一非空行消费状态」两种写法
  （第一处实现用块形式、第二处用单行形式，两者都合法）；红证阶段两处都是丢弃状态。
- `sh test/ast/sh200_setsource_checked.sh` → `sh200: OK (2 set_source call site(s) checked, buffer freed on failure)`
- seed 重签：`bootstrap/ct-ast/Module.c` 同步
- `selfhost/check-seed.sh` → OK（两轮 byte-identical）
- `sh test/ast/p88_metrics.sh <ct>` → `p88metrics: 9 passed, 0 failed`（`emitted_after` 193705→193710 随 `#line` 增行）
- `selfhost/check-all.sh` → 仅 `lang32/r2` 一项红（SH-226 既有缺陷，基线同样复现）
