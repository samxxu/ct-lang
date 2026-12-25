---
id: sh195-d2-acceptance
head: eb9239f56
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh195-d2-acceptance —— SH-195 D2 是否接受 56 处剩余（结构性阻挡）还是必须归零

## 争点

SH-195 当前窗（12-23～01-16）的验收在 [卡面](../../issues/selfhost/sh195-dogfooding-d2d3d4-remainder.md)
顶部与 [master-schedule](../../docs/planning/master-schedule.md) 第 133 行仍写
「D2 `realloc` 直调归零」。D2 收口记录（卡面尾部）实测 **56 处/30 文件**，主张三处
结构性阻挡使 D2 到达「收益边界」，把口径改为「大表容器化 + 边界」，并称三处阻挡
有 `symrows-private-helper` / `d2-charstr-ratchet` 两场 battle 依据。

`checker-sh195`（2026-12-26，HEAD `cb8911478`）复核：
- `realloc(`=56 属实；收口记录称 12 切片、表中只列 10 个已落地（⑨/⑪/⑬ 受阻）；
- `SH-194` pin 合计 57、实测 56（`StmtSwitch` pin 2 对 1）；
- 4 个受阻簇（StmtMatch 6、Expr 6、MapBuild 5、PkgLock 5，共 22 处）仍是可增长行/文本表；
- `.type.ct` 禁自由函数、companion 方法帽 12 是真实规则，但 `MatchGroupNs=12`、
  `PkgLockNs=12` 的同单元其他 companion 仍有方法余量，H7 属政策限制；「不可绕」未证明；
- 两场既有 battle 只裁 Symbols grower 与 `char *`/`void *` 形参，并未裁三处阻挡；
  三条 LANG/治理债未见对应卡。

三个方案：
- **A（严格）**：D2 验收保持「`realloc` 直调归零」；56 处不算达标，必须解决三处阻挡
  （或另立 LANG/治理债并排窗），SH-195 当前窗不关闭；修改 schedule/卡面去写清仍差 56。
- **B（接受边界）**：接受 D2 当前窗在 56 处收口，改卡顶/排期验收为「大表容器化 + 边界」；
  三条债另立卡；SH-194 棘轮继续钉住 56；D2 当前窗关闭。
- **C（暂不裁，补证据/补欠）**：保留 open，先补齐 12/10 切片账、pin 57/56 事实、4 簇
  是否可容器化与三处阻挡的可绕性；三条 LANG/治理债立卡后再由 REQ/REV 裁 D2 是否可接受。

## 背景与触发

- 触发：B-5（用户要求遇不确定即 battle）。
- 当前 HEAD：`eb9239f56`。
- 相关：SH-195、SH-194、SH-209、LANG-73、D-37/D-39/D-41/D-64、battle
  `symrows-private-helper` / `d2-charstr-ratchet`、`checker-sh195` 报告
  （`.temp/checker-sh195-report.md`）。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 56、12/10 切片、pin 57/56、4 簇事实准确 | `grep`/`tools/check.sh libc-ratchet`/卡面表/`battle probe` |
| J-2 | 三处阻挡是否真正不可绕（语言规则/门禁/方法余量/H7） | Parser/spec/type_cap/H7 证据；同单元 companion 方法与可绕方案实测 |
| J-3 | D2 收口记录的口径改写是否有既有 battle/REQ/REV 授权 | 两场 battle verdict 覆盖范围；三条债卡是否存在；卡顶/schedule 原文 |
| J-4 | A 的代价/可行性（解决三处阻挡与排窗）vs B 的验收下限风险 | 阻断点源码/测试/语言改动量；D2 目标与 precedent |
| J-5 | D3/D4 证据现状（含 `--print-main` 修复）是否影响 D2 裁定 | 聚合 `sh195_metrics_consumers.sh` 32/32；D4 语义/口径记录 |
| J-6 | 若 B/C：owner、触发、债卡、schedule/卡面更新可执行；若 A：必需阻挡与后续 | 文本/diff/owner 清单 |

> 缺逐条判据即不立案（§7.1）；占位符未替换时 `battle.sh check` 会拒绝。

## 席位与边界

| 字段 | 值 |
| --- | --- |
| proposer | DEV |
| opposition | ARCH |
| judge | EDITOR |
| 禁止触碰 | selfhost/**, lib/**, bootstrap/**, test/** |

- 证据按 §7.7 E1–E5 提交；每轮至少新增 1 条 E1/E2（§7.11）。
- 最多 3 轮；三轮无结论按 §7.10 出 C 或 open-question。
