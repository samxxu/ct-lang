# dev-loop Debian 12 迁移清单（DEVLOOP-DEBIAN12）

> 中文。对应卡面 [devloop-debian12-migration](../../issues/ci/devloop-debian12-migration.md)，
> 口径依据 [D-131](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-131.md)（验证线环境自适应）与
> [D-137](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)（双席并行 + 云端席启动程序）。

## A3 服务器环境清单

| 项 | 要求 | 验收命令（Debian 12 bookworm） |
| --- | --- | --- |
| OS | Debian GNU/Linux 12，gcc-12 工具链 | `cat /etc/os-release`；`gcc-12 --version` |
| 构建 | `build-essential`（`gcc-12` 为 SH-191/SH-229 系推送前拦截） | `gcc --version` / `gcc-12 --version` |
| 脚本运行时 | `bash`、`python3`、`git`（`coreutils` 基础包） | `bash --version`；`python3 --version`；`git --version` |
| git 凭证 | deploy key 有 push 权限（`git@github.com:samxxu/ct-lang.git`） | `git ls-remote origin` |
| pi CLI | `~/.local/bin/pi`，模型认证已配置（认证文件不入库、不落日志） | `pi --version` |
| podman | **不需要**（D-131 Debian 期四线：CI 三平台 + 原生 check-all） | `command -v podman` 可为空 |

验证线：Debian 期四线 = GitHub CI 三平台（`ubuntu-gcc` / `ubuntu-clang-smoke` /
`macos-clang`，macos-clang 每推送必跑不可降级）+ 本机原生 `bash selfhost/check-all.sh`；
podman `tools/linux-verify.sh` 在 pi 上云后撤销（由原生 Debian 取代）。

## A1/A5 systemd 常驻（事件驱动）

仓库内单元（本目录 `tools/`）：

- `tools/com.ctlang.dev-loop.service`：单趟消费（`DEV_LOOP_ONESHOT=1`）+
  `Restart=on-failure`（崩溃自动拉起；队列排空 exit 0 不空转）；
- `tools/com.ctlang.dev-loop.path`：`PathChanged=` / `PathModified=` 监听
  `docs/planning/dev-queue.tsv`，变化即启动 service；
- 逐席位配置（路径、域、跳过域、运行用户/HOME）写
  `/etc/default/ctlang-dev-loop` 或 unit drop-in；云端 W1 席设
  `DEV_LOOP_DOMAIN=W1`，本地 main 席设 `DEV_LOOP_SKIP_DOMAINS=W1`（D-137）。

服务器装载（root，按实际 clone 路径替换 `/srv/ct-lang`）：

```console
$ sudo cp tools/com.ctlang.dev-loop.service tools/com.ctlang.dev-loop.path /etc/systemd/system/
$ sudo sed -i 's#/srv/ct-lang#<实际 clone 路径>#g' /etc/systemd/system/com.ctlang.dev-loop.service /etc/systemd/system/com.ctlang.dev-loop.path
$ sudo systemctl daemon-reload
$ sudo systemctl enable --now com.ctlang.dev-loop.path
$ sudo systemctl start com.ctlang.dev-loop.service
$ systemctl status com.ctlang.dev-loop.service com.ctlang.dev-loop.path
```

说明：`PathChanged` 只在 path 单元已 active 后监听变化；首次派发用 `start` 或
`enable --now` service 触发。单实例红线（D-130）由 `dev-loop.sh` 的锁文件
`.temp/dev-loop-<域>.lock` 保证，不依赖 OS 侧重复拉起。

## A2 通知面（无桌面环境）

`tools/dev-loop.sh` 已移除 macOS 专属 `osascript`：HALT / 队列空 / 全队阻塞等
事件改写日志 `.temp/dev-loop.log` 与一行状态文件
`.temp/dev-loop-<域>-STATUS.txt`（时间 + 摘要）。USER 在 Mac 侧查看
`docs/planning/dev-queue.tsv`、`.temp/dev-loop.log` 与状态文件即可判断 loop 状态。

## A4 切换红线（单实例）

1. Mac 侧 `touch .temp/dev-loop-HALTED` 停旧 loop，确认无残留 pi 子进程；
2. 在 Debian 12 服务器装载上述 systemd 单元（或云端席已装载的等价单元），
   **不得两侧同时驱动同一域**；
3. 切换后首个任务按 Debian 期四线口径跑通（done 判据 / D-119 分片 /
   门禁 summary 纪律），卡面记录切换日与 run 锚点。

## 迁移记录（2027-01-02）

- 切换日：2027-01-02（阿里云上海 Debian 12，云端 W1 席）。
- 云端席影子自检 CLOUD-SHADOW-1 记录见 [D-137 附录二](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)
  （Debian 12 / gcc-12 12.2.0 / pi 1.12.0 / `git ls-remote` 可读 /
  systemd `ctlang-dev-loop-W1.service` active + heartbeat timer /
  只读门禁与夹具全绿；并发现 MAWK-FIX 已有独立卡）。
- Debian 期 CI 三平台 run 锚点：`53203312722`（success，`efd6f872d`）。
