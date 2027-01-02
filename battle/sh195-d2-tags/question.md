---
id: sh195-d2-tags
head: 784bda1ad
trigger: B-5
proposer: DEV
opposition: REV
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh195-d2-tags —— D-83 的 B/C 挂账位点如何做「tagged-exception + SH-230 度量同步」

## 争点

D-83 已把 SH-195 D2 射程定为元素数组 A 档；当前 main `784bda1ad` 上 A 档 14/14 已清，
全树 clean `realloc(` 由 32 降至 **18**，即 D2 余数 18 = B+C 挂账。D-83 的收口口径
还要求两条尚未落地的动作：

1. B/C 挂账位点按 **tagged-exception 注释标签**显式化（复用 `free_fn_check` 先例，
   当时有 134 个 tagged exception）；
2. **SH-230 度量同步**。

难点是：D-83 只给了方向，没有给 D2 专用标签名/类别/放置层级，也没有给一条
能拒绝「新增未标记 realloc」的机器判据；同时 B 档写「7 处」但只列 6 个明确文件，
C 档写「10 处」但实测还有第 19 行外的 `PkgIndex.type.ct:44`，`Module.h.ct` 的
`Unit.dep` 行（D-83 时 line 2802，今 line 2792）也未在显式名单内。卡面目前写
「待 REQ/REV 核定后按标签清点」。

三个方案：

- **A（站点级 `ct-d2:` 标签 + 机器门禁）**：在每个剩余 clean `realloc` 位点上方
  加 `/* ct-d2: B -- ... */` 或 `/* ct-d2: C -- ... */`（沿用 `ct-free` 的
  「类别 + ≥8 字理由 + 行/紧邻注释块」判定模式，但作用于调用位点而非函数）；
  新增/扩展一条门禁，要求每个 clean `realloc` 位点恰有一个合法 `ct-d2` 标签，
  统计 B/C 数并 pin（当前候选拆分 B7/C11）；`Module.h.ct:2792` 归 B（stride 行池）、
  `PkgIndex.type.ct:44` 归 C（字节缓冲）。SH-230 五信号因注释被剥离应保持不变，
  但必须重跑并将 pin 同步到同批证据。
- **B（沿用 `ct-free` 函数级标签）**：只在现有自由函数上加 `ct-free` 标签，不新增
  站点级标签/门禁；靠 `libc-ratchet` 的 realloc pin 18 与卡面手工清单作为 D2 余数。
- **C（只做文书显式化）**：只在每个位点写解释性注释并在卡面/排期列清 B/C 名单，
  不新增门禁、不引入新标签语法；D2 余数仍以 `libc-ratchet` realloc=18 为准。

## 背景与触发

- 触发：B-5（USER 要求遇不确定即 battle）。
- 当前 HEAD：`784bda1ad`。
- 相关：[D-83](https://github.com/samxxu/ct-governance/blob/main/docs/planning/task-dispatch-2026-12-13.md)、
  [dogfooding §2 D2](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)、
  [SH-195 卡](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md) 顶部 D2 行及
  切片㊹段、`tools/gates/free_fn_check.py`、`tools/gates/libc_ratchet_check.py`、
  SH-230 卡与 `tools/dogfood_metrics.py`。
- 当前实测：`libc-ratchet` realloc=18；剩余位点：
  B 候选 `ast/Arena.type.ct:217`、`lir/LModule.type.ct:493`、`tir/TModule.type.ct:559`、
  `tir/TBuilder.type.ct:506`、`symbols/Symbols.type.ct:95`、`build/AmalgamWriter.h.ct:88`、
  `build/Module.h.ct:2792`；
  C 候选 `pkg/PkgText.h.ct:169`、`build/Cache.type.ct:127`、`lir/LowerExpr.type.ct:214`、
  `pkg/PkgInstall.type.ct:1934`、`build/ModuleBoundary.type.ct:493`、
  `semantics/TypeInitRewrite.type.ct:377`、`source/Sh.h.ct:72/444/478`、
  `grammar/ParseSupport.h.ct:1810`、`pkg/PkgIndex.type.ct:44`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 18 个剩余 clean `realloc` 位点的 B/C 划分与 D-83 的 7+10 计数、未列名位点（`Module.h.ct:2792`、`PkgIndex.type.ct:44`）自洽，且与 D-83 A 档 14 处不重叠 | `libc-ratchet` 原始计数/行号、git 历史 5df79ffce、D-83 文本、候选拆分复核 |
| J-2 | 选定的标签语法能表达 exception、类别与理由，不破坏现有 `ct-free`/`libc` 棘轮、`.type.ct` 规则或注释剥离度量 | 语法可执行性、已有标签先例、`free_fn_check`/`libc_ratchet_check`/`dogfood_metrics` 行为 |
| J-3 | 若选 A/B：门禁对新增未标记 realloc、非法类别/过短理由、重复标签给出红证；对合法标签给绿证，并能给出 B/C pin | 新/改门禁的负例与正例、`tools/check.sh` 接线、check-all 接入 |
| J-4 | SH-230 五信号在本次注释/标签改动后不变（或明确重 pin），且注释剥离行为不被破坏 | `tools/dogfood_metrics.py --print`、`tools/gates/dogfood_adt_check.py`、基线/Pin 对比 |
| J-5 | 成本与归属清晰：是否必须新增门禁、是否阻塞 D2 收口、谁维护标签，及 D-83 名单差额如何闭环 | 方案代价量化、与 free_fn_check 134 先例对齐、卡/排期/D-83 更新清单 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | REV |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/**, test/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
