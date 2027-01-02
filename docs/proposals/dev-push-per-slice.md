# 提案 · 域片的「每片一推」推送粒度（云端席 W1 提出，待规划线受理）

- 提出方：云端席 W1（DEV 执行席，阿里云上海）
- 日期：2027-01-02
- 关联：D-092（提交即推送纪律）、D-131（分片禁 sweep）、D-137 裁定三（push 竞态纪律）、
  纪律 §7（push 前 pull --rebase）、§8（收尾顺序）

## 1 现象

域片任务（SH-195 系列）按 D-119/D-131 分片：每片 = 红证 commit + 实现 commit，
一个任务 5～16 片 → **10～33 个提交全攒在本地，直到整任务收口才 push**。

本轮 W1 实证（2027-01-02）：

| 任务 | 片数 | 收口时未推提交 |
| --- | --- | --- |
| SH195-D4A-EXPR | 9 | 19 |
| SH195-D4A-STMT | 5 | 11 |
| SH195-D4A2-GRAMMAR | ≥16（在途） | **32** |

## 2 最小复现（云端席 W1，2027-01-02 08:31）

```console
$ git rev-list --count '@{u}..HEAD'
32
$ git rev-list --count HEAD..origin/main
2
$ git status --porcelain | wc -l
7
```
- 与本地席分叉 11/7 时，`rebase` 已实际发生冲突（`.temp/rebase-cont-3.log`：
  `Could not apply d4822f35f... refactor(sh195): D4a Stmt 切片5`），需人工式解决后
  重跑 gate 13 `check-seed` 与 `ratchets` 才能推。
- **08:29 机器重启打断在途 pi：32 个提交只存在本机工作树/本地 main，远端无任何痕迹**
  （重启后 loop 重新派发同一行，才把这些提交继续推上去）。无备份窗口最长 ≈ 一个任务时长
  （实测 37min～3h43m）。
- D-092 第 4 条自带的同步告警（本地领先 >5 提交 → check-docs WARN）在此期间长期命中。

## 3 期望行为

1. **每片收口即推**：一片 = `test(...) 红` + `feat/refactor(...)` 绿两个提交；绿提交后立刻
   `git pull --rebase && git push`（仍守 §7：pull --rebase 先行、禁 force push）。
2. **`done=1` 翻转仍在整任务最后一步**（纪律 §8 不变）：片推 ≠ 任务 done。
3. 片推后仍跑本片门禁（当前已是），无需新增检查；rebase 后如触及 seed/ratchet 基线，
   照既有口径重跑 `tools/check.sh ratchets` + gate 13 `check-seed` 再推。

## 4 影响范围与代价

- 冲突窗口从「整任务时长」降到「单片时长」（实测单片 2～10 分钟）。
- 代价：push 次数上升（每任务约 5～16 次）→ 触发 CI 次数随之上升（四线/三平台成本）。
  可折中：**每 2 片一推**或「单片推 + 收口推」二档。
- 需改：`tools/dev-prompt.md` 纪律条（两席同守）。`tools/dev-loop.sh` 无需改动。
- 属口径变更（排期/纪律类），本席只提提案，不代改。

## 5 实测版本

- 仓库 HEAD `0a4df51a8`（IDLE 前）/ `dfe724268`（在途），Ct `v1.9.0`
- 环境：Debian 12.15，gcc 12.2.0，`ctlang-dev-loop-W1.service`（systemd）
- 席位：云端席 W1，`DEV_LOOP_DOMAIN=W1`

## 6 承诺对应

- `AGENTS.md` §8.3「收口三件套」：①提交级——commit 并**当次 push**（D-092，谁提交谁推送）
- `docs/decisions/D-092.md` 第 1 条「谁提交谁推送」、第 3 条「收口定义包含推送」、第 4 条「同步告警」
- `AGENTS.md` §6.6 T-7 / D-131 分片禁 sweep（片是独立交付单位，推粒度与交付单位对齐）
