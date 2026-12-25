---
id: sh219-trait-names
head: 8ce39c4a0
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh219-trait-names —— 4 个双栖 trait/type 名字如何处置

## 争点

SH-219：`EmitInvariant` / `ExprBinding` / `ExprTraitInst` / `ExprTry` 这 4 个名字
**同时是 trait 名与 struct 类型名**。它们都只有 1 个实现，但都是因为宿主类型的方法帽
（`EmitOps` / `ExprOps` 等已到 `MAX_METHODS`）而保留的小 trait；trait 声明在
`EmitterCore.type.ct` / `ExprCore.type.ct`，同名的 struct 类型在各自的
`EmitInvariant.type.ct` / `ExprBinding.type.ct` / `ExprTraitInst.type.ct` /
`ExprTry.type.ct`。LANG-73 迁移已结束（这些 trait 未拆到 `.trait.ct`），冲突仍在。

三个方案：

- **A（DEV）**：**把 4 个 trait 改成不撞名的“角色名词”**（不用 `Ops` / `Core` / `Aux`
  / `Mgr` 后缀，按 SH-220 判据三），数据类型/单元名/导入不动；trait 的名字变化会进
  生成 C 的符号名，需 seed 重签，行为不变。
- **B（ARCH）**：**保留双栖名字并把它登记为命名锚定的显式例外**（因为它们是方法帽
  拆出的小 trait、没有独立 `.trait.ct` 文件，故不会与 `Foo.type.ct` 同基名并存）；
  不动代码，只在规范 §1 / SH-219 卡上写清例外。

- **C（D-37/D-39 既定路线）**：本窗口**不改名字、不写例外**；按 D-37「单实现接缝 trait
  折叠为固有 impl」批次（D-64 后 SH-209 窗 01-19～23；D-41 顺序：DiagnosticSink/
  PkgFetcher 晋升先行、折叠在后）处理——trait 折叠消失后双栖冲突自然消失。本卡转为
  等待/关联 SH-209，不再单独动 4 个名字。

（若 B 成立，SH-218 的“拆 trait 成环”与 SH-220 的大规模 `Ops` 改名仍是后续独立决定。）

## 背景与触发

- 触发：B-5（用户要求遇不确定即 battle）。
- 当前 HEAD：`8ce39c4a0`。
- 相关 Issue/CR：SH-219（命名锚定与同基名互斥冲突）、SH-220（`XxxOps` 命名）、
  D-39（trait 随第二实现诞生）、`docs/language-spec.md` §1 类型文件家族。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 4 个 trait 的“单实现/方法帽而存在”事实成立且被复核 | `grep -n "impl <Trait> for" selfhost/ct-ast/**/*.ct` 每个恰 1 处；`type_cap_report.py --json` 中宿主 `EmitOps`/`ExprOps` 等计数 |
| J-2 | 选定的处置不改公共类型/单元名（若改须量化 churn） | `git grep -l` 逐个 4 个类型名的导入文件数；trait 名改动点 `grep` 计数 |
| J-3 | 若 A：新名不得与既有 trait/type 冲突，且不用 `Ops`/`Core`/`Aux`/`Mgr` 后缀 | 对候选名 `grep -rn "trait <name>\\|struct <name>"` 结果为空；命名判据逐条列出 |
| J-4 | 若 A：行为不变、seed 可重签并过 `check-seed`；改动清单可机械核对 | seed 重签两轮逐字节；`check-all`；4 个 trait 的声明/impl/`use` 行 diff 清单 |
| J-5 | 若 B：例外写得可机械核对（规范有明确定义、卡面记录、不会与 LANG-73 规则冲突） | 规范 §1 文本 diff；SH-219 卡处置段；`grep` 证明 4 个 trait 均无独立 `.trait.ct` |
| J-6 | 若 C：D-37 折叠确实覆盖这 4 个单实现 trait，且本窗口不误触其名字/文件，冲突可在折叠后消失 | `grep "impl <Trait> for"` 每名 1 处；D-37/D-39/D-64 行文；`SH-209` 窗与 `SH-219` 卡「后续」段 |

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
