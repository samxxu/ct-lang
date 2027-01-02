# 硬件可用性需求（评估会产出）

| 项 | 值 |
| --- | --- |
| 性质 | 需求文档；**未立项**，不占 phase、不 bump、不改实现 |
| 日期 | 2026-11-16 |
| 基线 | `v0.62.0`（`485129c9`）；以 P0/v0-PH-64 开卡时 H0 记录的 sha 为准 |
| 输入 | Gemini 裸机生成契约提案、ChatGPT 硬件试点提案、[battle hw-1](../../battle/hw-1/verdict.md) |
| 结论 | 采纳“P0 → v0-PH-64 → pilot”；freestanding 用“每单元 `nm -u` ⊆ 允许集”，不按容器名单；const vtable 全量；pilot 不占 phase |
| 关联 | [裸机提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-bare-metal-proposal.md)、[硬件试点提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-hardware-pilot-proposal.md)、[language-spec](../language-spec.md)、[bindings-and-patterns](../bindings-and-patterns.md)、[test/bindings](../../test/bindings/README.md) |

## 0. 结论摘要

- **P0（v0.62.1）**：先修“数组/const 的 vptr 静默坏 C”。这是 D-005 的静默坏 C，独立 patch，不塞进 v0-PH-64。
- **v0-PH-64（v0.63.0，`d=1`）**：`--freestanding` + 按需单元 + `--alloc` + const vtable；验收以**符号面**为准，不以容器名单为准。
- **硬件 pilot（不占 phase）**：v0-PH-64 收口后做 P0（UART/GPIO/状态机）→ P1（ISR/DMA）；用真实板与厂商工具链；失败 no-go。
- **明确不采纳**：Ct 作为唯一主语言、按容器名字禁、`Option/Result` “纯值可 freestanding”、条件 const、现在立 `layout(plain)` 语法、完整借用/类型检查器。

## 1. P0：静默坏 C 止血

### REQ-HW-001 — 数组与 const 的 vptr 静态初始化

| 项 | 值 |
| --- | --- |
| 优先级 | **P0** |
| 状态 | 采纳（需求；待实现） |
| 内容 | 带 trait 的局部/文件作用域数组、`[]` 推导、const 标量与 const 数组，初值必须生成合法 C，vptr 必须静态写入；不得出现顶层 `. __x_vptr = …` designator |
| 验收 | `ct` rc=0；`cc -std=c99 -Wall -Wextra -c` rc=0；const 标量/数组显式派发 `run rc=0`（不得 139）；`sizeof` 只多指针宽度；`check-all` 11/11 |
| 依赖 | 无；只改 ct-ast，L0/L1 不动 |
| 版本 | `v0.62.1`（fix，+PATCH） |
| 来源 | Gemini 提案 §3.1 + 证据席补充（const 标量同根因） |

### REQ-HW-002 — constructor、`[]` 与多维

| 项 | 值 |
| --- | --- |
| 优先级 | **P0** |
| 状态 | 采纳（需求；待实现） |
| 内容 | 带初值数组不得再发 `__attribute__((constructor))`；`[]` 不得生成空上界循环；多维 trait 数组在 `ct` 阶段硬错并给位置；无初值文件作用域数组仍走原路径（P0 不改变其运行语义） |
| 验收 | 带初值数组产物 constructor 计数为 0；`[]` 产物无 `__ct_i < ;`；多维 rc≠0 且不落 `.c`；无初值数组回归夹具全绿 |
| 依赖 | REQ-HW-001 同一 patch |
| 版本 | `v0.62.1` |
| 来源 | Gemini 提案 B1–B7 + 证据席 |

> P0 收口时允许 50 个 L0/L1 golden 各变 1 行 banner（版本 token）；这是版本规则，不是语义变化。新增夹具只进 `test/ast`，不重生成 L0/L1 语料。

## 2. v0-PH-64：裸机生成契约

### REQ-HW-010 — `--freestanding` 的符号面契约

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；待实现） |
| 内容 | `--freestanding` 下，每个生成单元的 `nm -u` 必须 ⊆ 允许集；默认允许集只含编译器内建、`--alloc` 映射和用户显式提供的运行时符号；不得隐式带 libc/heap；不得发 constructor；不得按容器名字禁 |
| 验收 | `cc -ffreestanding -nostdlib -c` 产物 `nm -u` ⊆ 允许集；默认集下 `Vec/Str/Option/Result` 要么不拉、要么给出明确硬错；允许集按目标工具链固定/归一化（`-O2`/FORTIFY 的 `bzero`、`__*_chk` 不得漏） |
| 依赖 | P0 收口 |
| 版本 | v0-PH-64（`v0.63.0`，`d=1`） |
| 来源 | battle J-3；B 的符号面判据 + A 的保守默认 |

### REQ-HW-011 — std 单元按需

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；待实现） |
| 内容 | `ct build --emit-c` 不再无条件发射 `Vec/Option/Result/Str`；只按实际使用/实例化拉取；不得依赖 `CT_CORE_DIR`、cwd 或输入旁 `../lib/core` 的隐式发现来决定“拉不拉” |
| 验收 | 最小无容器程序产物只有自身 `.c`；`Option<int>` 只拉 `Option`，且其 `nm -u` 必须满足 REQ-HW-010；不得把四个单元一起塞进 `-nostdlib` 链接 |
| 依赖 | REQ-HW-010 |
| 版本 | v0-PH-64 |
| 来源 | 证据席（四单元并非无条件，但不能依赖隐式路径） |

### REQ-HW-012 — `--alloc` 分配器契约

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；待实现） |
| 内容 | `--alloc` 至少映射 `malloc/free`；可扩展 `realloc/calloc`；注入到所有生成单元；是否允许 `Str/Vec/Map/Option/Result` 由符号面决定，不设名字白名单 |
| 验收 | `ct build --alloc pvPortMalloc,vPortFree --emit-c` 后产物不含 `malloc/free` 未定义符号；`Str` 在映射后 `nm -u` 为空即可用；`Vec` 若仍剩 `fprintf/abort/memcpy` 等非允许符号则硬错，不静默链接；`own/delete`/装箱无 `--alloc` 时硬错 |
| 依赖 | REQ-HW-010/011 |
| 版本 | v0-PH-64 |
| 来源 | battle J-3；Gemini S2 + 证据席（`Vec` 不止 realloc） |

### REQ-HW-013 — const vtable

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；待实现） |
| 内容 | vtable 定义 `static const`；`__vptr`/`_iface.vt` 为 `const … *`；三处成套改，不做 `--freestanding` 条件 const |
| 验收 | `-Wall -Wextra` 零告警；vtable 进 `__DATA,__const`/`.rodata`；`sizeof` 不变；跨 TU const/non-const 链接/运行通过；7 条带类型文本的 gate 断言同步更新；17 个发射点逐一核对 |
| 依赖 | 可与 REQ-HW-010 并行开发，串行发版 |
| 版本 | v0-PH-64 |
| 来源 | battle J-4；A 全量 + B 让步 |

### REQ-HW-014 — `layout(plain)`（延后）

| 项 | 值 |
| --- | --- |
| 优先级 | **P2** |
| 状态 | 延后（本波不立语法） |
| 内容 | 先把“镜像 wire/寄存器/共享内存结构体不得 adopt trait”写进文档；真实需求出现再评估语法 |
| 验收 | language-spec/指南有明确规则；无解析器/发射器改动 |
| 依赖 | 无 |
| 版本 | 不占 v0-PH-64 |
| 来源 | Gemini S5 可裁项 + battle 判决 |

## 3. 硬件 pilot（验证项目，不占 phase）

### 在库硬件（2026-12-16，[D-103](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-103.md)）

| 板 | 架构 | 角色 |
| --- | --- | --- |
| RP2040 Pico | Cortex-M0+ | **H0 pilot 主板**（Pico SDK + UF2）——✅ 连通性已验证（2026-12-16：BOOTSEL v3.0，`RPI-RP2` 卷挂载，数据线确认；本机 `arm-none-eabi-gcc 16.2.0` + `cmake` 就绪，缺 pico-sdk clone，P0 带起前补）；P0 窗 **12-26～12-31**（master-schedule §5.1），届时 USER 配合按 BOOTSEL 烧录 |
| ESP32 | Xtensa LX6 | ✅ **连通性 + Ct 可行性双通过**（连通性 2026-12-19 D-53：CH340 `/dev/cu.usbserial-2140`，esptool v5.7 全通，ESP32-D0WD-V3 rev v3.1 双核，MAC `f4:65:0b:d6:3b:9c`；可行性 2026-12-19 D-54：Ct→emit-c→xtensa-esp-elf-gcc→全 IRAM→esptool 全链路板上运行，USER 确认节奏，[实测记录](../reviews/2026-12-19-ct-esp32-feasibility.md)）。**修正旧结论**：`--emit-c` 产物是平台无关 C，原「目标为 ARM Thumb、Xtensa 未覆盖」不再成立；Xtensa 工具链无 brew 包，来源 = crosstool-NG releases。pilot 支持面立卡 **REQ-HW-027**（窗 12-26～12-31）；LA 验证伙伴用途可用（USER 提出即做） |
| STM32F401CCU6（WeAct） | Cortex-M4F | **在库**（2026-12-19 前购入；板载 USB 缺陷实锤 12-19 D-53 对照实验）——TEST-22 T22-H 触发板；**ST-Link V2 克隆到货（2026-12-24）：固件 V2J48S35、SWD 全链路验证通过（chipid 0x423 / 256K flash + 64K SRAM / flash 读出有效向量表），T22-H 解冻（D-71，真板窗 12-25～12-31）**；NRST 线建议补接 |

> **QEMU 冒烟（2026-11-17，[TEST-20](../../issues/testing/test20-baremetal-qemu-smoke.md)）**：
> `test/baremetal-qemu/` 已能在 QEMU 的 `lm3s6965evb`（Cortex-M3）上启动 `--freestanding` 产物，
> 覆盖向量表、`.data/.bss`、UART、SysTick ISR 与 `SYS_EXIT_EXTENDED`；这是 **pre-pilot 证据**，
> 不替代下面的 pilot：三块目标板（STM32F4 / nRF52 / RP2040）都没有 QEMU 模型，DMA 也没有模型。

### REQ-HW-020 — 参考工程

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；v0-PH-64 后执行） |
| 内容 | 一块真实 Cortex-M 板 + 厂商 HAL + 一个 RTOS 候选；Ct 只做上层状态机/协议/驱动接口；底层 UART/GPIO/ISR/DMA 用 C shim；用 `--emit-c` 纳入厂商构建 |
| 验收 | P0：UART/GPIO/状态机在板上运行；P1：一个 ISR + 一个 DMA 通道通过 A1–A10；生成 C 与手写 C 的体积/周期/栈对比；失败 no-go |
| 依赖 | v0-PH-64 收口；板卡/工具链 H0 已冻结（[D-103](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-103.md)，2026-12-16：RP2040 Pico） |
| 版本 | 不占 phase；独立验证项目 |
| 来源 | ChatGPT 试点提案 + battle J-2 |

> **执行口径**：REQ-HW-020/021 P0/P1 均为**真板物理验收**，在本地开发机（USER 的 Mac + 接板）上完成，**不进 CI 门禁体系**——GitHub runner 无开发板，强行挂上只会产生假红假绿。验收证据 = 串口原始字节日志（`od -c` 同款口径）+ 板上 LED/现象照片 + 生成 C 与手写 C 的二进制 diff。与此相对的，**模拟器验收**（TEST-20/21/22-S 使用 QEMU/Renode）属于 CI 门禁范畴，runner 可跑，绿即通过（已在 ci.yml L39~101 实现）。
>
> **真板夹具非常规化（USER 2026-12-16 裁定，2026-12-17 D-31 re-baseline）**：真板夹具**不是常规夹具**——不做日常回归。原"验收后以 Renode 等价模型复刻进 CI"路线经 DEV 调研**否决**（Renode 无 RP2040 平台，见 P0 README 裁决三问）；**USER 2026-12-17 裁定**：①**RP2040 无模拟器 → 只走真机测试，不做更高要求**（不换 STM32 模拟板、不做"等价逻辑"固件重写）；②其余能走模拟器（QEMU/Renode，TEST-20/21/22-S 口径）的**都走模拟器**；③后期硬件支持强化后如有更高要求届时再议，现在不过度设计。**现行口径**：RP2040 常规回归 = **主机侧等价验证**（commit 9ba68112b，无板可跑）+ 真板抽检按需（picotool 通道已通，`picotool load` 一条命令，上板次数以"调试/仲裁必要"为准，不设硬上限）；P0 真板验收已于 2026-12-17 通过（`p0: board verified`，逐字节 55B）；**真板测试 = 一次性（USER 2026-12-17 补充裁定）：P0 验收即唯一一次，后期如需再测届时单独提出，平时一律在模拟器/容器里测试**。
>
> **真机测试全局原则（USER 2026-12-19 D-51，取代上述"一次性"条款成为普适口径）**：**所有真机测试均不作为常规性测试**——①不进常规窗口、回归与 CI（CI 一律模拟器/容器）；②仅在**特定条件**下测试：新硬件首验、USER 显式提出、或模拟器不可证明的关键特性（如 DMA 实传）；③**一次性做好**——执行前证据口径定死、执行中红→绿证完整、执行后逐字节证据归卡，**此后真板不再动**（回归不回真板、改动不触发复测、夹具封存不重跑）；④确需再测时由 USER 届时单独提出，不自动复测。适用范围：全部硬件线（RP2040 P0 ✅、STM32F4 T22-H、P1 模拟器线不受影响仍走 Renode）。已按此口径执行：P0（12-17 verified 后封存）、T22-H（D-50② 测完回冻结）。
>
> **硬件线边界常设纪律（USER 2026-12-25 D-73，"不要越俎代庖"）**：硬件测试 = **可行性验证**，不是产品开发要求，与语言无关。①只回答"能不能通"（可行/不可行 + 最小证据），不回答"怎么做得好"；②不建体系：不设产品级夹具要求、多级验收、CI 门禁；③与语言解耦：硬件结论不反推语言需求（例外仅 ESP32 pilot 已封存结论）；④**裁定权在 USER**：测什么、测到哪、何时停由 USER 拍板，计划线只记录结论与窗口，不再代拟硬件实施方案。

#### REQ-HW-020 的 A1–A10 验收清单（转录）

> **权威定义见 [提案 §4](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-hardware-pilot-proposal.md)（`:86-99`）**，
> 此处为转录；两处不一致时以提案为准。
> 转录理由：本节验收栏引用「A1–A10」却不定义，照它验收的人无法核对
> （battle `p1-a1-a10-definition` 裁定二）。

| # | 项目 | 判据 | 证据 |
| --- | --- | --- | --- |
| A1 | 交叉编译 | ARM GCC / Clang 在目标 flags 下 0 error；告警按项目门槛处理 | 原始编译日志 + 生成 C |
| A2 | 寄存器/`volatile` | 读写宽度、顺序、位操作与手写 C 一致；反汇编确认未被意外优化 | `.s` / `objdump` 对照 |
| A3 | ISR | 通过 C shim 接入向量；中断上下文无不可重入清理；栈不越界 | 上板中断测试 + 栈高水位 |
| A4 | DMA | buffer 生命周期、对齐、缓存维护、关闭竞争无 UAF/越界 | 失败注入 + ASAN/板上断言 |
| A5 | 内存 | 生产路径无堆分配；静态池/栈用量可解释 | map 文件 + 高水位 |
| A6 | ABI | 与 C HAL、RTOS、SDK 混合链接；符号/调用约定稳定 | `nm` + 链接产物 |
| A7 | 实时性 | 关键路径周期、代码体积与手写 C 对比；阈值 H0 冻结（ISR 延迟项 2026-12-25 USER 裁定取消——非 Ct 语言问题，见 D-75） | 基准 + 反汇编 |
| A8 | 调试 | 断点、变量观察、源码映射可接受；生成 C 可追溯 | 调试记录 |
| A9 | 回归 | host mock 与目标板测试都通过；生成 C 与手写 C 的差异可解释 | 测试报告 |
| A10 | 生成 C 审计 | 首模块 100% 行级审查；无隐藏分配、无意外清理、无未定义行为 | 审查记录 |

**覆盖现状（2026-12-17，`test/hardware/` 探针；2026-12-19 P1 窗口补）**：

| A 项 | 探针 | 状态 |
| --- | --- | --- |
| A1 | `p1-dma` / `p1-debug` | ✅ |
| A2 | `p1-volatile` | ✅ 反汇编对照（含红证：去掉 volatile 后 Ct 少 3 条 str） |
| A3 | `p1-isr` + `p1-nested` + `p1-stack` | ✅ 2026-12-19 补 SysTick 抢占低优先级 IRQ0；栈高水位见 `p1-stack` |
| A4 | `p1-dma` + `p1-faultinject` | ✅ 模拟器侧（payload/失败注入）；close-race、alignment、cache 不在 STM32F4 Renode 模型范围，真板按 D-31/D-51 |
| A5 | `p1-mem` + `p1-stack` | ✅ 链接期无堆分配 + 栈高水位 24B；真实固件最坏深度/递归上限未覆盖 |
| A6 | `p1-abi` | ✅ |
| A7 | `p1-size` + `p1-timing` | ✅ **全绿收口**：体积 ✅（2026-12-19 放大到 5 状态机：Ct=126B / hand=170B）周期 ✅；ISR 延迟项 **取消**（2026-12-25 D-75 USER 裁定：非 Ct 语言问题，不作为要求；原 12-17 延后裁定随之作废，见下） |
| A8 | `p1-debug` | ✅ 断点/源码映射；2026-12-19 补 `-O0` 下 Ct struct 字段变量观察（phase=0, ticks=3） |
| A9 | `p1-logic` | ✅ 前半（host/board 双跑逐字节相同）；后半「差异可解释」见 [A10 审查记录](../reviews/2026-12-17-a10-generated-c-audit.md) |
| A10 | [审查记录](../reviews/2026-12-17-a10-generated-c-audit.md) | ✅ 94/94 行审完；发现 1 处缺陷（SH-221）+ 1 处契约缺口；2026-12-19 补 `p1-logic` host 的 ASan/UBSan 动态检测（clean） |

P1 Renode 窗口 2026-12-19 提前启动的完整记录见
[2026-12-19 REQ-HW-020 P1 Renode 证据](../reviews/2026-12-19-req-hw-020-p1-renode.md)；
真板 P1 仍未跑，A7 ISR 延迟原按 USER 2026-12-17 裁定延后，**2026-12-25 经 USER 裁定取消（D-75）**。

**A10 与 A9 的「证据」是记录，不是门禁**：「100% 行级审查」与「差异可解释」
是人工结论，自动化检查不能替代。二者的通过标准 = 一份记录入 `docs/reviews/`，
由 REV 复核。

### REQ-HW-021 — 构建集成与可追溯

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（需求；随 pilot） |
| 内容 | 生成 C 进版本库；Ct 版本钉死；用厂商 Makefile/CMake 编译；不替换工具链；升级必须 diff 生成 C |
| 验收 | 目标工具链直接编译生成 C；`ct -v`/sha 记录；生成 C 与二进制可追溯 |
| 依赖 | REQ-HW-020 |
| 版本 | 不占 phase |
| 来源 | 两份提案共同点 |

### REQ-HW-022 — 类型安全边界文档

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（文档需求；不新增检查器） |
| 内容 | 明确 Ct 类型检查是部分/opt-in；`ct check --types` 覆盖有限；硬件代码仍须目标 C 编译器告警、MISRA/静态分析、人工审查 |
| 验收 | language-spec/README 有明确“不保证完整类型安全”段落；pilot 验收包含 `-Wall -Wextra` 与静态分析 |
| 依赖 | 无 |
| 版本 | 文档，不占 phase |
| 来源 | ChatGPT 评估 |

### REQ-HW-023 — ISR/DMA/Cache 边界

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（边界需求） |
| 内容 | ISR 入口、DMA buffer 生命周期、Cache/MPU、屏障仍由 C/汇编与驱动设计负责；Ct 的 `own/Drop` 不单独承担 |
| 验收 | pilot P1 的 A3/A4 通过；文档列失效矩阵；ISR 不调用可能分配/清理的 Ct 函数 |
| 依赖 | REQ-HW-020 |
| 版本 | 不占 phase |
| 来源 | ChatGPT 评估 + 证据席 |

### REQ-HW-024 — 厂商 SDK/头文件隔离

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（边界需求） |
| 内容 | 不要求 Ct 解析完整 CMSIS/厂商头；用 C shim 暴露干净声明；`#include`/属性/汇编走 C 侧 |
| 验收 | pilot 的 UART/GPIO 只依赖 shim；不把整棵 SDK 头喂给 Ct；属性/中断入口在 C 侧 |
| 依赖 | REQ-HW-020 |
| 版本 | 不占 phase |
| 来源 | 两份提案共同点 |

### REQ-HW-025 — 功能安全/工具资格（延后）

| 项 | 值 |
| --- | --- |
| 优先级 | **P2** |
| 状态 | 延后（不在本波） |
| 内容 | 安全关键项目需要 tool qualification、生成物追溯、MISRA/覆盖率证据；本波不作安全认证声明 |
| 验收 | 有需求时另立评估；当前文档明确“不适用于安全关键生产” |
| 依赖 | 无 |
| 版本 | 不占 phase |
| 来源 | ChatGPT 评估补充 |

### REQ-HW-026 — 入口符号标准 C 契约（2026-12-19）

| 项 | 值 |
| --- | --- |
| 优先级 | **P1** |
| 状态 | 采纳（USER 2026-12-19 于 Ct→ESP32 实测后指示落库：「入口函数必须要遵照标准 C，不能做任何的别名和更名」） |
| 内容 | 入口函数必须遵照标准 C：发射的 C **逐字保留入口符号名**——不得别名、更名、加 `ct_` 前缀、加 `static` 私有化或经宏改名。依据：freestanding 启动层（装栈 stub / 链接脚本 / elf2image）是标准 C 工具链的领域，通过 `main` 符号引用用户程序；Ct 的职责到「发射出标准 C」为止，不碰入口语义。发射器现状（`lw_export_c_name`）：`main` 与 `ct_` 前缀名透传，其余用户符号加 `ct_` 前缀——入口透传行为由此门禁钉死 |
| 验收 | `test/gates/entry_c_name.sh`（check-all 13g 硬链）：标准形态 `int main(void)` 夹具（无 pub——发射器对 main 完整特判，连 static 都不加）发射 `int main(void) {` 逐字匹配；无 `ct_main`、无 `static`、无 `#define main`；阳性对照（非入口函数 `helper`→`ct_helper`，证明改名引擎在跑、绿不空洞）+ 红注入（改名后的 main 必须被断言拒绝，E8-5 口径） |
| 依赖 | 无 |
| 版本 | 不占 phase（门禁 + 需求；不改发射器） |
| 来源 | 2026-12-19 Ct→ESP32 blinky 实测（ESP32-D0WD-V3，xtensa-esp-elf-gcc 16.2.0 + 全 IRAM 链接 + MicroPython bootloader + esptool elf2image 链路验证通过，板上闪灯节奏符合规格） |

### REQ-HW-027 — ESP32 pilot 支持面（2026-12-19）

| 项 | 值 |
| --- | --- |
| 优先级 | **P2**（不阻塞任何主线；纯增量） |
| 状态 | 采纳（USER 2026-12-19 批准 D-54 方案：「可以按你的意见来」——可行性实测闭环后立卡） |
| 内容 | 「能跑」→「能用」三缺口：①UART0 轮询输出（pilot 证据通道）；②启动层规范化（entry stub / 全 IRAM 链接脚本 / 时钟基准 80MHz 文档化，模板进 `test/hardware/esp32/`）；③MMIO/寄存器层约定（`#ct-raw` 边界用法 + GPIO/定时器 Ct 写法 + 夹具）。前置事实：[可行性实测](../reviews/2026-12-19-ct-esp32-feasibility.md)（含 CPU 复位默认 80MHz、分区表 MD5 记录格式、入口 `main` 透传） |
| 验收 | UART 串口逐字节日志（`od -c` 口径，同 RP2040 p0）；`test/hardware/esp32/` 模板可复现（编译命令序列）；bindings 约定文档 + 编译通过夹具；真机口径按 D-51（一次性、证据定死、封存） |
| 依赖 | REQ-HW-026（入口契约，已落库门禁）；xtensa-esp-elf-gcc 16.2.0（已装，来源 crosstool-NG releases） |
| 版本 | 不占 phase；窗 **12-26～12-31**（D-54） |
| 来源 | 2026-12-19 Ct→ESP32 blinky 实测闭环后 USER 指示安排 |

## 4. 顺序与版本

| 步 | 内容 | 版本 |
| --- | --- | --- |
| 0 | 修正 AGENTS §0.3 的 `d` 表述；确认 v0-PH-64 为 `v0.63.0, d=1` | 文档 |
| 1 | P0 patch（REQ-HW-001/002） | `v0.62.1` |
| 2 | v0-PH-64（REQ-HW-010…013 + 门禁/文档） | `v0.63.0` |
| 3 | 硬件 pilot P0（REQ-HW-020/021/022/024） | 不占 phase |
| 4 | 硬件 pilot P1（REQ-HW-023） | 不占 phase |

v0-PH-64 的 S5/`layout(plain)` 不在本波；pilot 失败即 no-go，不调阈值凑绿。

## 5. 不采纳 / 不承诺

| 项 | 处置 |
| --- | --- |
| Ct 作为唯一主语言 | 不采纳；底层 C/汇编保留 |
| 按容器名字禁 freestanding | 不采纳；改用符号面 |
| `Option/Result` 是纯值、freestanding 可用 | 不采纳；实例化会发 `fprintf/abort`，按符号面判 |
| 条件 const vtable | 不采纳；全量 const |
| 现在就立 `layout(plain)` 语法 | 延后；先文档 |
| 完整借用检查器/完整类型检查器 | 不承诺；不属于本需求 |
| 所有 MCU/BSP 一次覆盖 | 不承诺；pilot 只覆盖 H0 板卡 |
| 安全认证 | 延后；另立 tool qualification 评估 |

## 6. 需求来源与状态说明

- **采纳**：需求成立，允许进入 P0/v0-PH-64/pilot；不等于已实现。
- **延后**：有触发条件，当前不排期。
- **不采纳**：已有证据否定，不再作为需求。
- 本文件不是 phase 卡；P0/v0-PH-64 开卡时仍需各自的 `version-minor`、任务四要素、退出判据与红证。

**A7「ISR 延迟」可行性验证（2026-12-17，结论：暂不可测）**

battle `p1-a1-a10-definition` 裁定三要求「排工前先做可行性验证」。做了，结论是**测不出来**：

| 尝试 | 结果 |
| --- | --- |
| 用整 tick（`tick_count`） | 一格 ≈ 261 个 CVR 单位，太粗 |
| 改读 `SYST_CVR`（亚 tick，约 260 倍分辨率） | ✅ CVR 确实递减：1000 次循环 → 1444 单位 |
| 用 CVR 测 ISR 进入时刻（载体加弱钩子 `board_isr_hook`） | ❌ **数据自相矛盾** |

矛盾的具体形态（`reload=65536`）：

```console
lat:before=65395    循环开始
lat:isr=65533       handler 第一句记录的 CVR
lat:pre=3           循环检测到 handler 已运行的时刻
lat:ticks=1
```

CVR **递减**，`isr=65533` 意味着 handler 在 tick 触发（回绕到 0）**之前**就开始执行了，
而 `pre=3` 又在回绕之后——**同一格 tick 内两者不可能同时成立**。
`reload=1000` 时同样矛盾（`pre=988` / `isr=998`）。

**判断**：Renode 的 SysTick 模型中 `SYST_CVR` 的更新与中断投递不是同一个时刻，
读到的 CVR 无法当作「中断发生时刻」的可靠时间戳。

**补充实验（2026-12-17，回答「是不是缺硬件」）**：不是缺板子，是**测不了**。
试了 Cortex-M4 的标准工具 DWT CYCCNT（`0xE0001004`，DEMCR TRCENA 使能）：

```console
$ # Renode STM32F4 模型上，DWT 使能后读 CYCCNT
dwt:a=0
dwt:b=0        <-- 1000 次循环前后都是 0
```

**Renode 没有实现 DWT 周期计数器。**

而**真板也测不了**：H0 冻结的主板是 **RP2040 = Cortex-M0+**，
M0+ **没有 DWT**（只有 M3/M4/M7 有）。

**所以 A7「ISR 延迟」在现有两个载体上都缺测量手段**：

| 载体 | 有无可用周期计数器 | 结论 |
| --- | --- | --- |
| Renode STM32F4 模型（M4） | 有 DWT 硬件，但**模拟器未实现**（实测恒 0） | 测不了 |
| RP2040 真板（M0+） | **硬件本身没有 DWT** | 测不了 |
| Renode + SysTick CVR | 有，但时序不可靠（见上） | 测不了 |
| 真 STM32F4 板（M4，真实硬件） | **有 DWT，能测** | 但需补购板卡 |

**处置（USER 2026-12-17 裁定）**：A7 的「ISR 延迟」**延后，本批及可见窗口内不做**——
**取消（2026-12-25 D-75，USER 裁定）**：ISR 延迟非 Ct 语言问题，不作为要求——原延后项作废，
A7 全绿收口；硬件线自此零挂起项。
USER 明确「现在测不了的，就暂时别测；这些硬件不是优先级高的事情，推到以后再做」。
不做补购、不换模拟器、不上仪器。触发条件：将来若 A7 延迟成为阻塞项，
再按下面三条路径之一解决。

**要做得成，得满足其一**：①补购一块带 DWT 的真板（STM32F4 Discovery，~¥100–150，
TEST-22 的处置段提过）；②换一个实现了 DWT 的模拟器（QEMU 对 M4 的 DWT 支持需另验）；
③用外部逻辑分析仪在有 GPIO 翻转的真板上测（RP2040 可用，但要示波器）。
把它与 A7 的另外两项（周期、体积）分开记账——后两项已有 `p1-timing` 与 `p1-size`。

**未验证就排工会白费工夫**：本次验证花了约 10 轮，若直接排工再失败，代价相同但会
延误窗口。载体改动（`tick_value` / `board_isr_hook`）已全部还原，未入库。
