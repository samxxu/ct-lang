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

[D-137 裁定七](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)（自动换防）· Schedule 任务
"双席口粮看板"（4684f66b，降频为兜底）

## 处置（DEV，2027-01-02）

- `tools/watchboard-check.sh`（可执行，bash 3.2 兼容，内建 `--selftest` 8 夹具）：
  pull（`git pull --rebase --autostash`，失败触发
  `ACTION=manual seat=planner reason=pull_failed`）→ 按 `dev-loop.sh`
  `ordered_ready/select_next` 同口径统计 `dev-queue.tsv` 每域未完成/可派发行
  （deps 未满足与卡面 `待裁决:` 均不计可派发）→ 读 `docs/planning/seat-map.tsv`
  → 判定触发条件：
  - 固定域席无口粮且存在闲置域可派发 → `ACTION=rebalance seat=<id> to=<domain> reason=starvation`；
  - 席位域在队列中不存在 → `reason=seat_domain_absent`；
  - 无任何可派发行 → `ACTION=backfill seat=planner reason=queue_empty|all_seats_starved`；
  - seat-map 矛盾（未知域/重复域/域缺席）→ `ACTION=warn|rebalance ...`；
  - 有可派发行但 `.temp/dev-loop.log` 静默 >1h（`WATCHBOARD_IDLE_SECS=3600`）→
    `ACTION=warn seat=planner reason=idle_ready`。
  常态 exit 0 且零 stdout；触发 exit 1，stdout 输出机读 `ACTION=` 行，追加
  `.temp/watchboard-TRIGGER.log`（时间戳 + 原始建议行），并在 macOS 上经
  `osascript` 通知（无 osascript 时只落日志，不依赖桌面）。
- `tools/com.ctlang.watchboard.plist`：launchd 单元 `com.ctlang.watchboard`，
  `StartInterval=1500`（25min），日志落 `.temp/watchboard-check.launchd.log`；
  `plutil -lint` OK。装载命令（规划线/USER 侧一次性，写 `~/Library/LaunchAgents/`
  属白名单外，本席未代操作）：
  `cp tools/com.ctlang.watchboard.plist ~/Library/LaunchAgents/ && launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.ctlang.watchboard.plist`。
- 不涉及 dev-loop/门禁/队列语义改动；Schedule(LLM) 降频为每 2h 兜底与 launchd
  装载属规划线同步操作（卡面验收第 2 项后半与第 3 项端到端演练由规划线收）。

红绿证据（`--selftest` 8/8 绿 + 夹具直跑）：
```console
$ bash tools/watchboard-check.sh --selftest
watchboard-check selftest: OK (8 fixtures)
# green（常态夹具：W1 席有口粮、main 有 multi 行）
$ bash tools/watchboard-check.sh   # → 无输出
rc=0
# red（干涸夹具：W1 席仅阻塞行、W2 可派发）
$ bash tools/watchboard-check.sh
ACTION=rebalance seat=aliyun-sh to=W2 reason=starvation
rc=1
# 触发日志：（时间戳 + 建议行原文）
2027-01-02 08:35:11 ACTION=rebalance seat=aliyun-sh to=W2 reason=starvation
# 真实现状核对（当前队列）
$ WATCHBOARD_NO_PULL=1 WATCHBOARD_NO_NOTIFY=1 bash tools/watchboard-check.sh
rc=0
```

## 验收

- [x] 脚本常态 exit 0 静默；干涸夹具 exit 1 + 建议行；
- [x] launchd 单元在位（`tools/com.ctlang.watchboard.plist`）；Schedule(LLM) 降频为每 2h 兜底（规划线同步操作，待规划线执行）；
- [ ] 一次真实触发端到端演练（通知 → 规划席处置 → seat-map 更新 → 席位跟随）——待首次真实触发后由规划线勾选。
