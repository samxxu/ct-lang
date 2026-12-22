# SH-199 · `lw_session_new` deref-before-NULL-check（OOM 时 SIGSEGV，`-O2` 可消除 NULL 检查）

| 项 | 值 |
| --- | --- |
| 模块 | `selfhost/ct-ast/lir/Lower.h.ct`（bootstrap `Lower.c`） |
| 严重度 | **P1**（内存安全：OOM 即崩 + 编译器可合法删除死检查） |
| 状态 | open |
| 窗口 | **M1/M2 批间空隙随批清，余量随 SH-195 窗（03-09～04-24）**（D-16 归置、D-25 2026-12-16 卡面同步；原"S7 后队列"作废——S7 已于 12-16 收口） |
| 锚点 | `e761a603e`（v1.7.11 线 HEAD），2026-12-13 |
| 来源 | pass-3 审计 F-01（`gcc -c -O1 -fanalyzer` 实编译捕获；本地抽验属实） |

## 现象

`lw_session_new`（Lower.h.ct:358-359；报告符号名 `lir_g_lw_proto` 为笔误，实际 `g_lw_proto`:339）：

```c
w = (struct LowerSession *)calloc(1, sizeof(struct LowerSession));
*w = g_lw_proto;          /* 先解引用 */
if (!w) return 0;         /* 后检查 */
```

OOM 时 `w == NULL` 解引用 SIGSEGV；且 `-O2` 的 `-fdelete-null-pointer-checks`
可把 `if (!w)` 当死代码合法删除。全 seed 唯一一处 proto-before-check。

## 修复方向

- `if (!w) return 0;` 前移到 `*w = g_lw_proto;` 之前（换两行）。

## 验收

- OOM 注入命中该 calloc → 干净失败 rc≠0，无 SIGSEGV；
- seed 两轮逐字节；`check-all` 绿；独立 PATCH。

## 处置（DEV，2026-12-22）

### 红证（T-7）

- `baseline: 3a3c1735a`
- 夹具：`test/ast/sh199_null_check_order.sh`
- 命令：`sh test/ast/sh199_null_check_order.sh x`
- 原始输出：
  ```
  FAIL sh199: 'if (!w) return 0;' is at body line 7, but '*w = g_lw_proto;' is at 6 -- the check must come first
  ```
- 退出码：1

### 绿证

- 修复：`if (!w) return 0;` 前移到 `*w = g_lw_proto;` 之前（`Lower.h.ct:355-360`）
- `sh test/ast/sh199_null_check_order.sh x` → `sh199: OK (calloc result checked before the first dereference)`
- seed 重签：`gen-seed.sh` 用修好的编译器重出，`bootstrap/ct-ast/Lower.c` 顺序同步
- `selfhost/check-seed.sh` → OK（两轮 byte-identical）
- `selfhost/check-all.sh` → AST 段仅 `lang32/r2` 一项红，即 SH-226 的既有缺陷（基线同样复现），本修复无新增失败
