# SH-130 · 单文件 `--emit-c` 的用户代码定位、回溯与确定性

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（tool/driver、backend/emit） |
| 定性 | 产物结构与可读性；不改语言语义与运行时行为 |
| 严重度 | **High（P1）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-1/CQ-13/CQ-15；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.13** |
| 负责人 | DEV（driver/emit）；REV（可读性复核）；VERIFY（确定性） |
| 依据 | `--emit-c` greeter 1,381 行，`main` 在 1,371 行（约 3% 用户代码）；单文件 `#line` 0 处；默认 build 主 TU 84 行 |
| 关联 | [SH-131](sh131-codegen-portability-symbols.md)、[SH-132](sh132-emitter-cleanup.md)、[TEST-30](../testing/test30-codegen-quality-gates.md)、[SH-127](sh127-full-review-giant-functions-lir-mirror.md) |

## 1 范围

1. **用户代码定位（CQ-1）**：单文件 `--emit-c` 把运行时前奏移到文件尾，或提供 `--emit-c=user-only`（只发用户 TU，运行时另行链接）；二选一由用户定（评估 §5.1）。
2. **回溯（CQ-13）**：单文件模式为每个生成函数补 `#line` 或 `/* file.ct:NN */`，与默认 build 的 `#line` 语义一致。
3. **确定性（CQ-15）**：生成物不写绝对路径；两次 `--emit-c` 到不同目录，路径归一后逐字节一致。
4. 不改运行时实现、外部 ABI、诊断码与 `.ct` 语法。

## 2 处置

- 先接入 [TEST-30](../testing/test30-codegen-quality-gates.md) 的 G3/G4，用基线证明改动单调。
- 前奏位置只在单文件模式生效；默认 `ct build` 的每单元 `.c`/`.h` 结构不动。
- `#line` 补齐需保证既有 golden 与 `check-goldens-ast` 不因行号变化误红；golden 更新须单列。

## 3 验收判据

- 单文件 greeter：用户代码（含 `main`）出现在前 100 行内，或运行时段后置后 `wc -l` 前 100 行无运行时类型定义。
- 单文件每个用户函数有可回溯标记；`#line` 或 `/* file.ct:NN */` 数量与用户函数数一致。
- 同输入两次 `--emit-c` 到不同目录，路径归一后 `cmp` 一致。
- `check-all` 绿；`check-goldens-ast` 与既有 golden 差异经 REV 逐条签收。

## 4 风险与依赖

- 依赖 `v1.2.12` 的门禁基线；否则无法证明“用户代码前置”没有引入回归。
- 运行时段后置会改变单文件产物布局，需确认 C 宿主包含顺序与静态初始化顺序不变。
