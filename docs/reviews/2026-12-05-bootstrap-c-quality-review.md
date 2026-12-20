# bootstrap/ct-ast 生成 C 代码质量评审

| 项 | 值 |
| --- | --- |
| 基线 | `97fc1bc10`（评审执行时 HEAD 发生推进，统计以 bootstrap 树内容为准） |
| 日期 | 2026-12-05 |
| 席位 | REVIEW |
| 对象 | `bootstrap/ct-ast/**/*.c` / `*.h`（Ct v1.3.1 生成） |
| 方案 | [2026-12-05-bootstrap-c-quality-review-plan.md](2026-12-05-bootstrap-c-quality-review-plan.md) |
| 结论 | **有条件接受**：没有复现 P0；发现 **5 个 P1 资源/错误路径问题**、若干 P2 可维护性/可移植性问题。运行质量在最小夹具上正常，但覆盖面不足，不能据此宣称“嵌入式生成质量已证明”。 |


> **2026-12-08 处置**：已复核当前 `1.3.7`，5 个 P1 全部仍存在；逐条证据见 [disposition](2026-12-08-bootstrap-c-quality-disposition.md)。

## 0. 结论摘要

### 0.1 做对了什么

- `bootstrap` 用 `-std=c99 -Wall -Wextra` 干净构建；`ct -ast -v` 正常；
- `check-emit-size` 37 项全过：`hello_lit` / `hello_str` / `trait_vtbl` 的行数、vtable、死符号、行为与确定性；
- ASan/UBSan 编译器可构建；对 `01_greeter`、`53_match_adt`、`hello_str` 与 LANG-33 夹具未报 ASan/UBSan；fuzz 全量 2,964 runs 通过；`check-ast` 全量 **1845 passed, 0 failed, 6 skipped**；
- QEMU Cortex-M3 的 `--freestanding` 样例通过：`nm -u` 为空，镜像 `352` B `.text` / `4` B `.bss`，最大静态栈帧 8 B；
- 最小/代表性样例的对象体积不大：`hello_lit` 74 B、`hello_str` 392 B、`greeter` 720 B、`72_u16` 1,340 B（host `-Os`）。

### 0.2 不能忽略的问题

- **5 个 P1 资源路径**：错误路径漏 `free`、`realloc` 失败后的半更新、错误路径泄漏 `tmpname`；
- **可维护性差**：2,452 个函数中 11 个 >500 行，最大 991 行/348 个分支；生成代码的 `_self`、`(void)`、超长函数名和重复声明使审计成本高；
- **可移植性告警**：94 条严格告警，集中在 `long → int`、`const` 丢弃、非字面量格式串、`int ↔ size_t`；
- **运行质量覆盖不足**：只有最小夹具和少量示例；没有周期、峰值堆、真实板、较大 trait/泛型/ADT 的 `.text`/栈数据；
- **没有 P0 不等于没有 P0 风险**：静态分析有 `use-after-free`/null/UAF 候选，但未构造出可复现路径，按 `unconfirmed` 记录，不冒充结论。

## 1. 规模与方法

| 指标 | 值 |
| --- | ---: |
| C 文件 / 头文件 | 99 / 101（200 个文件） |
| 物理行 | 155,590 |
| 函数（近似解析） | 2,452 |
| 平均函数行数 | 38.5 |
| >100 行函数 | 185 |
| >200 行函数 | 72 |
| >500 行函数 | 11 |
| >100 分支函数 | 34 |
| 最大函数 | `LowerExpr.c:ct_lw_expr_body`：991 行 / 348 分支 |

方法：

- 全量编译：`-Wall -Wextra` 基线；严格告警矩阵：`-Wpedantic -Wshadow -Wconversion -Wcast-qual -Wstrict-prototypes -Wmissing-prototypes -Wformat=2`；
- 全量 `clang --analyze`（99 个 C 文件）；
- 函数行数/分支/参数/分配点统计（临时脚本，仅用于评审）；
- ASan + UBSan 构建 `ct-asan`，跑代表性样例与 LANG-33 夹具；
- `check-emit-size` + host/ARM 对象/镜像测量 + QEMU；
- 人工深读高风险函数：`Driver`、`Parser`、`Symbols`、`EmitHoist`、`ExprTypes`、`Pkg`、`StmtMatch`、`Module` 的分配/错误路径与大型函数。

`cppcheck`、`clang-tidy`、`scan-build` 已补跑；`valgrind`、`perf` 仍不可用。Renode host 模式被 sandbox 的 JIT/user-dir 权限挡住，Podman machine 未启动；QEMU 已通过。

## 2. 静态分析结果

### 2.1 严格告警

严格告警日志 323 行、94 条 `warning:`，主要类别：

| 类别 | 数量 | 说明 |
| --- | ---: | --- |
| `long → int` 精度丢失 | 46 | 64 位宿主上可能截断；多数来自长度/索引 |
| `const char * → char *` | 14 | 丢弃 const；生成代码的只读字面量风险 |
| 非字面量格式串 | 9 | 包装函数转发 `fmt`；需确认调用方是否可控 |
| `int → size_t` | 7 | 负值/符号转换风险 |
| `size_t → int` | 6 | 大文件/长文本路径 |
| 变量 shadow | 6 | 可读性/误读风险 |
| 其他（char/mode_t/语句表达式） | 6 | 可移植性 |

这些不是“94 个 bug”；但至少说明生成代码没有达到“干净 C”的标准，尤其 `long → int` 与 `const` 丢弃需要按路径复核。

### 2.2 `clang --analyze`

99 个文件全部扫描；**26 个文件有告警，共 109 条**：

| checker | 数量 | 初判 |
| --- | ---: | --- |
| `deadcode.DeadStores` | 55 | 多数是生成噪声/可维护性，低危 |
| `unix.Malloc` | 14 | **需要逐条确认，P1 候选** |
| `unix.cstring.NullArg` | 12 | null 字符串参数；部分可能是生成代码的合法空串 |
| `core.NullDereference` | 11 | **需要确认**，部分是分析器路径 |
| `unix.Stream` | 7 | `fread`/EOF/文件位置；错误处理候选 |
| `unix.Errno` | 4 | `fread` 后未检查 errno |
| `core.CallAndMessage` | 4 | 未初始化参数 |
| `core.UndefinedBinaryOperatorResult` | 2 | 未初始化比较 |

### 2.3 `cppcheck`

`cppcheck 2.22.0` 对 99 个 C 文件全量扫描，退出码 0，仅 3 条 warning：

| 位置（cppcheck 报告） | 类别 | 初判 |
| --- | --- | --- |
| `Module.h.ct:3482/3485` | `nullPointerOutOfMemory`（`roots`） | 与 Clang analyzer 的 `roots` 报告一致；需核对 `calloc` 失败后的使用路径 |
| `TypeInitRewrite.h.ct:402` | `identicalInnerCondition` | 冗余条件，P2 可读性/逻辑问题 |

`cppcheck` 没有发现 Clang analyzer 的 5 个 P1 泄漏，说明两个分析器互补而非互相替代；P1 仍以人工代码路径与 Clang analyzer 为准。

### 2.4 `scan-build`

`scan-build`（LLVM 23.1.5）对全部 99 个 C 文件分析完成，报告 **105 bugs**；原始日志 109 条 warning，分类与 `clang --analyze` 完全一致：

```text
55 deadcode.DeadStores
14 unix.Malloc
12 unix.cstring.NullArg
11 core.NullDereference
 7 unix.Stream
 4 unix.Errno
 4 core.CallAndMessage
 2 core.UndefinedBinaryOperatorResult
```

结论：

- `scan-build` 没有发现新的 checker 类别；它确认了 `clang --analyze` 的 109 条结果；
- 105 个 HTML bug report 在 `.temp`，可用 `scan-view <dir>` 查看；
- 仍以人工代码路径确认 P1，不能把 105 条都当缺陷。

### 2.5 `clang-tidy`（选定 6 个大文件）

`clang-tidy 23.1.5` 对 `Driver` / `Parser` / `Symbols` / `Pkg` / `EmitExpr` / `StmtMatch` 运行：

```text
-checks='-*,bugprone-*,clang-analyzer-*,cert-*,performance-*'
```

共 **1,108 条 warning**（行数 11,653，含展开上下文）。不能把 1,108 条都当缺陷；按 checker 聚合：

| 类别 | 数量 | 判断 |
| --- | ---: | --- |
| `cert-err33-c`（忽略返回值） | 694 | 多数是 `fprintf`/`fclose`；部分应检查，作为 P2 设计债 |
| `bugprone-reserved-identifier` + cert-dcl37/51 | 144 | 生成名大量 `__...`；C 标准保留给实现，**P2 可移植性** |
| `bugprone-easily-swappable-parameters` | 94 | 大量 `void *`/`int` 参数；可维护性，不直接是 bug |
| `bugprone-signed-bitwise` | 55 | 有符号位运算，需按表达式复核 |
| `clang-analyzer-deadcode.DeadStores` | 30 | 生成噪声/可维护性 |
| `bugprone-narrowing-conversions` | 17 | 与严格告警的 `long→int` 同源 |
| `clang-analyzer-unix.cstring.NullArg` | 13 | 需确认空串是否合法 |
| `clang-analyzer-security.ArrayBound` | 7 | **P1/P2 候选**：tainted index/数组边界，需定向复核 |
| `clang-analyzer-unix.Malloc` | 5 | 与 P1 泄漏候选交叉 |
| `clang-analyzer-core.CallAndMessage` | 4 | 未初始化参数，需复核 |
| `clang-analyzer-core.NullDereference` | 2 | 需复核 |
| `clang-analyzer-optin.performance.Padding` | 5 | 结构体 padding，可作 P3 |
| `bugprone-branch-clone` | 5 | 重复分支，可作 P2 |

**结论：**

- 选定文件里存在真实的高信号候选（ArrayBound/Malloc/NullArg/NullDeref/CallAndMessage），但当前只覆盖 6 个文件；
- `cert-err33-c` 与 `reserved-identifier` 是系统性的生成模式问题，不应按 1,108 条逐条修，而应作为生成器规范/基线；
- `bugprone-easily-swappable-parameters` 说明生成函数的 `void *self` + 长参数列表对人工审计不友好，支持“大函数/大 trait 需要拆”的结论。

### 2.6 fuzz

`bash test/fuzz/run.sh` 完成：

```text
fuzz: OK (2964 runs, seed 20261102, no crash / timeout / unbounded output)
```

覆盖 2,964 个变异输入；没有崩溃、超时或输出失控。fuzz 只证明这些变异下的鲁棒性，不等价于完整语义正确性。

`check-ast` 全量已完成：**1845 passed, 0 failed, 6 skipped**（详见 §2.7）。

### 2.7 `check-ast` 全量

```text
== summary: 1845 passed, 0 failed, 6 skipped ==
```

- 全量通过；0 failed；
- 6 个 skip 是环境相关（例如 Darwin `PATH_MAX=1024` 的 real-long-path 用例，Linux CI 会跑）；
- 覆盖 LANG-53、SH-126/SH-127、P31/P36、self-hosting 等段落；
- 这不改变 P1 代码路径结论；测试通过证明现有用例未覆盖这些错误路径。

### 2.8 Linux 容器构建（Ubuntu）

在 Ubuntu 24.04 容器内用 `cc -std=c99` 重新构建 bootstrap 时，二进制可生成，但出现与 macOS 不同的 warning：

```text
selfhost/ct-ast/tool/pkg/PkgStore.type.ct:671:13: warning: implicit declaration of function 'lstat'
selfhost/ct-ast/tool/sh/Sh.h.ct:571:11: warning: implicit declaration of function 'lstat'
selfhost/ct-ast/frontend/parse/StmtMatch.h.ct:679:40: warning: '%s' directive output may be truncated
```

对应源码：

- `PkgStore.h.ct:402/445`、`Sh.h.ct:348` 调用 `lstat`，但 `-std=c99` 下 glibc 不暴露声明；需要 `-D_DEFAULT_SOURCE` / `-D_POSIX_C_SOURCE=200809L`，或显式 `-std=gnu99`；
- `StmtMatch.h.ct:988` 的 `char lit[64]` 接收可达 159 字节的 `cview`，`snprintf` 会截断诊断文本；不是越界，但 P2 可诊断性问题。

这说明 **macOS 的 `-Wall -Wextra` 干净不等于 Linux 干净**；Linux 容器构建应作为独立门禁。

## 3. P1 发现（已确认代码路径）

### P1-1 `Driver::load_builtin` 错误返回漏 `insrc`

- 生成：`bootstrap/ct-ast/Driver.c:314-358`
- 源码：`selfhost/ct-ast/tool/driver/Driver.h.ct:191-245`
- 证据：`insrc` 在 `:326` 分配；`find_builtin` 返回 `-2` 时 `:346-347` 直接 `return -2`；`read_file` 失败时 `:354-358` 直接 `return -1`；只有正常路径 `:519-520` 释放。
- 影响：单次失败的内置层加载泄漏一块最多 4 MiB 的源缓冲；CLI 进程退出后由 OS 回收，不会跨进程累积；只有同一进程内重复调用 `load_builtin` 才可能累积。
- 修复归属：`.ct`/emitter；建议 cleanup 标签或所有错误出口统一 `free(insrc)`。

### P1-2 `Parser::ensure_rels` 的二次 `realloc` 失败

- 生成：`bootstrap/ct-ast/Parser.c:545-577`
- 源码：`selfhost/ct-ast/frontend/parse/Parser.h.ct:879` 附近
- 证据：`:564` 更新 `rels` 的 `realloc` 成功后，`:569-571` 第二次 `realloc(rel_line)` 失败直接返回；此时 `grown` 未赋回 `self->rels`，`self->rels` 仍指向被 `realloc` 释放/移动的旧地址。
- 影响：OOM 路径既泄漏 `grown`，又留下悬空 `rels`；后续访问可能崩溃。
- 修复归属：`.ct` 源；两段分配先各自成功，再一次性提交；失败释放 `grown`/保持旧指针。

### P1-3 `Symbols` 的 `vals` / `set` 在普通提前返回时泄漏

- 生成：`bootstrap/ct-ast/Symbols.c:5297-5300`、`:5341-5345`
- 源码：`selfhost/ct-ast/frontend/sym/Symbols.h.ct:3930-3970` 附近
- 证据：`vals = ct_rows_reserve(...)`、`set = calloc(...)` 分配后，`ct_impl_match` 不匹配或 `!set[k]` 时直接 `return 0`，没有释放；`method_bind` 同理。
- 影响：**不是只在 OOM 时**；每次 impl 匹配失败都会泄漏（取决于调用频率），比 P1-2 更容易累积。
- 修复归属：`.ct` 源；所有 `return 0/-1` 前统一释放，或改为 caller 提供临时数组。

### P1-4 `EmitHoist::hoist_scan` 的 `chain` 在 `ct_internf` 失败时泄漏

- 生成：`bootstrap/ct-ast/EmitHoist.c:504-511`
- 源码：`selfhost/ct-ast/backend/emit/EmitHoist.h.ct:431-437`
- 证据：`chain` 已分配；`ensure_hoist_capacity` 失败时 `:505-507` 正确 `free(chain)`；但 `ct_internf` 返回空时 `:509-511` 直接 `fail`，没有 `free(chain)`。
- 影响：OOM 时泄漏；虽只发生在内存紧张，但生成器本应在此路径保持干净。
- 修复归属：`.ct`/emitter；`free(chain)` 后再 `return fail`。

### P1-5 `Pkg::index_refresh` 的 `tmpname` 泄漏

- 生成：`bootstrap/ct-ast/Pkg.c:944-975`
- 源码：`selfhost/ct-ast/tool/pkg/Pkg.h.ct` 的 `pkg_index_refresh`
- 证据：`tmpname` 由 `pkg_pathf` 分配；`fopen` 失败、写入失败、`fflush/fclose` 失败、`rename` 失败与成功路径都没有 `free(tmpname)`。
- 影响：每次 `ct index refresh` 泄漏一个短路径；频率低，P1/P2 边界，按 P1 资源路径记录。
- 修复归属：`.ct` 源；统一 cleanup 释放。

## 4. P2 / unconfirmed

| ID | 位置 | 观察 | 处置 |
| --- | --- | --- | --- |
| P2-1 | `bootstrap/ct-ast/ExprTypes.c:1276-1279`；源码 `ExprTypes.h.ct:968-969` | `lit_coerce` 在 `type == NULL` 时仍执行 `p = type; while (*p...)`；分析器给出 null deref | 若调用方保证非空，加断言/文档；否则 `if (!type || !type[0]) return 0;`。**unconfirmed** |
| P2-2 | `Cache` / `PkgStore` / `Module` 的 `fread` 路径 | 分析器报 EOF/stream indeterminate/errno 未检查；部分读可能被当完整输入 | 复核每个 `fread` 的短读处理；统一“读满或失败” |
| P2-3 | `StmtMatch`、`Module`、`ExprInstantiate` | 分析器报 use-after-free/null deref/uninitialized；当前无法构造最小输入 | 保留 `unconfirmed`，不按 P0 计；需要针对输入 |
| P2-4 | 94 条严格告警 | `long→int`、const 丢弃、格式串、符号转换 | 逐类定 allowlist 或修复；至少禁止新增 |
| P2-5 | 大函数 | 11 个 >500 行，最大 991 行；`LowerExpr` 348 分支 | 见 selfhost 大文件报告；先拆边界，不按行数硬切 |
| P2-6 | `clang-tidy` reserved identifier | 生成代码大量 `__...` 标识符（144 条），C 标准保留给实现 | 统一生成前缀/`#define` 规避；不能只靠关闭 checker |
| P2-7 | `clang-tidy` ArrayBound/Malloc/NullArg | 7/5/13 条高信号候选，未逐条复现 | 下一轮定向跑最小输入；未复现前不升 P0 |
| P2-8 | `PkgStore.h.ct:402/445`、`Sh.h.ct:348` | Linux `-std=c99` 下 `lstat` 隐式声明（glibc 需要 `_DEFAULT_SOURCE`/`_POSIX_C_SOURCE`）；macOS 构建未暴露 | 加特性宏或 `-std=gnu99`；这是构建可移植性债，不应长期留 warning |
| P2-9 | `StmtMatch.h.ct:988` / 生成 `StmtMatch.c:720` | `snprintf(lit, 64, "'%s'", cview)` 可能把 159 字节的视图截断；诊断文本可能不完整 | 用 `msgbuf`/放大缓冲或截断后显式 `…`；不是内存越界，但影响可诊断性 |

## 5. 运行质量

### 5.1 已测数据（host `-Os`）

| 夹具 | 生成 C 行数 | `.text` | `.data` | `.bss` | 最大静态栈帧 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `hello_lit` | 19 | 74 | 0 | 0 | 32 |
| `hello_str` | 116 | 392 | 40 | 0 | 48 |
| `trait_vtbl` | 53 | 54 | 0 | 0 | 32 |
| `01_greeter` | 176 | 720 | 64 | 0 | — |
| `53_match_adt` | 169 | 496 | 40 | 0 | — |
| `70_const_key_fold` | 26 | 59 | 0 | 0 | — |
| `71_iface_subscript` | 52 | 101 | 0 | 0 | — |
| `72_u16_strings` | 307 | 1,340 | 36 | 0 | — |

### 5.2 嵌入式（simulator-only）

| 夹具 | 镜像 `.text` | `.data` | `.bss` | `nm -u` | 运行 |
| --- | ---: | ---: | ---: | --- | --- |
| QEMU Cortex-M3 | 352 | 0 | 4 | 空 | **OK** |
| Renode Cortex-M4 | 1,212 | 0 | 8 | 空 | 链接 OK；运行按脚本 skip（known-slow） |

QEMU 最大静态栈帧 8 B（`prog.ct`/`main` 等）；Renode 同样 8 B。两者都只覆盖最小状态机，不代表真实业务栈/周期。

### 5.3 编译器自身

- `ct-base` 二进制：`.text 1,851,392` B、`.data 262,144` B；
- 编译 `72_u16_strings`：峰值 RSS 约 **26.4 MB**；
- 没有做逐版本吞吐/分配基准；不能据此说“编译器性能好/坏”，只能说当前样例可接受。

### 5.4 判断

- **最小夹具没有出现“为一个目标拉入整套 runtime”的灾难性膨胀**：`hello_lit` 74 B、`hello_str` 392 B，说明 DCE/裁剪在最小路径有效；
- **但不能外推到真实项目**：当前覆盖只有 3 个 size 夹具 + 5 个示例；没有大 trait/泛型/ADT/错误路径/`Vec`/`Map`/`net` 的 `.text` 与栈/周期数据；
- **运行质量结论：证据不足**，只能给“最小样例可接受”，不能给“嵌入式整体可接受”。下一批必须加对象/栈/周期预算，而不是继续只数行数。

## 6. 可维护性与 OO/生成模式

- 2,452 个函数、平均 38.5 行，但尾部很长：185 >100 行、72 >200、11 >500；
- 最大函数 `ct_lw_expr_body` 991 行/348 分支；`tc_maybe_box` 723 行/287 分支；
- 生成代码函数名可达上百字符，`_self` 强转、`(void)`、重复声明与 `#line` 增加审计成本；
- 这与 selfhost 源的大文件/大 trait 问题同源；修复应回到 `.ct` trait/函数边界，不应直接改 bootstrap；
- 本次不判断“是否过度设计”；现有证据只支持“职责过载、生成模式重复、拆分收益高”，不支持“必须套某种设计模式”。

## 7. 建议顺序

1. **P1 修复**：Driver `insrc`、Parser `ensure_rels`、Symbols `vals/set`、EmitHoist `chain`、Pkg `tmpname`；每项回到 `.ct`/emitter 修复并重生成 seed；
2. **P2 复核**：`lit_coerce` null、`fread` 短读/errno、`StmtMatch`/`Module` 的 UAF/null 候选；
3. **门禁**：把 `clang --analyze` 的高置信类别（malloc/null/UAF）接入 CI；严格告警先做基线 allowlist，禁止新增；
4. **运行质量**：新增 `.text`/`.data`/`.bss`/栈帧/`nm -u`/周期预算，至少覆盖 trait、泛型、ADT、容器、错误路径与 QEMU/Renode；
5. **可维护性**：按 selfhost 大文件报告分批拆 `Pkg`、`EmitExpr`、`Parser` 等，不在 bootstrap 上直接改。

## 8. 未覆盖 / 限制

- 无硬件真机；QEMU/Renode 只作 `simulator/pre-pilot`，不能证明真实周期/功耗/中断栈；
- Renode：QEMU Cortex-M3 已通过；Podman/Renode Cortex-M4 本轮尝试未完成（容器启动/下载模型较慢），不宣称通过；
- `cppcheck`、`clang-tidy`、`scan-build` 已补跑；`valgrind`/`perf` 仍不可用；静态分析以 `clang --analyze` 为主；
- fuzz 与 `check-ast` 全量均已跑完；ASan/UBSan 代表样例通过，Linux 容器 ASan 本轮尝试未完成；
- 人工深读按风险抽样，不是逐行读 15.5 万行；P0 需要定向输入复现，当前没有；
- 没有运行 Windows/MSVC/32 位/大端/非 Apple clang 的验证；Linux 容器构建只用于复现 warning，未作为正式产物。

## 9. 最终结论

**有条件接受。** 生成 C 在最小路径上能构建、能运行、体积不大；但存在 4 个已确认的 P1 资源/错误路径问题，严格告警与静态分析候选仍未清零，运行质量只有最小夹具证据。

在 5 个 P1 修复、P2 复核和运行质量预算建立之前，不应把 bootstrap 的 C 质量宣称为“生产级/嵌入式已验证”。
