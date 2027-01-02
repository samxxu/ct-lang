---
id: MULTIWS-1
title: "多工作区并行治理：15 模块 × 7 工作区（D-134 地基件实施）"
status: open
area: ci
severity: P1
opened: 2027-01-01
confirmed-by: USER（2027-01-01 D-134 三裁定：15 模块 / B 定窗 2 天 / 分配表 7 区）
---

# MULTIWS-1 · 多工作区并行治理（D-134 实施卡）

## 裁定摘要（D-134）

15 模块（14 子域 + lib/core）｜7 工作区各锁 1–3 模块不得越界｜合并 B 定窗 2 天｜
主干战役链不变、战役内部按域切片｜试点战役 = M3。

## 阶段

- **P0 治理件（并行上线前）**：
  - A1 dev-queue schema 加 `domain` 列（计划线派片用）；loop 按域过滤派发；
  - A2 越界机检门禁：按改动文件路径验工作区模块权限（`tools/check.sh ws-scope`）；
  - A3 D-130 单实例锁按域改造（每工作区独立 dev-loop 实例 + 域锁）；
  - A4 轮次制"一推一冻"改**域冻结**：冻结只限本域路径，跨域照常；主干 CI 五线不变；
  - A5 合并窗流程：2 天窗、窗内按序合并 + 主干轮次统一收；窗长可调参数。
- **P1 切换**：LANG-79 收口后切换；切换前串行队列照跑（在途任务不动 deps）。
  **本地过渡模式（D-135）＝ 单席跨域轮转**：一席按调度序（①multi 优先②W1→W7
  首个就绪）任务完成后自动换域派发、身份按任务行 domain 注入、失败/待裁决让位；
  云端席转起后同一套原语升级为真并行。DEV 实施 = 队列 MULTIWS-ROTATE 任务。
- **P2 试点**：M3 为首场域切片战役——W3 主线（D-104 阶梯全落 tir/lir）、
  W1/W2/W4 同步 unsafe 边界各自域面、FMT-LOCK2 主干收口；试点复盘后全面推广。
  **实跑更新（2027-01-01）**：M3/FMT-LOCK2 单席完成；双席并行按
  [D-137](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-137.md) 启动——本地 main 跳 W1（MULTIWS-SEATSPLIT
  实施）、云端阿里云上海 = W1 固定域（影子自检 CLOUD-SHADOW-1 先行），
  SH-195 首批域片为合并窗端到端首演。

## 合并窗流程（A5 SOP，D-134 节奏 B）

- **窗长 = 2 天**（`MERGE_WINDOW_DAYS` 语义参数，可调；试点复盘后校准）；
- **窗开**：计划线在卡面登记窗起止与参战域片清单（战役行 domain=multi 下的
  W# 切片行）；
- **窗内**：各域分支独立红→绿→推送，域冻结只限本域路径（A4 口径）；
- **窗收（按序合并 + 主干统一收）**：
  1. 按 W1→W7 序（或卡面裁定序）逐域合并绿分支入主干；
  2. 主干统一跑一轮 CI 五线 + `tools/check.sh ratchets`（收口必跑集）；
  3. 跨域接口冲突批量梳理统一修（轮次制红轮打法，≤1 轮红为验收线）；
  4. run 锚点落本卡；战役完成判据 = 全域片 done + 合并窗收。
- 冲突梳理的接口改动须走 [RFC-CT-001 接口演进协议](interface-evolution-protocol.md)。

## 落地记录（A1–A5 + ratchets，2027-01-01）

- **A1**：`dev-queue.tsv` 加第 8 列 `domain`（22 行补齐；口径：W1..W7=单域片、
  multi=跨域战役/共享面）；`tools/dev-loop.sh` `next_task` 按 `DEV_LOOP_DOMAIN`
  过滤（multi 仅主循环派发；不设=全域串行，向后兼容）。
- **A2**：`tools/gates/ws_scope_check.py`（`--selftest` 6 fixtures OK）+
  `docs/planning/workspace-map.tsv`（映射外路径=共享区不判越界）+
  `tools/check.sh ws-scope <域>` 入口。红证：`ed3a49c58`（W1 触 symbols/emit 越
  界）rc=1；绿证：`8d7419fc9`（纯 lib/core，W7）rc=0；实况红证：LANG-80-MERGE
  在途 WIP（lib/core+emit+grammar+symbols 未跟踪文件）在 W3/W7 视角全红。
- **A3**：`dev-loop.sh` 锁/pid/IDLE/任务书按域独立（`dev-loop-<domain>.lock` 等），
  HALT 保持全局闸刀。
- **A4**：`tools/dev-prompt.md` 纪律 §2 域冻结口径（冻结只限本域路径，跨域照常）。
- **A5**：本卡「合并窗流程」节（2 天窗 SOP，窗长为可调参数）。
- **ratchets**（SH-227-FIX 配套）：`tools/check.sh ratchets` 聚合入口
  （charstr+libc+adt-signals+trait-names 一次跑）；`dev-prompt.md` 纪律 §5 收尾
  必跑；队列插 SH-227-FIX 行（deps=LANG-79）。现状 charstr 两文件红
  （ExprInstantiate 60>53、Symbols 460>457）= SH-227-FIX 任务本身，预期。

## 落地记录（MULTIWS-ROTATE / D-135，2027-01-01）

- **调度序**：`tools/dev-loop.sh` `ordered_ready` / `select_next` 单席（默认或
  `DEV_LOOP_DOMAIN=main`）= 跨域轮转：multi 优先 → W1→W7 首个就绪；队列空才
  IDLE。`DEV_LOOP_DOMAIN=W1..W7` 降级为多席固定域可选配置（只派本域片）。
- **身份注入**：任务书按任务行 domain 注入角色头（W# 席列本域模块 + 共享区；
  multi 席=跨域战役/共享面）；dispatching pi 时带 `DEV_LOOP_TASK_ID` /
  `DEV_LOOP_TASK_DOMAIN`。`tools/dev-prompt.md` 新增「角色头与域身份」段。
- **ws-scope 随任务域**：`tools/gates/ws_scope_check.py` 新增 `--task` 与
  `DEV_LOOP_TASK_ID` 查 `dev-queue.tsv` 第 8 列解析域（优先于
  `DEV_LOOP_DOMAIN`）；`multi` 席不判单域越界。`tools/check.sh ws-scope`
  不再把 `DEV_LOOP_DOMAIN` 当唯一来源。
- **失败/待裁决让位**：未 done 任务记入本轮让位集合，先派其他就绪任务；
  单任务失败达 `MAX_FAILS` 或卡面出现 `待裁决: <摘要>` 行后跳过；
  只有全队就绪任务均不可推进才 touch HALT 停机（不再单任务失败即停机）。
- **夹具与证据**：`test/gates/multiws_rotate_test.sh`（ws-scope 任务行域解析 +
  dev-loop 调度序/固定域/角色头/让位/待裁决/全阻塞 selftest）；红证
  `rc=2`「`ws-scope: 未知参数 --task`」（`.temp/multiws-rotate-red.log`），
  绿证 `rc=0`（`.temp/multiws-rotate-green.log`）。

## 落地记录（MULTIWS-SEATSPLIT / D-137，2027-01-01）

- **跨机席位切分**：`tools/dev-loop.sh` 的 `ordered_ready`/`select_next` 支持
  `DEV_LOOP_SKIP_DOMAINS`（逗号或空格分隔，如 `W1`、`W1,W4`）：仅在 `main`/
  未设 `DEV_LOOP_DOMAIN` 的跨域轮转模式下跳过分配给他席的域；固定域模式
  （`DEV_LOOP_DOMAIN=W1..W7`）忽略该变量；默认空 = 不跳，向后兼容。
  本地席配置 = `DEV_LOOP_SKIP_DOMAINS=W1`（`tools/com.ctlang.dev-loop.plist`
  的 `EnvironmentVariables` 同步，已装回 `~/Library/LaunchAgents/` 并重启 loop）。
- **夹具与证据**：`dev-loop.sh --selftest` 新增跳域 / 多域 / 固定域忽略三组
  fixture；基线红证 `rc=1`「`FAIL skip W1: got [B C A D] want [B A D]`」
  （`.temp/seat-split-red.log`），实现绿证 `rc=0`（`.temp/seat-split-green.log`）；
  `test/gates/multiws_rotate_test.sh` 全绿（ws-scope 10 fixtures + 调度 selftest）。

## 验收

- [x] A1–A5 治理件落地并夹具覆盖（含越界红证）；
- [x] 单席跨域轮转（MULTIWS-ROTATE，D-135）上线：任务完成后自动按调度序换域
      派发，身份注入正确，失败/待裁决让位不停机；
- [ ] 首个合并窗端到端跑通（≥2 域分支 + 主干 CI 绿 + run 锚点）——trunk 试行期
      （D-137 裁定六）口径改为"双席并行一个完整批次（SH-195 首批域片收口 +
      主干 CI 绿 + run 锚点）"，随首演收官勾选；
- [x] M3 试点：域片并行无越界、合并窗冲突批量梳理 ≤1 轮红——M3 实为单席串行
      （治理件后落地，如实记账），域片并行载体 = SH-195 首演；双席上线后零越界
      事件 + rebase 零冲突，优于验收线（[复盘报告](../../docs/reviews/2027-01-02-m3-pilot-retrospective.md)）；
- [x] 试点复盘报告（含窗长参数调整建议）——
      [2027-01-02 M3 试点复盘](../../docs/reviews/2027-01-02-m3-pilot-retrospective.md)
      （窗长 2 天保留为分支模式默认，trunk 试行期合并窗形态暂不启用）。

## 关联

[RFC-CT-001 修正版](interface-evolution-protocol.md)（接口演进协议——跨域
"不得越界改"的另一半）；SH-227-FIX（W7 首任务候选）。
