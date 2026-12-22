# SH-160 · p85 扫描器盲区与 `.shim`/非 main `.ct` 漏扫

| 项 | 值 |
| --- | --- |
| 模块 | tools / gates |
| 严重度 | **High** |
| 状态 | **verified** |
> **状态更新（2026-12-22 planning 线径行，账实核查）**：验收项逐条对应提交 d102df8df、16c13746f、0f382d1ba；REV 复核窗签收挂账。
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

## 处置（DEV，2026-12-20）

- `p85_inventory.scan` 纳入 `selfhost/ct-ast` 下全部 `.ct`（含非 main 的 Shadow 类文件；main 不重复）；函数头解析支持泛型 `<T>` 与 `Vec<int>`/`Result<...>` 返回类型；函数指针参数识别已在 SH-224 前置修复保留。
- `.shim.h`/`.shim.c` 内的函数定义由 `p85_inventory.shim_function_defs` 显式扫描，`free_fn_check` 与 `type_level_check` 均报告为越界；`free_fn_check --write-baseline` 遇到 shim 定义拒绝写 baseline。
- 新增 `.ct` 扫描后补标 `Intern.h.ct` 的 `ct_intern_grow`/`ct_intern_put`（`ct-free: pure`）。
- 红证：`test/ast/sh160_scanner_blind_spots.sh`（`baseline: 4c400bb0f`；泛型/Vec/额外 .ct/.shim 漏检）。
- 绿灯：该探针通过；`free_fn_check --selftest` 9 负例/2 正例、`type_level_check --selftest` 16 夹具通过；`g1` 通过。

### 卡死修复（2026-12-20）

把 `ct_intern_grow`/`ct_intern_put` 方法化后，`put` 内 `grow` 的 `Result` 载荷误读成 `gr.ok`（0/1），`cap` 退化为 0/1，线性探测死循环；采样定位在 `InternNs_put`。改为读 `gr.value`（mask size）后 seed 两轮逐字节通过。
