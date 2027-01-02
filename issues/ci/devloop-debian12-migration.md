---
id: DEVLOOP-DEBIAN12
title: "pi 上云迁移：dev-loop 从 macOS/launchd 迁阿里云 Debian 12（systemd 常驻）"
status: open
area: ci
severity: P2
opened: 2026-12-31
confirmed-by: USER（2026-12-31："后续我打算将 pi-agent 放在阿里云服务器上去跑，环境是 Debian 12"；验证线自适应裁定 D-131）
---

# DEVLOOP-DEBIAN12 · pi 上云迁移（Debian 12 / systemd）

## 背景

USER 计划把 pi-agent 从 macMini 迁到阿里云 Debian 12 服务器。macOS 本地运行环境
（本地 check-all + podman linux-verify + launchd 常驻）随迁移消失；验证线按
[D-131](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-131.md) 运行环境自适应口径切换（Mac 期五线 →
Debian 期四线：CI 三平台 + 原生 check-all；macos-clang 每推送必跑不可降级）。
已核实 `tools/dev-loop.sh` 核心逻辑（pidfile / 单实例锁 / pgrep）全 POSIX 可移植，
macOS 专属仅两处：HALT 时 `osascript` 通知（L119）与注释里的 `launchctl` 闸刀。

## 范围

不占源码窗（`tools/` + 服务器环境）。执行时点由 USER 定；切换期间 Mac 侧与
服务器侧不得双驱动（D-130 单实例口径）。

## 验收

- A1：`tools/com.ctlang.dev-loop.service`（systemd，`Restart=always` 等价
  KeepAlive）入库并在服务器装载；首轮端到端派发成功（队列取任务 → pi 执行 →
  done 置位 → 续派下一任务）；
- A2：HALT 通知去 macOS 化——`osascript` 改为写 `.temp/dev-loop-HALTED` 已有 +
  日志/状态文件一行（通知面 = USER 从 Mac 查 dev-queue.tsv 与 dev-loop.log）；
- A3：服务器环境清单落地：git（deploy key 推送权限）、build-essential（**gcc-12**
  ——SH-191/SH-229 系问题推送前拦截）、python3、bash；无 podman 依赖；
- A4：切换红线执行：Mac 侧 `touch .temp/dev-loop-HALTED` 停旧 loop → systemd
  启动新 loop，全程单实例；切换后首个任务按 D-131 Debian 期四线口径完整跑通
  （done 判据、D-119 分片、门禁 summary 纪律）；
- A5：**事件驱动收尾**（D-131 批注）：loop 改单趟模式（取尽队列即退出），systemd
  `PathChanged=` 监听 `docs/planning/dev-queue.tsv` 自动再启——空转态物理消失；
  Mac 期不实施（保持 sleep 60 + `.temp/dev-loop-IDLE` 信号，2026-12-31 已落）。

## 备注

- 迁移完成后 D-131 Debian 期口径自动生效；`tools/dev-prompt.md` 证据线描述已
  预写两期口径，无需再改；
- 卡面记录切换日与首个 Debian 期轮次 run 锚点后翻 verified。

## 处置（DEV，2027-01-02）

按 D-131 环境自适应与 D-137 云端席启动口径补齐仓库侧迁移件，并回写切换证据：

- **A1 systemd 单元入库**：新增
  [`tools/com.ctlang.dev-loop.service`](../../tools/com.ctlang.dev-loop.service)
  （单趟消费 + `Restart=on-failure`，A5 事件驱动下不空转；崩溃自动拉起等价
  KeepAlive）与 [`tools/com.ctlang.dev-loop.path`](../../tools/com.ctlang.dev-loop.path)
  （`PathChanged=`/`PathModified=` 监听 `docs/planning/dev-queue.tsv`）。
  服务器现役等价单元（云端 W1 席 `ctlang-dev-loop-W1.service` active +
  heartbeat timer）见 [D-137 附录二](../decisions/D-137.md)。
- **A2 通知去 macOS 化**：`tools/dev-loop.sh` 移除两处 `osascript`，新增 `notify`：
  HALT / 队列空 / 全队阻塞写 `.temp/dev-loop.log` 与一行
  `.temp/dev-loop-<域>-STATUS.txt`（时间 + 摘要）。
- **A3 环境清单**：落
  [`docs/planning/devloop-debian12-checklist.md`](../planning/devloop-debian12-checklist.md)
  （Debian 12 / gcc-12 / build-essential / python3 / bash / git deploy key / pi 认证 /
  无 podman；Debian 期四线口径）。
- **A4 切换记录**：切换日 2027-01-02（阿里云上海 Debian 12 云端 W1 席，单实例红线
  按域静态切分 + 锁文件）；首个 Debian 期影子自检 CLOUD-SHADOW-1 记录见 D-137 附录二；
  Debian 期 CI 三平台 run 锚点 `53203312722`（success，`efd6f872d`）。
- **A5 单趟事件驱动**：`tools/dev-loop.sh` 新增 `DEV_LOOP_ONESHOT=1`（默认 0，Mac
  launchd 轮询形态不变）：取尽就绪队列即 exit 0，队列变化由 path 单元再启，空转态消失。

红证（修复前）：空队列 + `DEV_LOOP_ONESHOT=1` 下脚本不退出（`timeout 2` → `rc=124`），
且 `grep -c osascript tools/dev-loop.sh` = 2。
绿证（修复后）：

```console
$ bash -n tools/dev-loop.sh && bash tools/dev-loop.sh --selftest
dev-loop selftest: OK (scheduling/role/yield fixtures)
$ grep -cE 'osascript[[:space:]]+-e' tools/dev-loop.sh   # 0（仅自检断言正则，无通知调用）
```

门禁复核：g0/g1/g2/g4/g5/g6/g8/g9/ratchets/ws-scope 全绿；g7 中 secret scan 与 seed lock 绿，但既有 `check-warnings` 2 条（`selfhost/ct-ast/grammar/Expr.h.ct:1133`、`Parser.h.ct:1083` `-Wparentheses-equality`）在 HEAD 即红，与本次 tools/docs 改动无关（未触碰 selfhost）。

服务器侧应用 A5 path 单元（若现役单元仍为轮询形态）：按清单
`systemctl daemon-reload && systemctl enable --now com.ctlang.dev-loop.path`
重载即可，属运行环境操作，不阻塞本卡仓库交付。


## 2027-01-02 补充裁定

- A2 通知替代（osascript 移除 → 日志/STATUS 文件）经 USER 确认：**Mac 侧弹窗
  不恢复**，双平台统一日志/STATUS 口径（含心跳抓取），本卡无遗留。
