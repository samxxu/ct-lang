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
[D-131](../../docs/decisions/D-131.md) 运行环境自适应口径切换（Mac 期五线 →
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
