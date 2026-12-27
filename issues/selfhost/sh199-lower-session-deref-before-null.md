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

## 最终复核（checker-sh199，2026-12-27）—— 证据成立；独立 PATCH 未落，保持 open

复核对象：main HEAD `d7c27ea13`（code HEAD `1de36700d`）；修复 `cce806360`，红证 `0da6afaa0`（baseline `3a3c1735a`）。

- 红证仍可复现：用 baseline `3a3c1735a` 的 `Lower.h.ct` / `bootstrap/ct-ast/Lower.c` 跑
  `sh test/ast/sh199_null_check_order.sh x <root>` → 同卡原文 FAIL，rc=1。
- 绿证仍成立：`selfhost/ct-ast/lir/Lower.h.ct:356-361` 先 `if (!w) return 0;` 再 `*w = g_lw_proto;`；
  seed `bootstrap/ct-ast/Lower.c:838-842` 同序；夹具 → `sh199: OK`；调用方
  `LwHostNs2.lw_session_take`（`Lower.h.ct:815-816`）对 0 返回失败。
- OOM 注入（本席独立、未改源码）：`/tmp` 副本仅把 `lw_session_new` 的 `calloc` 结果置 0 →
  `ct build` 产出 `examples/01_greeter/greeter.ct` 时 rc=1、干净失败无 SIGSEGV；同副本恢复旧序
  （先解引用后检查）对照 → rc=139 SIGSEGV。
- `bash selfhost/check-seed.sh` → `check-seed: OK`（128 .c + 130 .h，两轮 byte-identical）。
- `bash selfhost/check-all.sh` → `check-all: OK (19 hard gates green)`；CI run `52058372078`
  （head `1de36700d`）三平台 success。
- **缺口（保持 open）**：卡面 :32 的「独立 PATCH」未做。`cce806360` 未 bump 版本、也无
  CHANGELOG 条目：`selfhost/ct-ast/main.ct:72` 仍 `CTC_VERSION "1.9.0"`，`CHANGELOG.md:5`
  的 v1.9.0 节无 SH-199，v1.9.0 tag（`32883685e`，12-22 11:46）早于修复（12-22 18:03），
  HEAD 亦无更新的 PATCH tag/条目。独立修复提交已有，独立 PATCH 版本动作未做。D-64
  「账面收口随批清」是排期授权，不豁免卡面验收；按 V-3/V-5 补出版本动作（或由 REV
  明确豁免口径）后再翻 verified。
