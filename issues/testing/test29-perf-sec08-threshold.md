# TEST-29 · `perf-sec08` 倍率阈值收紧到 10%（2.2×）

| 项 | 值 |
| --- | --- |
| 模块 | testing（性能护栏阈值；不改产品行为） |
| 定性 | 门禁阈值收紧 |
| 严重度 | **Low（P3）** |
| 优先级 | **P3（v1.2.4）** |
| 状态 | **open** |
| 窗口 | **v1.2.4**（质量门禁批；原 v1.2.18 收敛回本批） |
| 锚点 | `600d3178`（2026-12-02）；[全项目评审](../../docs/reviews/2026-12-01-full-project-review.md) FR-18；[评估](../../docs/reviews/2026-12-01-full-project-review-assessment.md) |
| 文件 | [perf-sec08.sh](../../test/security/perf-sec08.sh) |
| 依据 | 现行倍率上限 2.5×；线性为 2.0×，收紧 10% 即 2.2×；近期实测 1.72–1.97× |

## 1 现状

`perf-sec08.sh` 以 12.5k / 25k / 50k 三档、各跑三次取中位，断言：

- 50k `ct check` 中位 ≤ 5s；
- `t25/t12.5 ≤ 2.5×`、`t50/t25 ≤ 2.5×`（线性增长是 2.0×）；
- 50k 末尾未闭合 `struct` 的诊断仍在第 50002 行。

**本次不改现状**：阈值保持 2.5×，只立卡。

## 2 目标

把两个倍率上限从 2.5× 收紧到 **2.2×**（线性 2.0× 上浮 10%）。5s 绝对预算与 tail 用例不变。
这是收紧，不是放宽；不得为了过门禁调高 5s 或减少重复次数。

## 3 前置（先评估，后改数）

改阈值前必须先记录，否则容易变成随机红：

- **基线分布**：同一台机器、同一 `CC` 与优化参数，连续跑至少 10 轮，记录 `t25/t12.5`、
  `t50/t25` 的中位与最大/最小；另记录 CI 环境（负载更抖）的一组样本。
- **随机红风险**：三次取中位对短输入抖动仍敏感；若基线最大值逼近或越过 2.2×，
  先记录并说明，再决定是否提高重复次数/改用更稳的统计量，而不是直接放宽阈值。
- 评估结论写入本卡后，才提交把 `2.5` 改为 `2.2` 的改动。

## 4 验收

- 基线分布（本地 ≥10 轮 + CI 一组）入卡。
- 收紧后 `perf-sec08` 连续多轮绿；若出现随机红，按 §3 记录并调整统计方式，不调回 2.5× 蒙混。
- 5s 绝对预算、三档输入与 tail 断言不变。

## 5 关联

- [TEST-28](test28-full-review-gates-conformance-goldens.md)（FR-03/08/09/19）
- [perf-sec08.sh](../../test/security/perf-sec08.sh)
- [SEC-08](../../issues/security/sec-08-struct-quadratic.md)（该护栏的本体修复）

## 6 执行记录（2026-12-02，v1.2.4）

基线环境：macOS 26（arm64）、Apple clang 21.0.0、`CC=cc`、冻结 seed 编译
（`-Wall -Wextra -std=c99`），同一二进制 `/tmp/ct-perf/ct`，连续 10 轮，每轮三档各 3 次取中位。

| 轮次 | t25/t12.5 | t50/t25 | 50k 中位 |
| --- | --- | --- | --- |
| 1 | 1.87× | 2.00× | 0.200s |
| 2 | 1.88× | 1.96× | 0.202s |
| 3 | 1.87× | 1.91× | 0.196s |
| 4 | 1.85× | 1.95× | 0.197s |
| 5 | 1.87× | 1.97× | 0.199s |
| 6 | 1.91× | 1.97× | 0.198s |
| 7 | 1.89× | 1.91× | 0.197s |
| 8 | 1.89× | 1.94× | 0.203s |
| 9 | 1.90× | 1.90× | 0.196s |
| 10 | 1.87× | 1.93× | 0.199s |

- `t25/t12.5`：最小 1.85×、最大 1.91×、中位约 1.88×；
- `t50/t25`：最小 1.90×、最大 2.00×、中位约 1.945×；
- 50k 中位 0.196–0.203s，远低于 5s 绝对预算。

**结论**：最大值 2.00× 与 2.2× 之间仍有 10% 余量；三次取中位在本机 10 轮内未出现随机红，
按卡收紧到 **2.2×**。收紧后连续两次运行：

| 收紧后轮次 | t25/t12.5 | t50/t25 | 50k 中位 | 结果 |
| --- | --- | --- | --- | --- |
| 1 | 1.84× | 1.96× | 0.204s | OK |
| 2 | 1.90× | 1.92× | 0.205s | OK |

两次均 `security/sec08: OK`，第二条运行后接入 nightly。

**CI 样本**：本沙箱无法访问 GitHub Actions runner，未伪造 CI 数字；nightly 已新增
`perf-sec08` 作业，首次运行会把 CI 环境的一组中位与倍率补记到本卡。该缺口不影响阈值本身
（本地 10 轮最大值 2.00× < 2.2×），但 CI 样本在首次 nightly 前仍标记为 pending。

## 7 REV 复核（2026-12-04，基线 `d4e7b5990` / v1.2.6）：保持 open

> 完整报告：[2026-12-04-v124-leftover-open-audit.md](../../docs/reviews/2026-12-04-v124-leftover-open-audit.md) §6。
> 本次只追加复核证据，不改阈值、不改代码/版本/tag。

### 7.1 已落地

- `test/security/perf-sec08.sh:14-21` 断言 `t25/t12.5 ≤ 2.2x`、`t50/t25 ≤ 2.2x`、50k 中位 ≤ 5s；
  三档 12.5k / 25k / 50k、各三次取中位、tail 用例仍在 50002 行；文件头记录了 v1.2.3 的 10 轮基线。
- §6 的本地 10 轮表与收紧后两轮表保持入库；阈值为 **2.2×**（不是 2.5×）。

### 7.2 未过：HEAD 上脚本在倍率断言前就失败

```console
$ sh test/security/perf-sec08.sh .temp/audit/ct-ast
FAIL security/sec08: ct check s12500.ct exited 1: ...:257:1: error: the direct-cycle analysis covers only the first 256 struct rows, but this program declares 12500; a cycle in the remaining rows is not reported
# exit 1
```

最小复现（300 个 struct）：

```console
$ awk 'BEGIN{for(i=1;i<=300;i++)printf "struct S%d { int x; }\n",i}' > cycle300.ct
$ ct-ast check cycle300.ct ; echo rc=$?
cycle300.ct:257:1: error: the direct-cycle analysis covers only the first 256 struct rows, but this program declares 300; a cycle in the remaining rows is not reported
rc=1
$ ct-ast compile cycle300.ct -o /tmp/c300.c ; echo rc=$?
cycle300.ct:257: warning: the direct-cycle analysis covers only the first 256 struct rows, ...
rc=0
```

根因：v1.2.6 的 [SH-128](../selfhost/sh128-full-review-layering-capacity.md) 在
`selfhost/ct-ast/frontend/module/Module.h.ct:5343-5356` 引入 `CYCLE_ROWS = 256` 窗口诊断；
`ct check`（及 `leaks = error`）把它升级为 error。`perf-sec08` 的三档输入都是 12.5k+ 个 struct，
因此必然退出 1，**2.2× 阈值本身没有被触发**。

### 7.3 收口条件

1. 修 `perf-sec08` 与 cycle 窗口的冲突（例如脚本改用 `ct compile`，或让该诊断在未启用
   `leaks=error` 时不升级），附红/绿证据；
2. 修复后连续多轮跑绿，再补 CI 的一组中位与倍率（nightly 首次成功运行）；
3. 两项都到位后由 REV 转 `verified`；本次不预判。

## 8 修复后复跑（2026-12-04，基线 `bc9b62c69`，DEV）

> 不改阈值（仍 2.2×）、不改三档输入与 tail 断言；本轮只记录修复后的实跑。
> 根因与修复见 [SH-128](../../issues/selfhost/sh128-full-review-layering-capacity.md) §6。

```console
$ sh test/security/perf-sec08.sh .temp/tmp/ct-new
sec08 check 12500: median 0.051s ['0.051', '0.051', '0.052']
sec08 check 25000: median 0.100s ['0.100', '0.100', '0.102']
sec08 check 50000: median 0.203s ['0.214', '0.202', '0.203']
sec08 ratios: t25/t12.5 = 1.96x, t50/t25 = 2.02x
sec08 tail: .../tail.ct:50002:1: error: unexpected token
security/sec08: OK    # exit 0
```

另一轮（三档各 3 次）为 1.85× / 1.93×、50k 0.212s；均在 2.2× 与 5s 内。
动态 cycle 图（`69f488aa8`）不再让 `ct check` 在大输入上退出 1。

**仍 pending**：CI/nightly 的一组中位与倍率（沙箱无 runner 访问），首次
nightly 成功后回填 §6；本卡不因此提前标 `verified`。
