---
id: SH-231
title: "macOS CI job 稳定撞上 90 分钟超时（显示为 cancelled），三平台绿的证据长期只剩 ubuntu 两平台"
status: open
area: selfhost
severity: P2
opened: 2026-12-29
confirmed-by: 红证核实（run 注解原文：`The job has exceeded the maximum execution time of 1h30m0s`）
---

# SH-231 · macos-clang job 超出 `timeout-minutes: 90`

## 红证（run 注解，非平台取消）

历史上把 macOS 的 `cancelled` 记为「平台取消」。逐 run 拉
`check-runs/<job>/annotations` 后确认：**同一个 `cancelled` 实际是 job 超时被终止**。

| run | 代码 | macos-clang 结论 | 注解 |
| --- | --- | --- | --- |
| [52428829306](https://github.com/samxxu/ct-lang/actions/runs/52428829306) | `7b6925f35` | cancelled | `The job has exceeded the maximum execution time of 1h30m0s` |
| [52435850485](https://github.com/samxxu/ct-lang/actions/runs/52435850485) | `6196c8d7f` | cancelled | 同上（起 03:25:12Z → 终 04:55:31Z，正好 90 分钟） |
| [52449443280](https://github.com/samxxu/ct-lang/actions/runs/52449443280) | `e8aca17d0` | cancelled | 同上（起 05:00:36Z → 终 06:30:54Z，正好 90 分钟；同 run 的 ubuntu-gcc 用 76 分钟、ubuntu-clang-smoke 用 50 分钟，两者 success） |

对照：ubuntu-gcc 同一 run 用时 **50–87 分钟**（`52435850485`：03:25:15Z → 04:52:02Z，
87 分钟）已经贴着 90 分钟上限；macos-latest 更慢，必然先撞线。

调度层面还有第二个放大器：D-82 把 `concurrency` 设成 `cancel-in-progress: false`
（排队不取消），但 GitHub 对每个 concurrency group **只保留最新的一个 pending run**；
实测 `52415497623` 在排队中被 `52422490806` 顶掉、`52435850485` 被
`52449443280` 顶掉。所以「上一个 run 在 pending 里等 macOS 跑完」这条路走不通。

无注释的 `cancelled`（如 `52442954833`、`52422490806`）是 pending 阶段被顶掉，
与超时是两种不同的 `cancelled`，记录时必须分开。

## 追加红证（2026-12-29，ubuntu-gcc 也超时）

[52457101643](https://github.com/samxxu/ct-lang/actions/runs/52457101643)（代码 `ba6690c09`）：
`ubuntu-gcc` 起 06:31:02Z、于 08:01:18Z 撞 90 分钟被终止（同为 `exceeded the maximum
execution time of 1h30m0s`）；同一 run 的 `macos-clang` 亦是超时，只有
`ubuntu-clang-smoke`（77 分钟）跑到 success。

因此本卡从「macOS 专属」升级为「**整套 CI 已经顶到 90 分钟上限**」：ubuntu-gcc 在
`52449443280` 中 76 分钟、`52435850485` 中 87 分钟，本 run 直接超时。AI 批次连续 push
与 runner 负载都会让同一段脚本在 76～91 分钟之间摆动 → 间歇性全红/全取消。

[52474568431](https://github.com/samxxu/ct-lang/actions/runs/52474568431)（代码 `8cde4b10`，
本批唯一一次 push 后的 run）：`ubuntu-gcc` 86 分钟 **success**，
`macos-clang`／`ubuntu-clang-smoke` 都在 90 分钟整点被终止——**三个 job 全部贴着上限**。
这说明现在的问题不是某一个平台慢，而是**整套门禁的预算已经用尽**（ubuntu-clang-smoke 的
AST 套件单跑就要 50–77 分钟）。

**本轮已采取的止血**（不改变单 job 预算）：批次落地改为「跑 CI 时不再 push」，
把连续提交合并到一次 push，使 CI 只判最后一个提交。

## 影响

- 三平台绿的证据长期只剩 ubuntu 两平台；`macos-clang` 承担的唯一 BSD/Apple clang
  差异面（`test/run.sh` 里 `skip` 掉的探针、`check-warnings.sh` 的 Apple clang 零告警口径）
  自 `52402125324` 之后没有一次完整绿灯。
- 排期与卡面把这类 cancelled 记成「平台侧取消」，掩盖了真实的可收敛缺陷（本卡）。

## 本地实测（2026-12-29，Apple silicon 12 核 / 本机）

同一提交 `6565d8f23` 在工作树上直接计时（与 CI 同一批脚本）：

| 脚本 | 墙钟 | 结论 |
| --- | --- | --- |
| `bash test/run.sh` | **7 秒** | L0 套件本身不是瓶颈 |
| `bash selfhost/check-ast.sh` | **48 分 49 秒**（`real 2929.21`） | 单一阶段吃掉一半预算 |

对应的 CI 侧旁证：ubuntu-clang-smoke（`test/run.sh` + `check-ast.sh` + `check-warnings.sh`）
50–56 分钟，ubuntu-gcc（治理门 + 全套）76–87 分钟；macos-latest 只跑一份
`ci-gates` + L0 + AST + warnings 就撞满 90 分钟——**AST 套件是主要成本项**，
而 macOS runner 普遍比 ubuntu runner 慢一档。

## 已落地的止血（2026-12-29）

先做最小、可回退的一步：`.github/workflows/ci.yml` 三个 job 的 `timeout-minutes`
由 90 抬到 **150**（注释里指回本卡）。理由：三平台在 76–91 分钟之间摆动，
90 分钟预算已无余量；150 分钟可覆盖当前套件预算并恢复三平台绿证据。
这**不满足**本卡的 A2（拆分到 ≤50 分钟）——拆分仍待做，本卡保持 open。

**150 分钟配置的首个三平台 success**（`52518007677`，代码 `87ab3fd36`）：
ubuntu-gcc 85 分钟、ubuntu-clang-smoke 89 分钟、**macos-clang 130 分钟**，三个 job 全部
success。本次改动后，SH-231 阶段 II 的 CI 队列重新有了完整的三平台绿证据。

## 处置方向（2026-12-29 已裁决，battle `sh231-ci-budget` 判 C′ / [D-118](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-118.md)）

> **USER 委托 battle 裁决（2026-12-29"你 battle 解决一下吧"）**。REQ/REV 取证与判词：
> 红证 = `check-ast.sh` 11,062 行 / ~742 接入点 / 近月 152 commits 修改（只增不减实锤）
> + 墙钟噪声 ±35%（本地 48m49s ↔ CI 50–77m）。

| 方案 | 判定 | 理由 |
| --- | --- | --- |
| A 不立棘轮，只拆 job | 否 | 增长机器还在，拆完必然长回 |
| B 墙钟棘轮（计时上限只降不升） | 否 | 墙钟噪声跨硬件不可比，必然假红 |
| **C′ 结构性计数棘轮** | **✅** | 夹具 manifest 显式登记 + gate 校验"引用 ⊆ manifest"；计时只报告 |
| D 三档分层（AST 套件移 nightly） | 否 | 每 push 失去 AST 验证，回归发现滞后 |

1. **测量**（A1）：macOS 逐 phase 计时已部分取得（check-ast 48m49s / run.sh 7s），续跑补齐
   `check-warnings.sh`、`gen-seed` 两轮、`test/ir` 分布——计时**只作报告**，不设门禁。
2. **拆分优先**（A2 主验收）：macos/拆两个 job（治理门 + AST/L0 套件并行），单 job ≤50 分钟。
3. **预算棘轮（C′，A2 附加验收）**：`check-ast.sh` 夹具登记 `tools/gates/check-ast-manifest.tsv`
   （首跑冻结基线），新增 gate 校验"脚本引用的夹具 ⊆ manifest"，未登记接入即红；
   上调基线 = 口径变更、须新 D；墙钟连续两跑 >120 分钟自动升级为口径变更候选（逃生阀）。
   实施 = DEV 红先行（未登记夹具负例）→ manifest gate → 绿。
4. **避免静默滴漏**（A3）：`cancelled(超时)` 与 `cancelled(pending 被顶掉)` 在台账分记
   （本卡红证节已示范口径）。

## 验收

- A1：macOS 上逐 phase 的实测计时（原始输出）成文，据此给出拆分或抬上限的判断。
- A2：改造后 `macos-clang` 连续 ≥3 个 run 完成（`success` 或明确失败），且单 job
  用时显著低于上限（目标 ≤ 50 分钟）；**附加（D-118 判 C′）**：check-ast manifest
  gate 红→绿（未登记夹具负例先行），基线入 `tools/gates/check-ast-manifest.tsv`。
- A3：CI 台账/排期记录里，`cancelled(超时)` 与 `cancelled(pending 被顶掉)` 分开登记。

## 关联

[sh209-dg09-stage2](sh209-dg09-stage2.md)（阶段 II 每次 push 都触发 CI，是本卡的超时放大器）·
[master-schedule](../../docs/planning/master-schedule.md)（当前 CI 记录口径）
