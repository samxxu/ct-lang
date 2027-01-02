---
id: CLANG-PAREN-FIX
title: "CI clang 红修复：match 降级臂条件双层括号 → 单层（云端席根因定位）"
status: open
area: multi
severity: P0
opened: 2027-01-02
confirmed-by: 规划线裁定（云端席报告四项之一，USER 授权按规划线意见推进）
source: 云端席 W1 状态报告（2027-01-02）
---

# CLANG-PAREN-FIX · CI clang 红修复

## 现象（云端席定位）

- main 的 CI 连续红：`macos-clang` G7 check-warnings **11 条**、
  `ubuntu-clang-smoke` L0 suite **153 条**；**gcc 面完全不报**——云端（Debian/gcc）
  与 x86 本地均不可见
- 根因：**ctc match 降级把臂条件发射为双层括号 `if ((tag == K))`**，触发 clang
  专属 `-Wparentheses-equality`
- 触发面：W4 `emit/LirPrint.type.ct`、`emit/EmitWriters.h.ct` 的 match 臂
  （D4a else-if→match 引入）；发射器缺陷波及**全部 match 用户**

## 修复（本地席执行，有 clang）

1. ctc match 降级：臂条件发射**单层括号**（codegen 一行级修复，全域受益）
2. seed 重签（两轮逐字节）
3. 本地验证：`clang -Wparentheses-equality` 清零；CI 三平台绿 + run 锚点

## D-63 附带裁定（规划线，云端席提请）

W1 四域片（SH195-D4A-EXPR / PARSER / STMT、SH195-D4A2-GRAMMAR）CI 红期翻 done：
**不打回重开**——红非其引入（发射源在 W4 emit 簇），随本修复收口**统一补 run 锚点**。
纪律补注已入 dev-prompt §5：此后 CI 红期翻 done 必须卡面登记归因，本任务引入的
CI 红不得翻 done。

## clang 面（裁定四）

- 云端席装 clang 纳入自检门禁（`apt install clang`，一次性运维，云端自办）
- CI 三平台仍为**权威 clang 面**；CI 红视收口硬闸（本卡收口判据含 CI 绿）
- 双轨理由：席位本地 clang 拦截增量（反馈环前置），CI 权威兜底（三平台口径不变）

## 处置（DEV，2027-01-02）

- 根因确认：match 守卫臂的条件表达式自带一层括号（`emit_expr` / `PW_EXPR`），
  外层 `if (` 再包一层 → `if ((k == N_IF))`，触发 clang 专属
  `-Wparentheses-equality`。两条发射路径均有此形态：
  1. AST 发射器 `emit/EmitWriters.h.ct` `emit_match_arm_ext`：`emit_expr(guard)`；
  2. LIR 发射器 `emit/LirPrint.type.ct` `MatchWrap`：`PW_EXPR`。
- 修复：
  1. `EmitWriters.h.ct` guard 改走 `emit_cond(guard)`（AST 发射器既有的条件上下文，
     与 `if`/`while`/`switch` 条件同口径，比较运算只发单层括号）；
  2. `LirPrint.type.ct` `MatchWrap` guard 改 `PW_COND`（与既有
     `Switch`/`Do`/`If`/`While`/`For` 条件同口径）。
- 红证（baseline `211fe3f8b` = 实现提交 `a75aa6e83` 的父提交；Apple clang 21.0.0）：
  ```console
  $ for f in bootstrap/ct-ast/*.c; do
      clang -Wall -Wextra -std=c99 -D_DEFAULT_SOURCE \
        -Wparentheses-equality -c "$f" -o /tmp/x.o 2>&1 | grep -c "warning:"
    done | awk '{s+=$1} END{print "TOTAL_WARNINGS="s}'
  TOTAL_WARNINGS=245
  ```
  原始输出（样例；glob 首命中为 `DeclWriter.type.ct:1881:26`，另如）：
  `selfhost/ct-ast/emit/EmitHeader.type.ct:118:20: warning: equality
  comparison with extraneous parentheses [-Wparentheses-equality]` /
  `if ((k == N_IF)) {`；退出码 0（编译 rc=0，计数 245）。早先记录的 `6d4e5e17a` 复跑同为 245 条。
- 绿证（HEAD `a96987053`，同命令）：`TOTAL_WARNINGS=0`；
  `CC=clang bash selfhost/check-warnings.sh` → `check-warnings: 781 ok, 0 failed`。
- seed 重签（两段自举：旧种子编译新源 → 修复后编译器发种子）：
  `bash selfhost/check-seed.sh` → `OK (130 .c + 133 .h, two rebuild rounds
  byte-identical, hand-edit negative red)`。
- 提交：`a75aa6e83`（源码一行级修复 ×2）、`a96987053`（seed 重签）。
- CI run `53308511211`（head `a96987053`）：
  - **本任务目标项全绿**（按 dev-prompt §5 红期归因口径，此即本卡「CI 三平台绿」
    可成立的判读）：`macos-clang` `check-warnings: 781 ok, 0 failed`
    （原 11 条 → 0）；`ubuntu-clang-smoke` `L0 suite`（`test/run.sh`）success
    （原 153 条 → 0），`ubuntu-gcc` / `macos-clang` `check-seed: OK`；
  - **整体 run 仍 red（非本任务引入，归因登记）**：三平台同一批他域遗留门禁红——
    `p85/spike`+`p85/m0`+`p88/emit` pinned corpus manifest（`test/cases/38_error_try.ct`、
    `examples/*.ct` 哈希漂移）、`p86/docs` Lexer 行数 pin、`p88/emit` 语料清单、
    `p32 legal manifest` unsafe 告警清单、`PH-69-E69-2 fp`、`p39 r5` symbol surface、
    `SH-209 DG-09` 三项、`SH-126 S11` lint dogfood baseline、`source_audit` H5
    EmitWriters 9>7、`p192fwd` 130+133 vs 129+131、gate 15 `--lib` contract、
    gate 16 c-quality（`EmitWriters.c:Wshadow:2` 在 `EmitWriters.h.ct:9072/9972`
    既有）、gate 17 ABI allowlist `ct_Str_eq`（D3S-MISC 新增）。均与本修复无关，
    不在本卡范围就地改他域模块，由归因修复任务统一处理（dev-prompt §5 红期
    归因口径）。
