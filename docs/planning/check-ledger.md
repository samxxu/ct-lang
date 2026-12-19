# 复核台账（2026-12-20，D-60 配套）

> 配套裁定：dispatch [D-60](task-dispatch-2026-12-13.md)（2026-12-20 USER 批，同日修订）。
> 两阶段闸门：**Checker（复核，执行方内部，收口前）→ REVIEW（评审，独立 session，收口后）**。
> 术语：`check` = 复核（内控）；`review` = 评审（审计裁决，REV 专属）。

## 两条流水线

### Checker（复核人，执行方内部）

- **时机**：DEV 收口提交**前**；常设协议见 [checker-protocol.md](checker-protocol.md)。
- **动作**：上下文隔离 fresh context，对照卡面验收清单逐条独立再推导——自行重跑门禁（`tools/check.sh`、seed 逐字节等）、核证据存在性与逐条对应性。
- **权限**：**无裁决权、无提交权**——结论仅为「放行建议 / 打回建议（逐条列未满足事实）」；红证由 DEV 当场修复，不外流。
- 输入边界：卡面 + 验收清单 + diff/commit 区间 + 证据文件；**禁止接收 DEV 的转述/总结/论证**。

### REVIEW（评审方，独立 session）

- **时机**：只审 **Checker 放行**的提交；与 DEV 不共享宿主。
- **独立性四条款**：只信仓库工件、自行重跑门禁、裁决由 REV 提交、DEV 不得改写裁决文字。
- **REV 不等待**（D-60②）：DEV 收口即置「待 REVIEW」+ 推送 + 进入下一卡，全程零等待；后续扫描发现裁决已出则处理（红 → 新一轮修复），未出则继续自身队列。

## 异常可见

任何行滞留（Checker 红证未清 / 待 REVIEW 超窗）即红；REV 与 planning 均可发起告警。

## 队列

| 卡 | 内容 | Checker | DEV 状态 | 排期窗 | REVIEW 状态 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| [SH-194](../../issues/selfhost/sh194-libc-ratchet-gate.md) | libc 棘轮门禁 | n/a（制度前已收口） | 待 REVIEW | REV 12-18～24 复核窗 | pending | D-23③ 签收项 |
| TEST-34 | SH-181 余项夹具 | n/a（制度前已收口） | 待 REVIEW | REV 12-18～24 复核窗 | pending | D-23③ / D-20② |
