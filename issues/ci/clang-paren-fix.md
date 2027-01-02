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
