# LANG-65 · `$` 标识符与 `__attribute__` 的可移植性口径

| 项 | 值 |
| --- | --- |
| 模块 | codegen / portability |
| 严重度 | P2 |
| 状态 | **open** |
| 窗口 | **02-06（正式）**（2026-12-16 D-19/D-24 窗口同步：旧 F5"12-18～24"作废——1 月已批准窗口径中 LANG-65 定于 02-06，见 master-schedule §5.2） |
| 锚点 | `v1.7.0`，2026-12-11 |
| 来源 | [Antigravity 源码审计](../../docs/reviews/2026-12-11-antigravity-source-audit-evaluation.md) A-3 |

## 现象

- keyed/overload 方法生成 `ct_Grid_Table_get$int` 一类标识符；
- `$` 不是标准 C 标识符；
- 生成 C 使用 `__attribute__((unused))`。

选定的 4 个样例在 `-Wpedantic` 下 0 警告，不代表全量可移植。

## 目标

- 明确支持的 C 方言：
  - 严格 C99？
  - GCC/Clang 扩展？
- 若声称 C99，则 `$`/`__attribute__` 必须消除或文档降级；
- 若接受扩展，则 README/质量门禁明确写“GCC/Clang extension”。

## 验收

- 生成 C 方言声明；
- `$` 用例的正/负例；
- `-pedantic-errors` 结果记录；
- 不改变 ABI/行为。

## 处置（DEV，2026-12-22）

- 复现：重载方法生成 `ct_Grid_get$char_2a`，严格 C99 下 `-pedantic-errors` 直接报错（`'$' in identifier`）。
- 修复：4 处重载后缀拼装（`emit/EmitWriters.h.ct`、`semantics/TraitSlot.type.ct`、`tir/TBuilder.type.ct`、`grammar/ExprSubscript.type.ct`）由 `"$"` 改为 `"__"`，生成标识符全部落在标准 C 标识符字符集内。
- 方言口径：生成 C 的**标识符**现在符合 ISO C99；`__attribute__` 仍是 GCC/Clang 扩展（README 已声明编译器支持范围），不在本次范围。
- 红证：`test/ast/lang65_dollar_identifiers.sh`（`baseline: ef31139f2`；`$` 标识符 + `-pedantic-errors` 失败）。
- 绿灯：夹具 3/3；`p52_index`/`i2_index` 断言同步为 `__` 拼写并全绿；corpus 重签；`check-seed` 两轮逐字节；`g1`、p88；`check-all` 16 硬门禁通过。
- 前置：门禁修正 battle `lang65-audit-diff`（H5 diff 按语句标识判定，`39996525f`）——否则同位置常量替换会被误判为新增 goto。
