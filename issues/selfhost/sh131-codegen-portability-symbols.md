# SH-131 · 生成 C 的可移植性（GNU 语句表达式、sret 脚手架）与符号卫生

| 项 | 值 |
| --- | --- |
| 模块 | selfhost（backend/emit、backend/lir） |
| 定性 | 生成 C 的可移植性与链接边界；不改语言语义 |
| 严重度 | **High（P1：CQ-5/CQ-6）；P2：CQ-2** |
| 锚点 | `a5c249c9`；[生成 C 质量评审](../../docs/reviews/2026-12-02-generated-c-quality-review.md) CQ-2/CQ-5/CQ-6；[评估](../../docs/reviews/2026-12-02-generated-c-quality-review-assessment.md) |
| 状态 | **verified** |
| 窗口 | **v1.2.6**（代码生成批） |
| 负责人 | DEV（emit）；VERIFY（`-pedantic` + `nm`）；REV（符号清单） |
| 依据 | `long v = ({ ... });` 1 处；`__ct_sret` 18 处；hello world 默认 build 导出 57 个全局 `T` |
| 关联 | [SH-130](sh130-single-file-emit-layout.md)、[SH-132](sh132-emitter-cleanup.md)、[TEST-30](../testing/test30-codegen-quality-gates.md) |

## 1 范围

1. **CQ-5**：把 GNU 语句表达式展开为具名临时变量与普通语句，保证 `cc -std=c99 -pedantic-errors` 可编译。
2. **CQ-2**：sret 返回改为具名局部变量 + 普通 `return`，消除列 0 裸块与 `__ct_sretN` 标识符。
3. **CQ-6（2026-12-02 所有者拍板 C：两者结合）**：
   - 非 `pub` 的函数/数据一律 `static`，包括运行时内部辅助；
   - `pub` API 与运行时导出统一加 `ct_` 前缀（如 `ct_String_release`、`ct_vec_push`）；
   - 目标：全局 `T` 只允许 `main` + 文档化的 `ct_*` 运行时导出白名单 + 用户 `pub` API；内部符号不得出现在全局。
4. **与 CQ-1 的协同（SH-130）**：默认 `--emit-c` 把运行时独立为 `ct_runtime.c/.h`，运行时导出只保留一套 `ct_*` 接口；
   非 `pub` 运行时辅助在 `ct_runtime.c` 内 `static`，用户 TU 只通过头文件消费。`--emit-c=single` 同一套命名规则，只是文件合并。
5. **跨 TU 链接影响**：`static` 后内部符号不再可跨 TU 链接，这是预期边界；现有跨 TU 隐式依赖必须显式改为 `pub` 并进 `ct_runtime.h`，不得靠保留全局符号兜底。
6. **调试可见性**：`-g` 下 `static` 符号仍以本地符号（`nm` 小写 `t`/`d`）保留，可调试；导出统一 `ct_` 前缀便于嵌入方识别与避让。
7. 不改变公开 API 语义、不改运行时行为、不改 ABI 头（除符号可见性与前缀）。

## 2 处置

- 先落 [TEST-30](../testing/test30-codegen-quality-gates.md) G2：记录当前 57 个符号，按“只降不升”推进。
- `static` 化按 TU 收敛；跨 TU 需要共享的运行时入口必须显式 `pub` 并进 `ct_runtime.h`，由 ARCH 确认白名单。
- 命名统一在本卡一次做完；与 SH-130 的运行时拆文件同批验证，避免两套命名并存。
- sret 与语句表达式改动要求 `--emit-c` 业务语义对拍（同输入输出一致），不只比字节。

## 3 验收判据

- 15 个语料 `cc -std=c99 -pedantic-errors -c` 全部通过；GNU 语句表达式 0 处。
- 全语料 `__ct_sret`/`__ct_ret` 0 处；无列 0 裸块。
- `nm -g --defined-only <exe> | awk '$2=="T"{print $3}'` 的结果是 `main` + `ct_*` 运行时白名单 + 用户 `pub` 的子集；
  白名单外的内部符号为 0。
- 内部符号在 `nm <objs>` 中只以本地符号出现（小写 `t`/`d`），不进入全局 `T`。
- `-g` 构建仍可解析本地符号；不得为了压 `nm` 而 strip 调试信息。
- 库产物仅导出 `ct_` 前缀的 `pub` API；同一程序默认多文件与 `=single` 两种形态的运行输出一致。
- 对拍：改动前后同输入的运行输出逐字节一致；`check-all` 绿。

## 4 风险与依赖

- `static` 化可能暴露既有跨 TU 隐式依赖；发现后按“该 `pub` 的补 `pub`”处理，不靠保留全局符号兜底。
- 依赖 v1.2.4 的 G2 baseline；CQ-6 口径已拍板（非 `pub` static + `pub`/运行时 `ct_` 前缀），见评估 §5.2。

## 4 处置（DEV，2026-12-03）

`baseline: 795f14cc`（v1.2.6 工作树）。先红后绿：新增
`test/ast/sh131_portability.sh`，并接入 `selfhost/check-codegen-quality.sh`
（硬跑；`check-all.sh` 的 soft 调用仍只报告）。红证由 baseline 归档构建：

```console
$ git archive 795f14cc | tar -x -C /tmp/sh131-base
$ sh selfhost/seed-ct.sh build /tmp/sh131-base-ct
$ sh test/ast/sh131_portability.sh /tmp/sh131-base-ct
FAIL sret scaffolding greeter
FAIL column-0 block greeter
... (atomic / match_adt c99, 57 个非 ct_ 全局 T, 无本地调试符号)
sh131-portability: 15 passed, 21 failed   # exit 1
```

绿证（实现后，seed 编译的 ct-ast）：

```console
$ sh test/ast/sh131_portability.sh <ct-ast>
sh131-portability: 19 passed, 0 failed
$ bash selfhost/check-codegen-quality.sh <ct-ast>
check-codegen-quality: OK (15 corpus, clang 21.0.0)
```

### 4.1 CQ-2 / CQ-5

- sret / 解析器返回值改用 `__ct_retvalN` 具名局部 + 普通 `return`；删除列 0
  裸块。`case`/`label` 后补空语句，使具名临时声明在 C99 下合法。
- `new` 直接发射构造调用，不再包 GNU 语句表达式。
- `?` 在声明位置展开为普通语句（LIR 与 AST 两条路径）；match 表达式在
  声明/返回位置展开为语句，守卫中的简单 match 降为 C99 三元表达式。
- 15 语料与 `examples/`、`test/cases/` 的生成 C 中 `({` 为 0；
  `__ct_sret` / `__ct_ret` 为 0；列 0 裸块为 0。

### 4.2 C99 可移植性

- `atomic` 对象以 C99 下可编译的 `#define _Atomic(T) T` + `__atomic_*`
  builtin 发射（不引入 `<stdatomic.h>`）。
- `_Static_assert` 改为负数组 typedef；空 payload 的 ADT 不再发射空 union。

### 4.3 CQ-6 符号卫生

- 非 `pub` 生成函数（含 LIR/AST 两条路径与编译器内部 helper）一律
  `static`；`main` 与 `extern` 保持外部链接。
- 生成的函数/方法/ADT 生命周期/生成数据统一 `ct_` 前缀；已带
  `ct_` 或 `__ct_` 的名字不重复加；monomorphised `__ctN` 实例保持静态原名。
- 运行时内部 shim 与导出名冲突处改内部拼写：`ct_str_slice` →
  `ct_str_slice_copy`、`ct_str_compare` → `ct_str_compare_cstr`。
- `ct_runtime.h` 只发布 `pub`/`ct_*` 表面；`Drop` 等跨 TU 入口显式入头。
- `-g` 构建保留内部符号（`nm` 小写 `t`）。

### 4.4 门禁与证据

- `cc -std=c99 -pedantic-errors` 15/15 通过；全语料运行输出逐字节对拍。
- `nm -g --defined-only <exe>` 的全局 `T` 仅为 `main` + `ct_*`
  （Darwin 额外 `__mh_execute_header`）。
- 默认多文件与 `=single` 两种 `--emit-c` 形态运行输出一致。
- `check-ast` / `check-warnings`（710 ok）/ `check-seed`（95 .c + 97 .h，两轮
  fixpoint）/ `check-goldens-ast`（25/25 + emit 4/4）/ 治理 G0/G1/G6/G8/G9 /
  `check-docs` 全绿；golden、`test/probes/p85_corpus_sha.tsv`、
  `test/codegen-baseline.tsv` 与 `bootstrap/` 由新发射器重生成。
- 版本保持 `1.2.5`。

## 5 O2 处置（DEV，2026-12-04）

REV 在 v1.2.6 复核发现：正常特性的 `.format()` 与 owning 实参临时仍发
GNU 语句表达式 `({ ... })`，`cc -std=c99 -pedantic-errors` 失败。涉及
`EmitExpr.h.ct` 的 `emit_format` / `emit_argtemp`（AST 路径）及其
语句头提升（`EmitHoist`）。

修复：新增 `hoist_stmt_scan` 按 post-order 收集一个语句内的
`.format()` / owning 实参临时动作，`emit_hoists` 在语句头逐条发射；
`emit_format_stmts` 展开为 `struct String t = ct_str_alloc(...);` +
逐条 `ct_str_append*`；`emit_argtemp_stmts` 展开为实参临时声明、调用结果
临时、调用后的 release。覆盖声明 / 返回 / 实参三条实际路径；嵌套动作
（format 在 argtemp 实参内、argtemp 在 argtemp 内）按依赖先声明。
条件类表达式（`&&` / `||` / `?:` / 循环条件）不提升，保持原表达式形态，
不改求值次数与语义。接收者位置的 format 提升复用同一套语句。

红证：`05f79be00 test(emit): SH-131 O2 红`（baseline `c22ccc0ce`；原引
`45dd71d5e` / `3ebb54131` 是合入前 `issue/v126fix` 链的 sha，tree 相同、
不是 HEAD 祖先，按 REV §7.1 改为本分支实际提交）：

```console
$ sh test/ast/sh131_portability.sh <seed-ct>
FAIL fmt/argtemp statement expression --ir=off
FAIL fmt/argtemp c99-pedantic --ir=off: ... use of GNU statement expression extension
FAIL fmt/argtemp run --ir=off
FAIL fmt/argtemp statement expression --ir=on
FAIL fmt/argtemp c99-pedantic --ir=on
FAIL fmt/argtemp run --ir=on
sh131-portability: 20 passed, 6 failed   # exit 1
```

绿证（`ff51c9ed6 fix(emit): SH-131 O2 format/owning 实参临时展开为 C99 语句`；原引 `76847bc0f` 同理）：

```console
$ sh test/ast/sh131_portability.sh <ct-ast>
sh131-portability: 26 passed, 0 failed
$ bash selfhost/check-ast.sh
== summary: 1835 passed, 0 failed, 6 skipped ==
$ bash selfhost/check-warnings.sh
check-warnings: 710 ok, 0 failed
$ bash selfhost/check-goldens-ast.sh <ct-ast>
check-goldens-ast: 25/25；check-emit-goldens: 4/4
$ bash selfhost/check-seed.sh
check-seed: OK (two rebuild rounds, hand-edit negative red)
```

夹具同时断言 `--ir=off` / `--ir=on` 逐字节一致；派生基线
`test/modules/p39_lib/baseline.sha` 与 `docs/history/p88_metrics.md`
的 `emitted_after`（124657 -> 124979）随生成 C 更新。版本保持 1.2.5。


## 6 REV 复核与收口（2026-12-04）

| 项 | 值 |
| --- | --- |
| 状态 | **verified** |
| 复核报告 | [2026-12-04-v126-fix-rev.md](../../docs/reviews/2026-12-04-v126-fix-rev.md)：A3 **条件通过**（声明 / `return` / 实参三条直接路径 0 语句表达式）、A4 门禁 `-pedantic-errors` 有条件通过、A5 AST/LIR 逐字节 **通过**、A6 `26/26` **通过**；§3.4 的处置按“文档化边界”（选项 1）落定，不另开后续片 |
| 交付版本 | `v1.2.6`（`CTC_VERSION` 1.2.6） |
| **A3 边界（必须保留）** | `?:` 的值分支、`if` 条件等条件子树整体不提升（保求值次数与语义），其中的 `.format()` 仍发 `({ ... })`；当该条件出现在声明初值 / `return` / 调用实参时，整个语句需要 GNU C，**不满足** `-std=c99 -pedantic-errors`。这是本卡 §5 已声明的“条件类表达式不提升”边界，不是 O2 引入的回归。`&&` / `||` 与 `?:` 分支里的 `format().len()` 还会先被既有“临时对象方法调用只允许在语句/赋值开头”规则拒绝。 |
| 证据链说明 | O2 的两提交不相邻：`05f79be00`（红）与 `ff51c9ed6`（修复）之间插入 `235ae77f5 docs(changelog): O7`（纯文档、只改 `CHANGELOG.md`，与 O2 无代码依赖）。按 §6.6 T-7，红提交不是实现提交的直接父提交；本轮不改写历史，如实登记为证据链偏离（REV §7.2）。O1 的 `18c61b240 → c22ccc0ce` 相邻。 |
| 未覆盖 | 全局初始化器中的 `.format()` 仍为 `({ ... })`（REV §8.3，基线相同，不在 A3 三路径内）；接收者位置 format 临时不释放（REV §8.2，基线相同）。 |
| 未声称 | 不声称“所有 `.format()` 位置均 C99 可移植”；条件位置与全局初始化器为已登记边界。 |

```console
$ sh test/ast/sh131_portability.sh .temp/v126/ct-final
sh131-portability: 26 passed, 0 failed
```


## 7 A3 处置（DEV，2026-12-06）

`baseline: 7a24ded1f`（v1.3.1 工作树）；红提交 `1dfca2b57`（只含
`test/ast/sh131_portability.sh` 的 fmt_cond / argtemp_cond 夹具）。
红证由 baseline 归档 + 冻结 seed 构建：

```console
$ mkdir -p /tmp/sh131a3-base
$ git archive 7a24ded1f | tar -x -C /tmp/sh131a3-base
$ git show 1dfca2b57:test/ast/sh131_portability.sh \
      > /tmp/sh131a3-base/test/ast/sh131_portability.sh
$ ( cd /tmp/sh131a3-base && sh selfhost/seed-ct.sh build /tmp/sh131a3-base/ct )
$ ( cd /tmp/sh131a3-base && sh test/ast/sh131_portability.sh /tmp/sh131a3-base/ct )
FAIL fmt_cond emit --ir=off: ... a method call on a temporary ...
FAIL argtemp_cond statement expression --ir=off
FAIL argtemp_cond c99-pedantic --ir=off: ... use of GNU statement expression extension
FAIL conditional extreme emits a product
sh131-portability: 28 passed, 10 failed   # exit 1
```

### 7.1 处置

- `?:` 值分支、`if` / `while` / `for` 条件、`&&` / `||` 子表达式统一由
  `EmitWriters` 的 A3 lowering 展开：具名 `int` / 值临时 + 普通语句；
  `&&` / `||` 用嵌套 `if` 保留短路，`while` / `for` 条件语句放在循环体
  顶部并保留 `continue` 先走 step 的语义。
- 条件叶仍复用 O2 的 `hoist_scan` / `hoist_stmt_scan` / `emit_hoists`；
  新增 `top=2` 允许条件内的 `format().len()` 物化，但只允许 format 根，
  用户调用结果仍按 E-LOWER-001 拒绝，避免重排用户可见副作用。
- 声明 / 赋值 / return 的节点种类不变（只打 `sflags` bit 128 + `text3`），
  所以 ownership 的 retain / move 决策与改前逐条一致；丢弃值的语句发
  `(void)tmp;`，避免 `-Wunused-value` / `-Wunused-but-set-variable`。
- 无法安全提升的极端形态给固定 `E-LOWER-003`：`do-while` 条件（`continue`
  跳到条件测试）、`for` 初始化 / 步进（step 在 `continue` 后执行）、
  `sizeof` 操作数（不求值）、值临时类型不可推断。新增码已登记
  `docs/diagnostics/codes.md` / `.en.md` / `diag/DiagRegistry.h.ct`。

### 7.2 绿证（实现后 seed 构建）

```console
$ sh selfhost/seed-ct.sh build /tmp/ct-131a3
$ sh test/ast/sh131_portability.sh /tmp/ct-131a3
sh131-portability: 42 passed, 0 failed

$ bash selfhost/check-codegen-quality.sh .temp/bin/ct-seed
check-codegen-quality: OK (15 corpus, clang 21.0.0)

$ bash selfhost/check-seed.sh
check-seed: OK (108 .c + 110 .h, two rebuild rounds byte-identical, hand-edit negative red)
```

夹具覆盖：`?:` 值分支（String format / take 返回值）、`if` / `while` /
`for` 条件、`&&` / `||` 左右子表达式、`.format().len()` 接收者、owning
argtemp、format 套 argtemp、argtemp 套条件、条件套条件。`--ir=off` 与
`--ir=on` 生成 C 逐字节一致；`probe` 行钉住 `&&` / `||` 短路、`?:`
单臂求值与 while / for 每轮重算。268 个 `examples/` + `test/cases/` 语料的
生成 C 与旧发射器逐字节一致，未触发新路径的代码零变化。

### 7.3 版本与边界

- `CTC_VERSION` 保持 `1.3.1`；不改 ABI、不改运行时导出、不手改 seed
  （`bootstrap/` 由 `gen-seed.sh` 以 `CT_BOOTSTRAP_CT=<新 ct>` 重新生成）。
- 未覆盖（与 O2 同一登记口径）：全局初始化器中的 `.format()`；接收者位置
  format 临时不释放（`.format().len()` 仍按 REV §8.2 的既有边界）；
  closure / match / try / opt 内部的 format 条件不进入本 lowering。

## 7 A3 条件表达式关闭（2026-12-06）

- `?:` 值分支、`if`/`while`/`for` 条件、`&&`/`||` 子表达式中的 `.format()`/owning argtemp 已展开为 C99 语句/具名临时；短路与单臂求值保持。
- 不可提升形态（`do-while` 条件、`for` 初始化/步进、`sizeof` 操作数、临时类型不可推断）固定 `E-LOWER-003`，不落 GNU 扩展。
- 红证 `1dfca2b57`（28/10），绿证 `sh131-portability: 42 passed, 0 failed`；268 语料新旧发射 C 逐字节一致。
- 发布：`1.3.2`（patch）。
