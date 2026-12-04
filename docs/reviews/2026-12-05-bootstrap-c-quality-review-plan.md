# bootstrap C 代码质量评审方案

| 项 | 值 |
| --- | --- |
| 状态 | **已批准（2026-12-05）；按批准范围执行** |
| 基线 | `b59948cc4` |
| 日期 | 2026-12-05 |
| 席位 | REVIEW |
| 对象 | `bootstrap/ct-ast/**/*.c` / `*.h`（Ct 编译器生成的 C） |
| 目的 | 站在 C 语言角度评审生成代码的正确性、内存/资源安全、错误处理、可移植性、安全、可维护性，以及**运行质量**（代码体积、RAM/栈、堆、周期/吞吐、依赖面） |
| 重要前提 | bootstrap 是生成物，**不直接修改**；所有修复必须回到 `selfhost/*.ct` 或 emitter，再重新生成 seed |
| 平台限制 | 无硬件真机；运行质量只在 **QEMU Cortex-M3 / Renode Cortex-M4 / Podman / host** 上测。真机周期、功耗、外设与真实栈高水位不在本轮承诺内 |

## 1. 范围

### 1.1 纳入

- `bootstrap/ct-ast` 下全部 C/H 文件；当前为 **200 个文件、155,590 行**（99 `.c` + 101 `.h`，约 5.8 MB）。
- 生成代码的运行时/容器/字符串/所有权/错误路径；
- 编译器入口、模块加载、parser、TIR/LIR、emitter、包管理、诊断；
- 生成代码与 C ABI、系统库、POSIX/平台接口的边界；
- emitter 产生的代码形状（函数长度、重复、`goto`、`#line`、类型转换、全局状态）。

### 1.2 不纳入

- Ct 语言语义本身的正确性（由现有 `check-ast`/golden 覆盖）；
- 全量性能基准与优化（只在发现明显 O(n²)/重复分配时记录）；
- 非 Linux/macOS 平台的实机验证（Windows 另行评估）；
- 直接修改 `bootstrap/**`；
- 真实硬件板的周期/功耗/外设/DMA 验证（无真机；模拟器/Podman 结果只作 pre-pilot）；
- 对 Ct 源代码的全面重构（评审发现如需重构，另立任务）。

### 1.3 批准记录与真机限制（2026-12-05）

用户已确认：

- 评审方案整体同意；**没有硬件真机**，仅能用模拟器 / Podman / host 测量；
- 这属于当前已有限制，不阻断评审；硬件相关结论必须标为 **pre-pilot / simulation-only**；
- 不能把 QEMU/Renode 的周期或栈数据写成“真实板已验证”。

据此调整：

1. 运行质量仍按 §3.5 执行，但嵌入式结论只覆盖 QEMU/Renode/Podman；
2. 栈高水位优先用 `-fstack-usage` 静态帧 + 调用链估算；能在模拟器做栈涂色时再做，不声称覆盖所有中断/异常；
3. 周期/指令数据标 `simulator`，不替代真实板 DWT/功耗；
4. 不以“真机未测”为由把 P1 直接降为通过；改为 `pre-pilot` 或 `unconfirmed`，并单列；
5. 硬件 pilot（真实板 UART/GPIO/ISR/DMA）仍按 `hardware-readiness-requirements` 另行执行。

## 2. 评审问题

1. 生成 C 是否存在 **未定义行为**（空指针、越界、未初始化、别名、整数溢出、移位、生命周期）？
2. 内存/资源是否安全：分配失败、释放、错误路径、`realloc`、arena、字符串边界、缓冲区？
3. 错误是否被检查并传播：`fopen/fread/fwrite/fclose`、`malloc`、`stat`、部分写入、返回值？
4. 是否存在 **输入驱动的安全风险**：整数溢出分配、递归深度、路径处理、临时文件、格式串？
5. 可移植性/ABI：C99/C11 依赖、`long`/`int` 宽度、`%zu`/`%ld`、`char` 符号、`__attribute__`、POSIX、导出符号？
6. 生成代码的可维护性：超长函数、深嵌套、重复模式、魔法数、`goto` 清理、全局状态、头文件依赖？
7. 这些问题中，哪些是 **Ct 源/emitter 的生成策略问题**，哪些是 bootstrap 一次性产物问题？
8. 与 C 语言最佳实践相比，生成代码的“可读、可调试、可审计”程度如何？
9. 运行质量是否可接受：为一个小功能引入了多少 `.text`/`.rodata`/`.bss`、多少栈、多少堆、多少周期/指令、哪些 libc/运行时依赖？
10. 在 `-Os`/`-O2`、Cortex-M、`--freestanding`/`--alloc` 下，生成代码是否仍是硬件工程师愿意接手的大小和依赖面？

## 3. 方法：全量自动 + 风险驱动人工

### 3.1 第一阶段：基线（0.5–1 天）

- 记录 HEAD、`cc`/`clang` 版本、`ct -v`、seed 生成命令；
- 统计文件/函数/最大函数/分支密度/参数数量/全局变量；
- 用现有 `check-seed`/`check-ast`/`check-warnings` 确认基线；
- 建立“函数 → 文件 → 调用方”的索引（ctags/clang AST/脚本，临时产物放 `.temp/`）。

### 3.2 第二阶段：编译与静态分析（1–2 天）

至少跑以下矩阵，记录原始输出并分类：

| 类别 | 命令/工具 | 目的 |
| --- | --- | --- |
| 严格警告 | `cc -std=c99 -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wcast-qual -Wstrict-prototypes -Wmissing-prototypes -Wformat=2` | 找出可疑转换、格式、原型、shadow |
| 第二编译器 | 同矩阵用 clang；C99 与 C11 各一次 | 避免单一编译器盲区 |
| 静态分析 | `scan-build` / `clang --analyze`；`cppcheck --enable=warning,style,performance,portability --inconclusive`；`gcc -fanalyzer`（可用时） | 空指针、泄漏、双重释放、未初始化、越界 |
| 结构度量 | 函数行数、分支数、嵌套深度、参数数、分配/释放点 | 找大函数/大方法体与热点 |
| 符号/ABI | `nm`、`size`、导出符号清单 | 公开面与意外全局符号 |

警告不直接等同缺陷；每条必须人工确认或标为噪声，不能只报数量。

### 3.3 第三阶段：动态验证（1–2 天）

- ASan + UBSan 构建 bootstrap 编译器，跑 `check-ast` 的语料子集和 `examples`；
- 可用时 LSan/Valgrind 检查泄漏；TSan 只在发现并发面时使用；
- 用 `test/fuzz` 现有 fuzz 入口（若适用）做短时输入鲁棒性测试；
- 对发现的每个 P0/P1 给最小复现：输入文件、命令、原始 sanitizer/崩溃输出、退出码。

动态验证不能覆盖所有路径；未覆盖的静态发现保留“未复现”标记，不冒充已确认。

### 3.4 第四阶段：人工深读（3–4 天）

**覆盖目标：**

- **100%** 读：按行数/分支数排序的前 25 个函数；
- **100%** 读：所有直接涉及 `malloc/calloc/realloc/free`、`fopen/fread/fwrite/fclose`、`memcpy/memmove`、`strcpy/strcat/sprintf/snprintf`、`va_list`、`goto cleanup`、原子/指针算术、公开 ABI 的函数；
- **20–30%** 抽样：其余函数，按模块分层抽样（parser / module / TIR / LIR / emit / pkg / diag / runtime），保证每个子系统至少覆盖一条主链；
- 对每个高风险函数做“分配—使用—释放—错误出口”数据流检查。

**重点模式清单：**

- `malloc` 结果未判空；`realloc` 直接覆盖原指针；
- `strcpy/strcat/sprintf` 无界写入；`strncpy` 不保证 NUL；
- `memcpy` 重叠；长度 `int` 溢出/负数；
- 有符号溢出、移位宽度、`INT_MIN` 取负；
- `printf` 格式与参数类型不匹配；
- 错误路径提前 return 导致泄漏/半初始化；
- `goto` 清理标签顺序错误/重复释放；
- 全局/静态可变状态与重入；
- 递归无深度限制（parser 输入）；
- 路径/临时文件/符号链接处理；
- `#line` 与生成代码可调试性。

### 3.5 运行质量（新增，重点）

**“能跑”不等于“能用”。** 编译器的价值不只在语义正确，还在于生成的 C 在资源受限目标上是否可接受。本文把
运行质量拆成六个可测维度，避免只凭“代码看起来多”下结论。

#### 3.5.1 指标

| 维度 | 指标 | 工具/方法 |
| --- | --- | --- |
| Flash/代码体积 | `.text` / `.rodata` / `.data` 字节数，总镜像大小；每功能增量 | `size -A`、`nm -S`、`arm-none-eabi-size`、`bloaty`（可用时） |
| RAM/栈 | `.bss` / `.data`；每函数栈帧；最大调用链栈；运行时栈高水位 | `-fstack-usage`、`-Wframe-larger-than`、QEMU/Renode、栈涂色 |
| 堆 | 分配点、分配次数、峰值字节、失败路径；是否必须 `malloc` | `nm -u`、`valgrind massif`、自定义 allocator 计数、`--alloc` |
| 周期/指令 | 指令数、周期数、吞吐；关键路径 | `perf stat`、QEMU 指令计数、板载 DWT、callgrind（host） |
| 依赖面 | 未定义符号：`malloc`/`printf`/`memcpy`/`__aeabi_*`/浮点/除法辅助 | `nm -u`、`--freestanding` 允许集、`--alloc` 映射 |
| 启动/确定性 | 启动到 `main` 的代码/数据初始化；无 constructor；输出确定 | 反汇编/`nm`、重复构建/运行、QEMU |

#### 3.5.2 代表性夹具

不只看 `bootstrap` 自身 15.5 万行；那是编译器实现，不等于每个生成程序的体积。测量按“功能增量”：

1. **最小基线**：空 `main`、`hello_lit`、`hello_str`（复用 `test/ast/emit_size/`）；
2. **抽象增量**：单 trait/单 impl → 多 impl；未使用 vtable 槽；trait 对象字段；
3. **泛型增量**：同一泛型函数/结构体 1、4、8 个实例；单态化重复；
4. **ADT/match**：1 个变体 → 8 个变体；穷尽 match 与 S4–S6 模式；
5. **字符串/容器**：`Str`/`String`、`println`、`Vec`/`Map`/`Option`/`Result`，是否拉入 allocator/格式化；
6. **错误/清理**：`Result`/`?`/`errdefer` 的代码增量；
7. **真实样例**：`examples/01_greeter`、`53_match_adt`、`70_const_key_fold`、`71_iface_subscript`、`72_u16_strings`；
8. **裸机**：`test/baremetal-qemu`（Cortex-M3）、`test/baremetal-renode`（Cortex-M4）的 `.text/.data/.bss`、栈和未定义符号；
9. **编译器自身**：构建时间、二进制大小、峰值 RSS（`/usr/bin/time -v`）作为开发体验指标，不当作生成程序体积。

#### 3.5.3 构建矩阵

- Host：`gcc` 与 `clang`，`-O0/-O2/-Os`，`-fstack-usage`；
- Embedded：`arm-none-eabi-gcc -mcpu=cortex-m3/m4 -mthumb -Os -ffreestanding -fstack-usage`；
- 链接：`--freestanding` + `--alloc`（至少 `malloc/free` 可替换）；
- 输出：`size -A`、`nm -u`、`-fstack-usage` 原始文件、QEMU/Renode 运行结果。

#### 3.5.4 判定方式

- **不先拍绝对阈值**：现有 `test/ast/emit_size` 只覆盖 140/40/110/25/10 行数和少量符号；本轮先测基线，
  再由用户/架构决定是否设“每功能预算”。
- **回归优先**：同一夹具相对上一版 `.text`/栈/堆/周期增长超过 **20–30%** 时，必须解释；
  增长不是自动失败，但不能无记录。
- **嵌入式门槛**：`--freestanding` 产物不得有允许集之外的未定义符号；默认不得隐式依赖 `malloc`/`printf`；
  最大栈帧和总镜像超目标板预算时记 P1（预算由 pilot 板决定，不能凭感觉）。
- **不以行数代替字节**：生成 C 行数只作为可读性/可审计指标；体积用编译后的 `.text/.rodata`。
- **不以编译器自身大小代替生成程序大小**：bootstrap 15.5 万行是编译器实现；生成程序按夹具单独计量。

#### 3.5.5 现有资产

- `test/ast/emit_size/` 与 `selfhost/check-emit-size.sh` 已有 line/symbol/vtable/确定性预算；
- `test/baremetal-qemu` / `test/baremetal-renode` 已有 `--freestanding` 交叉编译、`nm -u`、QEMU/Renode 运行；
- `docs/planning/hardware-readiness-requirements.md` 已定义 `--freestanding` 符号面、`--alloc`、const vtable；
- 本轮新增的是 **对象/栈/堆/周期/依赖面** 的系统测量，不重复造已有门禁。

### 3.6 第五阶段：综合（1 天）

- 去重、定级、确认证据；
- 区分：**C 代码缺陷 / emitter 生成策略 / Ct 源层模式 / 测试缺口**；
- 输出报告并给出建议批次；不改代码。

## 4. 严重度定义

| 级别 | 定义 | 例子 |
| --- | --- | --- |
| **P0** | 可复现的内存破坏、可利用安全风险、确定性崩溃/UB | 越界写、double free、整数溢出分配、空指针解引用 |
| **P1** | 高概率泄漏、未检查分配、错误路径资源丢失、ABI/可移植性破坏，或**目标板资源门槛被突破** | realloc 丢失、错误出口漏 free、格式串不匹配；freestanding 出现不允许的 libc/堆符号；栈/镜像超 pilot 预算 |
| **P2** | 可维护性/性能/可读性问题，或低概率边界 | 超长函数、重复模式、O(n²) |
| **P3** | 风格、命名、注释、生成噪声 | 命名不一致、冗余转换 |

“疑似”必须标 `unconfirmed`，不得按 P0/P1 计入结论；P0/P1 必须有 `file:line` + 复现/静态证据。

## 5. 交付物

报告：`docs/reviews/2026-12-05-bootstrap-c-quality-review.md`

结构：

1. 结论摘要与质量评分（正确性/内存/错误/可移植/安全/可维护/**运行质量**）；
2. 规模与方法（文件/函数/覆盖率/工具版本/未覆盖项）；
3. P0/P1 发现表（ID、文件:行、函数、类别、证据、影响、修复归属）；
4. P2/P3 模式表（按生成模式聚合，不逐条列几百个）；
5. 大函数/大方法体 Top 表（行数、分支、参数、建议）；
6. **运行质量报告**：代码/数据/栈/堆/周期/依赖面表，按夹具给基线与增量；
7. emitter/源层建议（生成策略、模板、错误处理、类型/长度、可读性）；
8. 与现有门禁的关系（哪些能自动化，哪些只能人工）；
9. 未覆盖声明与后续批次建议。

## 6. 退出判据

本次评审视为完成，需同时满足：

- 全量文件完成编译/静态扫描，未分类告警为 0；
- 高风险函数人工覆盖清单达到 §3.4 的比例；
- 所有 P0/P1 有证据（复现或可复核的静态链）；
- §3.5 的运行质量夹具全部有基线；未解释的 >20–30% 回归必须列出；
- 硬件相关结论明确标注 `simulator/pre-pilot`，不得声称真机验证；
- 报告给出明确的“可接受 / 有条件接受 / 不可接受”结论，并分别评价**正确性**与**运行质量**；
- 不修改任何源码；后续修复另行批准。

## 7. 时间与角色

| 阶段 | 人日 |
| --- | ---: |
| 基线/索引 | 1 |
| 编译与静态分析 | 2 |
| 动态验证 | 1–2 |
| 运行质量测量 | 2–3 |
| 人工深读 | 3–4 |
| 综合报告 | 1 |
| **合计** | **10–13 人日**（1 人） |

角色：REVIEW 主导；必要时请 DEV 解释 emitter/生成策略，但 DEV 不代签评审结论。所有分析产物放 `.temp/` 或 `docs/reviews/`，不写 `bootstrap/**`。

## 8. 批准状态（2026-12-05）

| 项 | 状态 |
| --- | --- |
| 全量自动 + 风险驱动人工 | 已同意 |
| P0–P3 严重度定义 | 已同意 |
| 大函数/生成代码可读性纳入正式评审 | 已同意 |
| 允许只读分析（ASan/UBSan/cppcheck/clang-tidy，`.temp/` 产物） | 已同意 |
| 报告只评审、不改代码；修复另开任务 | 已同意 |
| 运行质量“先测基线、再定预算” | 已同意（首轮不以绝对 `.text` 阈值卡死） |
| 硬件限制 | **无真机**；仅 QEMU/Renode/Podman/host；硬件结论标 `simulator/pre-pilot` |

**结论：方案已批准。** 正式评审按本方案执行；真机 pilot 另行安排。
