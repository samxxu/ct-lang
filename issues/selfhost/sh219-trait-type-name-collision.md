---
id: SH-219
title: "命名锚定与同基名互斥冲突：4 个名字既是 trait 又是类型"
status: verified
area: selfhost
severity: P2
opened: 2026-12-17
confirmed-by: DEV（按语言规范 §1 命名锚定核算全仓）
---

# SH-219 · `Foo.trait.ct` 与 `Foo.type.ct` 同基名：4 个名字双栖

| 项 | 值 |
| --- | --- |
| 模块 | selfhost / 语言规范 §1 + loader |
| 严重度 | **P2**（LANG-73 迁移的命名步会撞上，且是规范两条规则之间的冲突） |
| 状态 | **verified** |
| 窗口 | LANG-73 段 0～3 |
| 锚点 | `d77d5c807`（规范命名锚定） |
| 来源 | DEV 按规范核算全仓 |

## 现象

语言规范 §1「类型文件家族」有两条**同时成立**的规则：

1. **命名锚定**：
   > `.trait.ct` 的 trait 名必须与文件基名一致（`Foo.trait.ct` 内恰为 `trait Foo`）；
   > `.type.ct` 的基名必须与文件**主类型**完全一致（`Foo.type.ct` 以 `Foo` 为主类型）

2. **同基名互斥**：
   > 同一包内 `X.h.ct` / `X.type.ct` / `X.trait.ct` / `X.m.ct` 四者不得并存

**当一个名字既是 trait 名又是类型名时，两条规则直接冲突**：`Foo.type.ct` 与
`Foo.trait.ct` 必须同基名，而它们不许并存。

## 实测：全仓有 4 个这样的名字

```console
$ # 扫描 182 个 trait 名与 530 个类型名
$ python3 - <<'PY'
  traits & types  ->  EmitInvariant, ExprBinding, ExprTraitInst, ExprTry
PY
trait 数: 182, 类型数: 530
同名冲突: 4
```

逐例确认（以 `EmitInvariant` 为例）：

```console
$ grep -rn "trait EmitInvariant" selfhost/ct-ast/
selfhost/ct-ast/emit/EmitterCore.h.ct:134:pub trait EmitInvariant {

$ grep -rn "struct EmitInvariant" selfhost/ct-ast/
selfhost/ct-ast/emit/EmitInvariant.h.ct:144:pub struct EmitInvariant {
```

按规范命名，这两者会变成 `EmitInvariant.trait.ct` 与 `EmitInvariant.type.ct`——
**同基名**。

## 影响

| 项 | 影响 |
| --- | --- |
| 4 个双栖名字 | 迁移时**无法**同时满足命名锚定与同基名互斥 |
| 其余 178 个 trait | 基名与其宿主类型名不同，**不冲突**（如 `ScopeCoreOps` vs `Scope`） |
| 段划分 | 4 个分布在 `emit/`（2）与 `grammar/`（2），都在段 3 |

## 可选处置（未实施，交 ARCH/USER）

| # | 做法 | 代价 |
| --- | --- | --- |
| 1 | **重命名其中一个**（如 trait `ExprTry` → `ExprTryOps`） | 改代码，但只 4 处；与仓库既有 `*Ops` 命名习惯一致 |
| 2 | **放宽互斥**，允许 `.type.ct` + `.trait.ct` 同基名并存 | 推翻 USER 12:35 裁定；且 `ct_root_find` 的 `char **out` 只返回一个路径，要改签名 |
| 3 | **命名锚定加例外**：双栖名字只允许 `.type.ct`，trait 声明留在 `.type.ct` | 与「多实现 trait 必须独立」冲突（需查这 4 个是否多实现） |

**本席倾向 1**：改动最小、不改规范、不改 loader，且仓库里 trait 已有 `*Ops` 后缀的强惯例：

```console
trait 总数 182, 带 Ops 后缀 160 (88%), 不带 22
```

**注意**：`EmitInvariant` `ExprBinding` `ExprTraitInst` `ExprTry` 这 4 个恰好**都不带** `Ops`——
与 88% 的惯例相反，它们在命名上本就是异类。改名为 `*Ops` 反而更一致。

## 验收（采方向 1 时）

- 4 个 trait 改名（或 4 个类型改名），全仓不再有 trait/type 同名；
- `check-all` + `check-seed` 两轮逐字节；
- 新增门禁：扫描 trait 名与类型名的交集，非空即红。

## 与其他条目的关系

- 与 SH-218（拆 trait 循环 import）**独立**：那条是依赖环，本条是命名冲突；
- 与 battle `lang73-trait-per-type` 的裁定一（我在 12:47 前做的）**不同**：
  我原裁「基名 = 宿主类型名」，规范是「基名 = trait 名」，规范优先，我那条已作废。

## 后续（2026-12-17）：D-37 落地后本条自动解决

D-37 裁定「单实现接缝 trait 折叠为固有 impl」。实测这 4 个双栖名字**全部是单实现**：

| 名字 | impl 数 | D-37 处置 |
| --- | --- | --- |
| `EmitInvariant` | 1 | 折叠 → `trait` 声明消失 |
| `ExprBinding` | 1 | 同上 |
| `ExprTraitInst` | 1 | 同上 |
| `ExprTry` | 1 | 同上 |

**trait 没了，`X.trait.ct` 就不会产生，双栖冲突自然消失。**

因此本条**不需要改名**——折叠终态仍跟随 D-37 批次；但按 battle `sh219-trait-names`
（2026-12-25）判 **B**，本窗口先落一份限时命名例外（见下节）。窗口文本需 ARCH 对齐：
D-64 把 SH-209 提前到 01-19～23，D-37 设计窗 01-27～02-06，D-41「先晋升后折叠」，
本卡旧文的 04-27～05-08 与之不一致。
在那之前：

- LANG-73 迁移（02-09～03-06）**不碰这 4 个名字**——它们按现状内联进 `.type.ct`，
  只产生 `.type.ct` 一个文件，不触发同基名互斥；
- 段 0 的 loader 放宽只需处理 `.type.ct` + `.trait.ct` 的合法并存，
  不需要为双栖名字开特例。

**本条的严重度实际已从 P2 降为「随 D-37 解决」**，但状态词归 REQ/REV，DEV 只登记事实。

## 处置（B：限时命名例外，2026-12-25；D-105 / battle `sh219-trait-names`）

battle `sh219-trait-names` 裁判（EDITOR）判 **B**：保留 4 对同名，落盘限时例外，不改源码 /
seed / loader，不建 `.trait.ct`。依据与边界见 [D-105](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-105.md) 及
`battle/sh219-trait-names/verdict.md`。

- 名单（仅这 4 对）：`EmitInvariant`、`ExprBinding`、`ExprTraitInst`、`ExprTry`。
- 生效条件（同时）：trait 恰 1 个 impl；声明内联在宿主 `.type.ct`；无同名 `.trait.ct`
  且无同基名文件冲突；仍在 SH-219 登记且 SH-220 名单未占用。
- 只豁免「trait 名 ∩ 类型名」标识符交集；不豁免同基名互斥、不改 loader、不据此建
  `.trait.ct`；名单之外仍按交集为空检查。
- 失效：D-37 折叠落地、任一 trait 第二实现、条件破坏、或 SH-220 名单占用。
- 「方法帽」不作为理由（HEAD 上 `EmitOps` 仅 5 方法、`pub trait ExprOps` 不存在，
  `type_cap_report --json` 不报 trait 行）。
- 命名门禁（`trait 名 ∩ 类型名 = ∅`）**已落（2026-12-25）**：
  `tools/gates/trait_name_check.py`（selftest 6 夹具：第五交集/陈旧白名单/非
  `.type.ct`/第二实现/`.trait.ct` 均红）；`tools/check.sh trait-names` 入口；
  `selfhost/check-all.sh` 13j 块 + 13f 接线负例 `test/gates/sh219_trait_names_wiring.sh`。
  白名单恰为 4 对并校验单实现/内联/无 `.trait.ct`，陈旧白名单判红；现在实跑
  `trait-name: OK (… 4 whitelisted D-105 pair(s))`。
- 窗口冲突（SH-209 01-19～23 / D-37 设计 01-27～02-06 / D-41 先晋升后折叠 / 旧文
  04-27～05-08）由 ARCH 对齐；折叠终态不变，B 不依赖窗口。
- SH-218、SH-220 仍是独立后续；B 不关闭它们。

## 最终复核（REV/裁判，2026-12-27）—— 通过，verified

复核 HEAD `1de36700d`（D-105 签收后），按 D-105 验收项独立复跑：

- 限额例外：规范 §1 条文在（`docs/language-spec.md:234-241`），D-105 accepted；白名单恰为
  `EmitInvariant` / `ExprBinding` / `ExprTraitInst` / `ExprTry` 4 对
  （`tools/gates/trait_name_check.py:48`）；4 个 trait 各 1 impl、均内联 `.type.ct`、
  无同名 `.trait.ct`；门禁实测交集仅这 4 对。
- 门禁/自测：`python3 tools/gates/trait_name_check.py --selftest` → 8/8 夹具 OK
  （D-105 落地记 6 夹具，D-107 补 new/stale Ops 两例）；`bash tools/check.sh trait-names`
  实跑 `trait-name: OK (… 4 whitelisted D-105 pair(s); Ops traits = 160, baseline = 160)`；
  `bash test/gates/sh219_trait_names_wiring.sh` → OK（13j `selfhost/check-all.sh:207`
  接线、非 `|| true`、删接线负例）。
- 归档：`battle/sh219-trait-names/closed.md` 在；`bash tools/battle.sh check sh219-trait-names`
  → PASS（0 errors，6 条 claim 裸文件名锚点 warning）；无未结轮次、无 TODO 占位。
- 未完成项核验：本卡验收范围内无遗留；D-37 折叠与窗口对齐是 D-105 的失效触发/后续
  （SH-209/D-107），不属本卡硬缺口；SH-218/SH-220 仍独立、未因本卡关闭。

结论：D-105 限额例外、门禁/白名单/selftest、battle 归档均满足，无硬缺口；置
`status: verified`。
