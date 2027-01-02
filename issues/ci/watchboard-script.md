---
id: WATCHBOARD-SCRIPT
title: "看板巡检脚本化——launchd 零 LLM 机械检查 + 触发升级（token 成本裁减，USER 2027-01-02）"
status: open
area: ci
severity: P2
opened: 2027-01-02
confirmed-by: USER（"25 分钟自动巡检一次太耗费 token"→裁：机械检查脚本化，触发才升级 GLM 5.3 flash）
---

# WATCHBOARD-SCRIPT · 零 LLM 看板巡检

## 背景

计划线看板现为 Schedule（LLM 会话）每 25 分钟巡检——日均 ~57 次会话轮，
token 开销持续；而巡检本体（pull、数队列行、对照 seat-map、判干涸）是**纯确定性
逻辑**，不需要模型。

## 三层漏斗设计（USER 批准方向）

```
L1  launchd 每 25 分钟跑 tools/watchboard-check.sh（纯 shell，0 token）
      exit 0 = 一切正常 → 静默结束
L2  触发（口粮告罄 / 全队就绪却空闲>1h / seat-map 与队列矛盾）
      → osascript macOS 通知 USER + 追加 .temp/watchboard-TRIGGER.log
L3  升级处理：规划席（GLM 5.3 flash）按脚本输出的建议执行换防/补录
      （D-137 裁定七程序不变）；Schedule(LLM) 降为每 2h 兜底巡检
```

## 实施口径（DEV）

1. `tools/watchboard-check.sh`：pull（`git pull --rebase --autostash`）→ 统计
   dev-queue.tsv 各 domain 未完成行数 → 读 seat-map.tsv → 判定触发条件 →
   正常 `exit 0`；触发 `exit 1` 且 stdout 输出机读建议行
   （`ACTION=rebalance seat=<id> to=<domain> reason=<...>` / `ACTION=backfill ...`）；
2. `tools/com.ctlang.watchboard.plist`：launchd 每 25 分钟（StartInterval 1500）；
3. 触发时通知 + 触发日志（含时间戳与建议行原文，供规划席复核）；
4. **纪律**：不改 dev-loop.sh/门禁/队列；只 add 本任务文件；独立红→绿
   （红证=人为制造干涸态夹具触发 exit 1，绿证=常态 exit 0）。

## 验收

- [ ] 脚本常态 exit 0 静默；干涸夹具 exit 1 + 建议行；
- [ ] launchd 单元在位，Schedule(LLM) 降频为每 2h 兜底（规划线同步操作）；
- [ ] 一次真实触发端到端演练（通知 → 规划席处置 → seat-map 更新 → 席位跟随）。

## 关联

[D-137 裁定七](../../docs/decisions/D-137.md)（自动换防）· Schedule 任务
"双席口粮看板"（4684f66b，降频为兜底）
