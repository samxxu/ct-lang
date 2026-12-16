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
