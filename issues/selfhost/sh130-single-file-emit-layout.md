# SH-130 · 单文件 `--emit-c` 的用户代码定位、回溯与确定性

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（tool/driver、backend/emit） |
| 定性 | 产物结构与可读性；不改语言语义与运行时行为 |
| 严重度 | **High（P1）** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-1/CQ-13/CQ-15；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **verified** |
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

## 5 处置（DEV，2026-12-03）

`baseline: 84c3c945`（v1.2.5）。先红后绿：`test(emit): SH-130 红` 提交测试与夹具，
实现提交（本批）转绿；两提交均由 DEV 提，红证待 VERIFY 认定。

### 5.1 两形态

- 默认 `ct build --emit-c`：用户 `.c`/`.h` + 一份 `ct_runtime.c`/`ct_runtime.h`；
  用户 TU 只 `#include "ct_runtime.h"`；`cc <user>.c ct_runtime.c` 可直接构建；
  同目录 runtime 只一份，逐 unit 的 `Vec.c`/`String.c` 等不再出现。
- `ct build --emit-c=single`：一个 `.c`；用户代码（含 `main`）在前，运行时段在
  文件尾（`/* ---- ct runtime (lib/core) ---- */` 之后）；每个用户函数带
  `/* file.ct:NN */` 回溯标记。
- `--emit-c=bogus` 非零退出并打印 `multi`/`single` 两种取值；`build --help` 同时列出。
  compile 模式仍只产单文件，接受 `--emit-c[=single]`，`=multi` 明确拒绝。
- `ct build`（不带 `--emit-c`）的每单元 `.c`/`.h` 结构不变。

### 5.2 回溯与确定性

- 两形态的用户函数都补 `/* <source>:<line> */`（用户 unit 的节点范围过滤，运行时段与
  foreign instance 不加标记）；`ct build` 默认形态的 `#line` 语义不变。
- 发射器对 banner / `#line` 使用 `ct_stable_path`：相对路径原样、`lib/core|lib/std`
  归一为库相对路径、其他绝对路径取 cwd 相对或 basename；产物不再写绝对路径。
- 同输入两次输出到不同目录，路径归一后 `cmp` 逐字节一致（`test/ast/sh130_emit_modes.sh`）。

### 5.3 门禁与证据

- 红证（baseline 编译器，独立 `/tmp` 归档构建）：

```console
$ TMPDIR=/tmp/sh130-tmp sh test/ast/sh130_emit_modes.sh /tmp/sh130-tmp/base-ct
FAIL build --help lists both --emit-c shapes: ...
FAIL --emit-c=bogus usage: ctc: unknown option '--emit-c=bogus'
FAIL default product files: Str.c Str.h ... Vec.c Vec.h modes.c
...
sh130-emit-modes: FAIL (5 passed, 21 failed)   # exit 1

$ TMPDIR=/tmp/sh130-tmp bash test/goldens/check-emit-goldens.sh /tmp/sh130-tmp/base-ct
FAIL single: ctc: unknown option '--emit-c=single'
FAIL multi emit.c: output differs ... -#include "ct_runtime.h" +#include "Vec.h"
```

- 绿证（实现后，seed 编译器）：

```console
$ sh test/ast/sh130_emit_modes.sh <ct-ast>
sh130-emit-modes: 22 passed
$ bash test/goldens/check-emit-goldens.sh <ct-ast>
check-emit-goldens: 4/4
$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

- 两形态 golden 由编译器生成：`test/goldens/ast/sh130/multi/{emit.c,ct_runtime.c,
  ct_runtime.h}`、`.../single/emit.c`。
- tour：`examples/tour/17_cli/emit_modes/` + `run.sh` 的 `emit-modes` 模式，覆盖默认、
  `=single`、非法取值三条路径。
- 既有 layer/codegen 夹具按新产物形状更新：`sh113`、`sh120`、`p64`、`sh126`、
  `cap_path`、`intern_pool`、`p88_metrics`。goldens 未手写，均由编译器生成后核对。

## 6 O1 处置（DEV，2026-12-04）

REV 在 v1.2.6 复核发现：方法回溯 `/* file.ct:NN */` 的行号不是方法声明行。
根因 `Parser.h.ct` 的三处 `new_node(N_METHOD)` 均在方法体解析完成后才创建节点，
`new_node` 记录的是当前 token 行（impl 块右花括号）；其中两处还以 `(void)mline`
把方法声明行丢弃。

修复：三处（trait impl / inherent impl / generic impl）创建节点后写
`self->arena->nodes[mnode].line = mline;`。`emit_user_marker` 读取该字段，
free function / `main` 的节点行号路径不变。

红证：`18c61b240 test(emit): SH-130 O1 红`（baseline `e3ac81c16`；原引
`15d9bb3c4` 是合入前 `issue/v126fix` 链的 sha，tree 相同、不是 HEAD 祖先，
按 REV §7.1 改为本分支实际提交）：

```console
$ sh test/ast/sh130_emit_modes.sh <seed-ct>
FAIL method trace lines: want 6,20,30,35,39, got 9,23,33,35,39,
sh130-emit-modes: FAIL (23 passed, 1 failed)   # exit 1
```

夹具覆盖 `impl Pt { int get() }`、`impl Shape for Sq { int area() }`、
`impl<T> Gen<T> { T getg() }`、free `helper` 与 `main`，断言 marker 行号集合
精确相等且每个用户函数恰好一个 marker。

绿证（`c22ccc0ce fix(parse): SH-130 O1 方法回溯行号取声明行`；原引 `3ebb54131` 同理）：

```console
$ sh test/ast/sh130_emit_modes.sh <ct-ast>
ok   method/free/main trace markers carry the declaration line
ok   method fixture marks every user function once (5)
sh130-emit-modes: 24 passed
$ bash selfhost/check-seed.sh
check-seed: OK (95 .c + 97 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

seed 由修复后编译器两阶段重生成；goldens（25/25 + emit 4/4）、
check-ast（1835 passed, 0 failed）、warnings（710 ok）均绿。版本保持 1.2.5。


## 7 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 状态 | **verified** |
| 复核报告 | [2026-12-04-v126-fix-rev.md](../../docs/reviews/2026-12-04-v126-fix-rev.md)：A1（方法回溯声明行）**通过**、A2（两形态 marker 数）**通过**、A7（`sh130-emit-modes: 24 passed`）**通过**；报告 §7 的两项证据链问题已按建议处置（sha 改为本分支实际提交；O7 纯文档插入见 SH-131 收口节） |
| 交付版本 | `v1.2.6`（`CTC_VERSION` 1.2.6） |
| 复核边界 | 泛型方法 marker 按**发射实例**计数（`Gen<int>` / `Gen<long>` 各一条 + `main`），不是按源级用户函数计数；§3 B 的数量按“发射实例数”解释（REV §8.1）。 |
| 未声称 | 不声称默认 `ct build` 与 `--emit-c` 的 `#line` 语义相同——前者未改，后者用 `/* file.ct:NN */` 标记；两形态运行输出与确定性由夹具与 REV 复核覆盖。 |

```console
$ sh test/ast/sh130_emit_modes.sh .temp/v126/ct-final
sh130-emit-modes: 24 passed
```

