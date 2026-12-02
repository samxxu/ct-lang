# SH-130 · 单文件 `--emit-c` 的用户代码定位、回溯与确定性

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（tool/driver、backend/emit） |
| 定性 | 产物结构与可读性；不改语言语义与运行时行为 |
| 严重度 | **High（P1）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-1/CQ-13/CQ-15；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **open** |
| 窗口 | **v1.2.6**（代码生成批） |
| 负责人 | DEV（driver/emit）；REV（可读性复核）；VERIFY（确定性） |
| 依据 | `--emit-c` greeter 1,381 行，`main` 在 1,371 行（约 3% 用户代码）；单文件 `#line` 0 处；默认 build 主 TU 84 行；CQ-1 口径已由所有者拍板「两步并存」 |
| 关联 | [SH-131](sh131-codegen-portability-symbols.md)、[SH-132](sh132-emitter-cleanup.md)、[TEST-30](../testing/test30-codegen-quality-gates.md)、[SH-127](sh127-full-review-giant-functions-lir-mirror.md) |

## 1 范围

1. **CQ-1 两种形态并存（2026-12-02 所有者拍板）**：
   - **默认 `--emit-c` = C 方案（独立运行时）**：产出用户代码文件 + 独立运行时 `ct_runtime.c` / `ct_runtime.h`；运行时不再内嵌进主文件，主文件只 `#include "ct_runtime.h"`；同一输出目录只保留一份运行时。
   - **`--emit-c=single` = A 方案（单文件）**：保留单文件形态，运行时段后置到文件尾，用户代码在前。
   - 非法取值（如 `--emit-c=bogus`）必须非零退出并打印用法；帮助文本同时列出两种形态。
2. **回溯（CQ-13）**：两种形态都为每个用户函数补 `#line` 或 `/* file.ct:NN */`，与默认 build 的 `#line` 语义一致。
3. **确定性（CQ-15）**：生成物不写绝对路径；同一形态两次输出到不同目录，路径归一后逐字节一致。
4. 不改运行时实现、外部 ABI、诊断码与 `.ct` 语法。

## 2 处置

- 先接入 [TEST-30](../testing/test30-codegen-quality-gates.md) 的 G3/G4，用基线证明改动单调。
- 前奏位置只在单文件模式生效；默认 `ct build` 的每单元 `.c`/`.h` 结构不动。
- `#line` 补齐需保证既有 golden 与 `check-goldens-ast` 不因行号变化误红；golden 更新须单列。

## 3 验收判据

**A. 默认 `--emit-c`（独立运行时）**

- 输出目录含用户 `.c`（及 `.h`，如适用）+ `ct_runtime.c` + `ct_runtime.h`；主文件不定义运行时类型/函数，只 `#include "ct_runtime.h"`。
- `cc <user>.c ct_runtime.c -o app` 可直接构建并运行；缺运行时文件时链接失败而非静默生成巨文件。
- 多 TU 同目录只生成一份运行时，不重复。

**B. `--emit-c=single`（A 方案）**

- 仅一个 `.c`；用户代码（含 `main`）在前 100 行内，运行时段整体位于文件尾。
- 单文件每个用户函数有可回溯标记；`#line` 或 `/* file.ct:NN */` 数量与用户函数数一致。

**C. 开关与回归**

- `--emit-c=single` 被接受；`--emit-c=bogus` 非零退出并打印两种取值；`--help` 同时列出。
- 两形态同输入运行输出逐字节一致；同形态两次输出到不同目录、路径归一后 `cmp` 一致。
- `check-all` 绿；既有 golden 差异经 REV 逐条签收，禁止手写 `.expected.*`。

## 4 用例与 golden 契约

1. **CLI 用例**：在 `examples/tour/17_cli/` 增加 `emit_modes/`，`run.sh` 分别跑默认与 `=single`，断言：
   - 默认：`ls` 得到用户 `.c` + `ct_runtime.c/.h`，`grep -c 'struct String' <user>.c` 为 0；
   - 单文件：只有一个 `.c`，且最后一个用户函数行号小于首个运行时定义行号；
   - 非法取值：退出码非 0 且 stderr 含用法。
2. **golden**：`test/goldens/ast/` 下为两种形态各留一套快照——
   - 默认形态：用户 `.c` + `ct_runtime.c` + `ct_runtime.h`（运行时文件按内容哈希入快照）；
   - `=single`：单 `.c`，并在快照头注释标明“运行时段后置，用户代码在前”。
3. **更新规则**：两套 golden 都必须由编译器生成后人工核对；发射器改动导致 diff 时，REV 逐条签收后才可重生成（沿用 [test/README.md](../../test/README.md) 的 golden 规则）。
4. **tour 适配**：`examples/tour/run.sh` 的 `ct build --emit-c` 链路改为默认多文件形态（cc 命令行加入 `ct_runtime.c`），并保留 `=single` 分支。

## 5 风险与依赖

- 依赖 `v1.2.4` 建立的 G1/G2 门禁基线；否则无法证明“用户代码前置”没有引入回归。
- 运行时段后置会改变单文件产物布局，需确认 C 宿主包含顺序与静态初始化顺序不变。
