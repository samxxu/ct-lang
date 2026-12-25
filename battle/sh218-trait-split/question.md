---
id: sh218-trait-split
head: 7cac64fe8
trigger: B-5
proposer: DEV
opposition: ARCH
judge: EDITOR
forbidden: selfhost/**, lib/**, bootstrap/**, test/**
---

# battle/sh218-trait-split —— LANG-73 完成后，拆 trait 的循环 import 还要不要处理

## 争点

SH-218（2026-12-17）记录：把 trait 移到独立 `.trait.ct` 时，trait 签名引用宿主类型会
形成双向 import（`PkgStore` ↔ `PkgStoreTraits`）；当时只做了 `Field`/`FieldRow` 的
破环实验。卡面验收写「15 个拆分件中至少一例（PkgStore）能完整拆开并通过两轮自举 +
`check-seed`；现有 128 单元行为不变；`ct build` 对循环 import 仍报错」。

此后发生：LANG-73 迁移已收（104/128 `.type.ct`、24 `.h.ct` 按 Q1 保留）；D-39 规定
**单实现 trait 留在宿主 `.type.ct`**、只有第二实现真实出现才晋升 `.trait.ct`；
全仓唯一多实现 trait `FieldRowOps` 已采用「把被引用的 `Field` 类型提到
`symbols/Field.type.ct`」的破环方案，并有 2 个 impl（`StructDef`/`StructTmpl`）；
`PkgStore` 的两个 trait 都是单实现、内联在 `PkgStore.type.ct`；一文件一 trait 的
白名单限制现在已在编译器生效（两个 trait 的 `.trait.ct` 被拒）。

三个方案：
- **A**：仍按旧验收实施一次完整包级 trait 拆分（PkgStore 等）并验证循环 import。
- **B**：关闭 SH-218 为「已由 LANG-73 形态解决」：FieldRowOps/Field 的破环已落、
  单实现 trait 按 D-39 内联、PkgStore 不再拆；保留循环 import 的硬错与一文件一 trait
  的门禁；把旧验收「PkgStore 完整拆分」改写为已落事实 + 未来触发条件。
- **C**：不关闭，改为「等第二实现出现/新建多实现 trait 时再按 Field 模式处理」，
  写明触发与 owner，并保留/新增一个未来可复用的破环夹具或文档。

## 背景与触发

- 触发：B-5（用户要求遇不确定即 battle）。
- 当前 HEAD：`7cac64fe8`。
- 相关 Issue/CR：SH-218、SH-219、SH-220、LANG-73、D-37 / D-39 / D-41 / D-64、
  battle `fieldrow-trait-basename` / `lang73-trait-per-type`。

## 逐条判据（J-1…）

| ID | 判据 | 通过方式 |
| --- | --- | --- |
| J-1 | FieldRowOps/Field 破环方案确已落并自举 | `ls selfhost/ct-ast/symbols/Field*.ct`；`grep -c "impl FieldRowOps for" selfhost/ct-ast/symbols/Symbols.type.ct` = 2；`bash selfhost/check-seed.sh` 两轮逐字节 |
| J-2 | PkgStore 及其他单实现 trait 按 D-39 内联，不再需要拆分 | `grep -n "pub trait\|impl .* for" selfhost/ct-ast/pkg/PkgStore.type.ct`；全仓 `.trait.ct` 数量与 impl 计数；D-39 行文 |
| J-3 | 「一文件一 trait」与循环 import 硬错都仍在 | 两 trait 的 `.trait.ct` 构建应失败；最小互 import 夹具应报 `circular import` |
| J-4 | 选 B/C 后不丢失未来多实现 trait 的破环保护 | 检查现有 `.trait.ct` 的唯一用例 FieldRow + 文档；是否需新增/保留夹具 |
| J-5 | 旧验收口径（PkgStore 完整拆分 / 15 拆分件）如何处理，卡状态走哪条 | 卡面验收段 diff；关闭/等待的 owner、触发、复核路径 |
| J-6 | 若 A：剩余成本与是否违背 D-39/D-37 | 拆 PkgStore trait 的文件/行数、seed/测试影响、与单实现内联原则的冲突 |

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
