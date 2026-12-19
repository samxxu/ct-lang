# REV 复核队列台账（2026-12-20，D-60 配套）

> 配套裁定：dispatch [D-60](task-dispatch-2026-12-13.md)（2026-12-20 USER 批）。
> **REV 独立评审**：REV 由**独立 session** 执行，与 DEV 不共享宿主；DEV 收口即走、绝不等待 REV。
> subagent 机械复核方案**作废**（USER 2026-12-20 裁定：无实质意义）。

## REV 席位常设指令（独立 session 扫描本台账时遵循）

1. **只信仓库，不信转述**：逐卡复核只依据仓库工件——卡面验收清单、收口 commit 区间、证据文件；REV 必须**自行重跑**相关门禁（`tools/check.sh`、seed 两轮逐字节等），禁止采信卡面以外的口头/会话转述。
2. **裁决由 REV 提交**：红证打回（卡面 `reopened` + 失败复现）/ 绿证翻 `verified`，均由 REV session 独立 commit + push；DEV 不得改写 REV 裁决文字，打回项修复走新一轮。
3. **扫描节奏**：REV session 定时（或 USER 触发）扫描下表；处理完毕在本表更新「REV 状态」列。
4. **异常可见**：任何行「DEV 状态 = 待 REV」滞留超过其排期窗即红（g6 口径同理），REV 与 planning 均可发起告警。

## DEV 侧纪律（D-60②）

- 一卡收口 = 状态置「待 REV」+ 提交推送 + **立即开下一卡**，全程不等待 REV。
- DEV 在后续节点顺带扫描本表：REV 已完成 → 处理裁决（红 → 新一轮修复）；未完成 → 继续自身队列，不催不等。

## 队列

| 卡 | 内容 | DEV 状态 | 排期窗 | REV 状态 | 备注 |
| --- | --- | --- | --- | --- | --- |
| [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md) | libc 棘轮门禁 | 待 REV | REV 12-18～24 复核窗 | pending | D-23③ 签收项 |
| TEST-34 | SH-181 余项夹具 | 待 REV | REV 12-18～24 复核窗 | pending | D-23③ / D-20② |
