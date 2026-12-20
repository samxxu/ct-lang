# 段 1 迁移就绪核对（02-09 起）

> 中文 · 依 D-36 段划分 + D-38 段 0 已完成

## 0 结论

**段 1 的可机械改名集合为 11 个单元**；`cli/Driver` 与 `diag/Diag` 含 Q1 签收的 callback/ffi 顶层函数，按 battle `lang73-segment1-free-functions` 保留 `.h.ct`，不纳入本段（留待 M1/B6）。
（`Symbols` 的拆分已在段 0 完成并示范。）段 0 三项已落地，前置齐备。

## 1 段 1 清单

`lex` / `diag` / `ast` / `symbols` / `cli` 中 **11 个**可迁 `.h.ct`；`cli/Driver` 与 `diag/Diag` 保留 `.h.ct`（见下）。

| 单元 | 基名 = 主类型 | 备注 |
| --- | --- | --- |
| `ast/Arena` `ast/CallTemps` `ast/NodeRef` `ast/StrPool` | ✅ | 4 个 |
| `cli/Driver` `cli/SourceScan` | ✅ | 2 个 |
| `diag/Diag` `diag/DiagRegistry` | ✅ | 2 个 |
| `lex/Lexer` `lex/TokenStream` | ✅ | 2 个 |
| `symbols/Limits` `symbols/SymbolsTypeText` | ✅ | `Limits` 是 0 字段占位结构 |
| `symbols/Symbols` | ✅（同名 2 处） | **唯一需拆分的曾在这里，已在段 0 拆出 `FieldRow.trait.ct` / `Field.type.ct`** |

**11/11 待迁基名与主类型同名**，按规范 §1 改名 `.type.ct` 后不违反命名锚定；`Driver`/`Diag` 不迁。

## 2 迁移工具

[`tools/lang73_migrate.sh`](../../tools/lang73_migrate.sh)：`git mv` 原子改名，不残留旧名。

```sh
$ sh tools/lang73_migrate.sh --dry-run selfhost/ct-ast/ast
would rename selfhost/ct-ast/ast/Arena.type.ct -> Arena.type.ct
would rename selfhost/ct-ast/ast/CallTemps.type.ct -> CallTemps.type.ct
would rename selfhost/ct-ast/ast/NodeRef.type.ct -> NodeRef.type.ct
would rename selfhost/ct-ast/ast/StrPool.type.ct -> StrPool.type.ct
lang73-migrate: 4 unit(s) planned (dry run, nothing changed)
```

**拒绝路径**（负例）：目标 `.type.ct` 已存在即中止，退出码 1：

```console
$ sh tools/lang73_migrate.sh .temp/mg/ast
REFUSE .../Foo.h.ct: .../Foo.type.ct already exists (same-base exclusion)
exit=1
```

## 3 段 0 已完成的三项（前置）

| 项 | 状态 |
| --- | --- |
| loader 双扩展名 | ✅ 实测**本来就通**——不同基名天然不冲突，不需要改 loader |
| 1a 白名单收紧（一文件一 trait） | ✅ 编译器硬错 + 门禁 N6（两路径红）/ P5（不误伤） |
| `FieldRow.trait.ct` 示范迁移 | ✅ 含破环（`Field` 独立）、两轮自举不动点、`check-seed` 绿 |

## 4 段 1 的预计改动

- **11 个 `git mv`**（一个提交内完成，D-36「原子改名」）；`Driver`/`Diag` 保留 `.h.ct`；
- 每个改名的单元，**引用它的 import 不需要改**——import 写的是逻辑名
  （`import symbols::Lexer;`），与扩展名无关（P1/P2 夹具已证）；
- `Field` 移出带来的 5 处补 import **已在段 0 做完**，段 1 不重复。

**预计无额外风险**：段 1 的单元没有跨单元类型引用变化，只是文件名变。

## 5 收口判据（D-36 每段）

改名 → `check-all` + seed 自举绿 → PATCH。

| # | 判据 | 命令 |
| --- | --- | --- |
| 1 | 段 1 无 `.h.ct` 残留 | `python3 tools/gates/lang73_census.py --progress` |
| 2 | 双扩展名门禁绿 | `bash test/gates/lang73_file_types.sh <ct>` |
| 3 | 种子一致 | `bash selfhost/check-seed.sh` |
| 4 | 治理门禁 | `tools/check.sh g0 g1 g6 g8` |

## 6 未覆盖

- **未实跑段 1 的 13 个改名**——本文件是开工前核对，不是完工记录；
- 未评估改名后编译时间变化（预计无影响，未测）；
- `check-all` 全量耗时未测。

- 核对：DEV（2026-12-17，段 0 完成后）


## 施工前修订（2026-12-20）

段 1 的实际施工预检发现两个前置缺口，原“13 个可机械改名”结论需要修订：

1. **门禁扫描**：`tools/p85_inventory.py` 原先只收 `.h.ct`/`.m.ct`；段 1 改名后 `g1` 的 `type_level_check` 报 24 条“behaviour type has no methods”。本修订已让 inventory 识别 `.type.ct`/`.trait.ct`（含 import 解析与产物基名）。
2. **顶层函数**：`cli/Driver.h.ct` 的 3 个顶层函数（`drv_lir_body`、`ct_driver_bind`、`ct_driver_run`）与 `diag/Diag.h.ct` 的 `diag_loc` 按 Q1/battle `lang73-segment1-free-functions` 保留 `.h.ct`，不纳入本段。

因此段 1 开工集合为 11 个；Driver/Diag 的 callback/ffi 方法化留待 M1/B6 或后续明确决策。

## 段 1 施工记录（2026-12-20）

按 battle `lang73-segment1-free-functions` 采 B，11 个无顶层函数单元已从 `.h.ct` 原子改名为 `.type.ct`：`ast/Arena`、`ast/CallTemps`、`ast/NodeRef`、`ast/StrPool`、`cli/SourceScan`、`diag/DiagRegistry`、`lex/Lexer`、`lex/TokenStream`、`symbols/Limits`、`symbols/Symbols`、`symbols/SymbolsTypeText`。`cli/Driver` 与 `diag/Diag` 按 Q1/battle 保留 `.h.ct`。

验证：`check-seed` 两轮逐字节、`check-docs`、`g1`、`p85_m0` 及 `selfhost/check-all.sh` 16 硬门禁全绿；census 由 128 降至 117；seed 已按新路径重签；测试/工具/基线中的旧路径同步更新。
