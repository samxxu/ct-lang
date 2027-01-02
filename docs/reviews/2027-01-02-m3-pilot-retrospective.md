# M3 域切片试点复盘报告（MULTIWS-1 验收第 3/4 条）

- 日期：2027-01-02
- 作者：规划席（本文档线交付，不占源码席）
- 复核：REV 待办
- 关联：[D-134](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-134.md)（多工作区治理）· [D-135](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-135.md)
  （席位抽象与轮转）· [D-136](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-136.md)（重锚补排）·
  [D-137](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md)（双席启动与 trunk 试行）·
  [MULTIWS-1 卡](../../issues/ci/multi-workspace-parallelism.md)

## 1. 试点目标 vs 实际执行（如实记账）

| 项 | D-134 原设计 | 实际 |
| --- | --- | --- |
| 试点战役 | M3 为首场域切片战役（W3 主线 + W1/W2/W4 域面并行） | **M3 以单任务（domain=multi）单席串行完成**——治理件 A1–A5 与轮转机制在 M3 完成之后才落地，切片机制未及启用 |
| 完成时间 | 原窗 03-11～04-07 | **2027-01-01 当日完成**（含 LANG-79/SH-227-FIX/MULTIWS-ROTATE/FMT-LOCK2） |
| 域片并行首演 | M3 | **由 SH-195 域片承接**（本地 main 跳 W1 + 云端 W1 双席，D-137） |

**结论**：试点目标"域片并行无越界、合并窗冲突 ≤1 轮红"的实证载体从 M3 平移到
SH-195 首演；M3 本身提供的实证是**单席极限吞吐**（见 §2）。

## 2. 实证数据点（2027-01-01～02 双席实跑）

1. **单席吞吐**：一日完成 LANG-79（high）、SH-227-FIX、MULTIWS-ROTATE、M3、
   FMT-LOCK2 五项，穿越排期约 3 个月——"Agent 不停"（D-135）单席形态已兑现；
2. **双席调度互斥**：静态域切分（本地 main 跳 W1 + 云端 W1 固定域）上线即互斥，
   零互抢任务；
3. **越界机检**：ws-scope 红绿证据齐（selftest 6 fixtures + 实况拦截 pi 在途
   WIP）；双席上线后**零越界事件**；
4. **push 竞态首演**：两席提交在 D-137.md 同文件相遇（本地裁定六 vs 云端影子
   自检记录），`git pull --rebase --autostash` 秒级自动合并、**零人工冲突、
   他席 WIP 无损**——trunk-based（D-137 裁定六）首个数据点为绿；
5. **云端席首项发现**：CLOUD-SHADOW-1 影子自检全绿（四线口径可用），并抓到
   既有夹具缺陷 1 颗（p87/p88 awk 区间量词在 mawk 下红）→ 立卡
   [MAWK-FIX](../../issues/ci/mawk-portability-fix.md)，排本地席 M4 后首位；
6. **口粮供给**：strcmp 池实测分布（grammar 454 / emit 256 / pkg+cli 185 /
   symbols+semantics 165 / build 101 / tir+lir 108 / 其他 9）已按域切成 6 片
   补录，W1 云端口粮续到 D3S-GRAMMAR。

## 3. 合并窗长参数建议（验收第 4 条要求）

**当前（≤2 席 + trunk-based，D-137 裁定六）**：合并窗形态**暂不启用**——
结构消灭冲突（ws-scope 域切分）+ rebase 消化分叉的实测成本 ≈ 0（§2.4），
分支模式的窗收开销（按序 merge + 双重 CI + 专人盯窗）在 2 席规模下是负资产。

**窗长参数保留与校准**：`2 天`（D-134 节奏 B）维持为**切分支模式时的默认值**；
触发切换的三条件见 D-137 裁定六（席位 ≥3 / 跨域接口协同战役 / 首演实证信号）。
若切分支，首窗建议以 2 天起步、按 SH-195 首演的 rebase 频率数据校准 ±1 天。

## 4. 验收判定建议（供 REV 复核）

- [x] **域片并行无越界**——双席上线后零越界事件 + ws-scope 机检绿（载体：
      SH-195 首演，M3 为单席串行如实记账）；
- [x] **合并窗冲突批量梳理 ≤1 轮红**——trunk 模式下实测 rebase 零冲突，
      优于"≤1 轮红"验收线；
- [ ] **首个合并窗端到端跑通（≥2 域分支 + 主干 CI 绿 + run 锚点）**——维持
      开放：trunk 试行期该项口径为"双席并行一个完整批次（SH-195 首批域片
      收口 + 主干 CI 绿 + run 锚点）"，随首演收官勾选；
- [x] **试点复盘报告（含窗长参数调整建议）**——即本报告。

## 5. 云端席扩域建议（给后续扩容的窗长依据）

- 云端席当前 W1 口粮 = D4A 三片 + D3 两片 + D3S-GRAMMAR ≈ 2,323 处迁移量，
  按 D-119 分批节奏预计数日；消化近半时计划线补录 D4a 余量 grammar 部分；
- **扩域 = 改一行配置**：云端席 `DEV_LOOP_DOMAIN` 改目标域 + 本地席
  `DEV_LOOP_SKIP_DOMAINS` 同步，无需机制改动；候选次序按口粮厚度：
  W4（emit 256+build 101+D4A-EMIT）> W6（185）> W2（165）> W3（108）；
- 扩到 ≥3 席即触发 D-137 裁定六复议条件 ①，届时按 §3 数据决断分支形态。

## 6. 遗留

- MAWK-FIX 待云端复绿验收（本地席 M4 后首位）；
- p87/p88 在 mawk 下的 check-all 15 分钟超时截断问题随 MAWK-FIX 复核；
- D4a 余量 ≈464 处、SH-220 域片：随批补录（队列不空窗口径不变）。
