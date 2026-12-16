# battle/s3-gap-window-1 反对席（REVIEW）— 方案 B：不可穿插，§5.1 那一行须删改

## 立场摘要

反对 A（含其弱化版）。理由不是「D-24/D-25 是 USER 批准」这一条（虽然它成立），
而是**一个更硬的事实**：这七项**全部**要改 `selfhost/**` 或 `lib/core/**`——
即全部占用 selfhost 单写者。「可穿插」在物理上不成立。

## E1 — 命令与原始输出

逐卡取「模块」字段：

```console
$ for id in sh190 sh191 sh192 sh202 sh203 sh205 sh206; do grep -m1 '| 模块' issues/*/$id-*.md; done
sh190   source / Sh（scratch）、main
sh191   grammar / StmtMatch
sh192   emit / DeclWriter / ShellWriter / shim
sh202   selfhost/ct-ast/pkg/Pkg.h.ct
sh203   selfhost/ct-ast/lir/LowerTypes.h.ct
sh205   selfhost/ct-ast/emit/EmitWriters.h.ct
sh206   lib/core/String.h.ct
```

**7/7 全部落在 `selfhost/ct-ast/**` 或 `lib/core/**`。** 没有一项是纯 `tools/`、纯文档或纯夹具。

## E2 — 锚点

- **【核心，支持 B】** master-schedule 开头「单写者纪律：`selfhost/ct-ast/**` 源码线串行」；
  `task-dispatch-2026-12-13.md` 头部亦明列此纪律；
- **【核心，支持 B】** §5.1 那一行写的窗口内容本身是「**硬件线**全力推进 REQ-HW-020 P0」——
  即该窗已被硬件线占用；把七个 selfhost 项也塞进去，**既违反单写者，又与硬件线撞线**；
- **【支持 B】** D-24（USER 批准）定 SH-190→02-03～05、SH-191→02-07～08、SH-192→04-27～05-08，
  `task-dispatch-2026-12-13.md:35`；D-25 定 SH-202/203/205/206→M1/M2 批间空隙
  （`task-dispatch-2026-12-13.md:36`）——**USER 已批准的定序**；
- **【不利于 B】** 主张席指出 D-16 用「批间空隙」作机会点语义（`:27`），这点成立；
  但 D-16 的「随批清」也**没有**把任何一项提到「M1 之前」；
- **【不利于 B】** 若空窗真的完全无事可做，那是排期浪费；但「浪费」不等于「授权改序」。

## E3 — 可证伪预测

若 B 正确，则：

1. 在 12-17～24 期间对任一项开工，都会产生 `selfhost/ct-ast/**` 改动；
2. 而 M1 四卡（12-25 起）同样要改 `selfhost/ct-ast/**`——两者串行冲突；
3. 若实测发现某卡实际只改 `test/` 或 `tools/`，则该项可从「不可穿插」中移出。

预测 2 是结构性的（M1 是 selfhost 源码线），无需实测即成立。

## E4 — 代价量化

- 按 B：空窗期内 selfhost 源码线真的空着，约 8 天；但这 8 天是**有意留给硬件线**的
  （§5.1 原文），不是闲置；
- 按 A：需重新协调硬件线 + 七个 selfhost 项 + M1 的串行顺序，且要改动 USER 批准的
  D-24/D-25 定序——代价远大于省下的 8 天。

## E5 — 对主张席最强论点的 steelman 回应

主张席最强论点是：「我主张的是弱化版——只改 §5.1 的**表述**，不改任何卡的窗口。」

回应：**这正是本席要的结论，但理由不同，因此措辞要求更严**。主张席认为
「不占单写者的子集可穿插」；本席 E1 证明**该子集为空**——七项全部占单写者。
因此 §5.1 那句话不该被「收敛」，而应**删去「可穿插 SH-190/…」这一整段**，
改为指向各卡窗口，或明写「本窗不放 selfhost 项」。

- 席位：REVIEW（本会话席位；单会话偏离，见 `question.md`）
