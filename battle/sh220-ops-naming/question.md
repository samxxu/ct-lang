---
id: sh220-ops-naming
head: 4f165b931
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh220-ops-naming —— 160 个 `XxxOps` trait 现在改名，还是等 D-37 折叠

## 争点

SH-220（USER 2026-12-17，battle `trait-naming-oo` Q1/Q2）：`XxxOps` 不表达特征，
应改成角色名词，最终名单由 ARCH 出表。当前实测（HEAD `4f165b931`，`selfhost/ct-ast`）：
`pub trait` 共 **181** 个，其中 **160** 个以 `Ops` 结尾；160 个里 **159** 个恰有
1 个 impl，唯一多实现的是 `FieldRowOps`（`StructDef`/`StructTmpl`，2 impl）；
`FieldRowOps` 是 `.trait.ct`，其余 `Ops` trait 内联在 `.type.ct`。

D-39：「trait 随第二实现诞生」——单实现 trait 应为固有 impl；D-37 的单实现接缝
trait 折叠批次（约 180 个）会删除这 159 个单实现 `Ops` trait；D-41 要求
`DiagnosticSink`/`PkgFetcher` 晋升先行、折叠在后。窗口文本有冲突：D-64 把
SH-209 提前到 01-19～23；D-37 设计窗 01-27～02-06；D-41 晋升窗 01-22～28；
SH-220 卡写「LANG-73 收口（03-06）之后独立开批；或仅在段 0」；master-schedule
当前审计窗（12-23～01-16）却把 SH-220 列入 trait 三连。`trait 名 ∩ 类型名 = ∅`
门禁已按 D-105/13j 落地（4 对限时白名单）；`Ops` 后缀本身的检查尚未落。

三个方案：
- **A**：现在按 ARCH 最终名单改 160 个 `Ops` trait；多数改名对象很快会被 D-37 折叠删除。
- **B**：本窗口只保留已落的 `trait∩type` 门禁；**等 D-37 折叠落地后，再对存活的
  多实现 trait（当前仅 `FieldRowOps`）出角色名并改名**；改写 SH-220 验收/窗口/触发。
- **C**：关闭 SH-220 为「已由 D-37 折叠 + D-105 门禁取代」，仅保留存活多实现 trait
  的触发器；若 D-37 后仍有 `Ops` 多实现 trait 再开新卡。

## 背景与触发

- 触发：B-5（用户要求遇不确定即 battle）。
- 当前 HEAD：`4f165b931`。
- 相关 Issue/CR：SH-220、SH-219、SH-209、D-37 / D-39 / D-41 / D-64、
  battle `trait-naming-oo` / `sh219-trait-names`、D-105、13j 门禁。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | 当前 `Ops` trait 数量/实现分布与 D-37 折叠范围核实 | `grep` 统计 `pub trait`/`.*Ops$`；`impl X for` 计数；`FieldRowOps` 2 impl；D-37 行文 |
| J-2 | 若 A：成本（文件/行/seed/测试）与是否与 D-37/D-39 冲突 | 改名点与生成 C 符号量；seed 重签；D-37 折叠将再删这些 trait |
| J-3 | 若 B/C：现存保护（13j `trait∩type` 门禁、D-105 白名单）是否保留、还缺什么（Ops 后缀检查/存活多实现 trait 的命名） | 13j 实跑；卡面验收/窗口/触发 diff |
| J-4 | 若 B/C：D-37 折叠后存活多实现 trait 的命名路径与 owner；是否需要新增/保留夹具或门禁 | D-39/D-41 行文；`FieldRowOps` 状态；未来触发器 |
| J-5 | SH-220 的状态与窗口冲突如何处理（卡窗/审计窗/SH-209/D-37 窗） | 卡面 `window` 与 master-schedule 行 diff；关闭/等待路径 |
| J-6 | 三个方案与 USER 2026-12-17 命名原则（`Ops` 禁用、角色名）一致 | battle `trait-naming-oo` 判词；D-59/trait 命名规范 §5 |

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
