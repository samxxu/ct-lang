# SH-160 · p85 扫描器盲区与 `.shim`/非 main `.ct` 漏扫

| 项 | 值 |
| --- | --- |
| 模块 | tools / gates |
| 严重度 | **High** |
| 状态 | **open** |
| 锚点 | `v1.7.0`，2026-12-11 |
| 窗口 | GATE-SEC 01-17～21（2026-12-16 D-19/D-24 同步；起点微调待 REV 裁决 5，dispatch §2） |
| 来源 | [门禁审计](../../docs/reviews/2026-12-11-antigravity-gate-audit-evaluation.md) S-6 |

## 现象

`p85_inventory`/`type_level_check` 的函数扫描盲区：

- `__attribute__`；
- 函数指针参数；
- 泛型函数；
- `Vec<int>` 返回；
- `.shim.h/.shim.c`；
- 非 `main.ct` 的 `.ct`。

结果：同数替换、藏函数、跨模块可过。

## 修复

- 用编译器 `--emit-model` 的 AST 作为 gate 事实源；
- 或补全扫描器并显式扫描/禁止 `.shim`/额外 `.ct`；
- type-level 检查所有参数、typedef、by-value；
- 去掉 `row`/`.m.ct` 的过宽豁免。

## 验收

- 5 种语法形式全部被检出；
- `.shim.h`/`Shadow.ct` 负例红；
- 正常代码不误报；
- `free_fn_check`/`type_level_check` selftest 更新。
