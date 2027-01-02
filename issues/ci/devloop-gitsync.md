---
id: DEVLOOP-GITSYNC
title: "dev-loop 派发前自带 git fetch/pull（云端席提案，规划线裁定采纳）"
status: open
area: multi
severity: P1
opened: 2027-01-02
confirmed-by: 规划线裁定（云端席报告四项之二）
source: 云端席 W1 状态报告（2027-01-02）
---

# DEVLOOP-GITSYNC · loop 原生 gitsync

## 实证

2027-01-02 云端席因 dev-loop 不自带 fetch/pull、只读本地队列副本，**空转 6 小时
18 分**（中午补录的 5 条 W1 行直到手动 pull 才领到）。

## 方案（裁定：采纳合并进 dev-loop 本体，两席共用）

- 派发前执行 `git fetch && git pull --rebase --autostash`
- **三守卫**（任一命中则跳过 pull、直接按本地队列派发，绝不碰 WIP）：
  ① 在途 pi 存在；② rebase 进行中；③ 工作树不洁（他席未提交改动在位）
- 云端已装的 2 分钟 gitsync timer **降为兜底保留**（loop 自带后正常不触发）

## 验收

- [x] 两席 loop 均能自主看到队列补录（夹具：远端新行 → 下一趟派发即领）
- [x] 守卫夹具：三情形各自跳过 pull、WIP 无损
- [x] 本地 launchd 形态零回归；红→绿证据落 `.temp/`

## 处置（DEV，2027-01-02）

- `tools/dev-loop.sh` 新增 `git_sync()`，主循环每轮取派发权前调用：
  `git fetch --quiet` → `git pull --rebase --autostash --quiet`；
  三守卫（① `is_pi_busy` 在途 pi；② `.git/{rebase-merge,rebase-apply}`；
  ③ `git status --porcelain` 工作树不洁）任一命中即跳过并记日志、不碰 WIP；
  fetch/pull 失败回退本地队列，不致死循环。非 git 工作树（selftest 夹具）直接返回。
- 云端 2 分钟 gitsync timer 保留为兜底（loop 自带后正常不触发）；launchd /
  systemd 单元文件未改，本地 launchd 形态零回归。
- 红证（实现前，`.temp/devloop-gitsync-red.txt`，退出码 1）：
  `tools/dev-loop.sh: line 469: git_sync: command not found` →
  `FAIL gitsync pull: R1 not visible` + 三条守卫夹具 FAIL →
  `dev-loop selftest: FAIL`（rc=1）。
- 绿证（实现后，`.temp/devloop-gitsync-green.txt`，退出码 0）：
  `dev-loop selftest: OK (scheduling/role/yield fixtures)`（含远端新行拉取
  正例与三守卫跳过/日志/WIP 无损夹具）。
