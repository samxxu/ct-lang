# battle/p1-a1-a10-definition 主张席（DEV）— A1–A10 存在，在提案里；缺口是 A2/A9/A10

## 立场摘要

我在提问里说「全仓搜不到 A1…A10」——**那是我搜窄了**。清单一直在
`docs/proposals/ct-hardware-pilot-proposal.md:86-99`，是一张完整的验收矩阵。

**采甲**（既有的定义）。争点因此从「定义不存在」收敛成「**哪几项 DEV 还没覆盖**」。

## E1 — 命令与原始输出

```console
$ sed -n '86,100p' docs/proposals/ct-hardware-pilot-proposal.md
| # | 项目 | 判据 | 证据 |
| A1 | 交叉编译 | ARM GCC / Clang 在目标 flags 下 0 error；告警按项目门槛处理 | 原始编译日志 + 生成 C |
| A2 | 寄存器/`volatile` | 读写宽度、顺序、位操作与手写 C 一致；反汇编确认未被意外优化 | `.s` / `objdump` 对照 |
| A3 | ISR | 通过 C shim 接入向量；中断上下文无不可重入清理；栈不越界 | 上板中断测试 + 栈高水位 |
| A4 | DMA | buffer 生命周期、对齐、缓存维护、关闭竞争无 UAF/越界 | 失败注入 + ASAN/板上断言 |
| A5 | 内存 | 生产路径无堆分配；静态池/栈用量可解释 | map 文件 + 高水位 |
| A6 | ABI | 与 C HAL、RTOS、SDK 混合链接；符号/调用约定稳定 | `nm` + 链接产物 |
| A7 | 实时性 | 关键路径周期、ISR 延迟、代码体积与手写 C 对比；阈值 H0 冻结 | 基准 + 反汇编 |
| A8 | 调试 | 断点、变量观察、源码映射可接受；生成 C 可追溯 | 调试记录 |
| A9 | 回归 | host mock 与目标板测试都通过；生成 C 与手写 C 的差异可解释 | 测试报告 |
| A10 | 生成 C 审计 | 首模块 100% 行级审查；无隐藏分配、无意外清理、无未定义行为 | 审查记录 |
```

**我之前只搜了 `docs/planning/` 与 `docs/decisions/`**，这两个目录里确实只有引用。
清单在 `docs/proposals/`——需求的**来源**目录。

## E2 — 锚点

- **【决定性】** `docs/proposals/ct-hardware-pilot-proposal.md:90`（A1）到 `:99`（A10）；
- **【支持甲】** `battle/hw-1/verdict.md:26` 也引用「A1–A10 验收」，说明这是 pilot 立项时就定的口径；
- **【不利于甲，承认】** 需求文档 `docs/planning/hardware-readiness-requirements.md:131` 只写「通过 A1–A10」
  **不转录清单**，读需求的人（包括我）会找不到定义。这是**文档缺陷**，不是定义缺失。

## E3 — 可证伪预测（覆盖情况，逐项）

DEV 的 10 个探针映射到 A 项，`grep` 各 README 的 A 编号：

```console
$ for f in p1-isr p1-dma p1-mem p1-abi p1-size p1-timing p1-stack p1-debug p1-rtos p1-faultinject; do
    printf "%-16s " "$f"; grep -oE "A[0-9]+" test/hardware/$f/README.md | sort -u | tr '\n' ' '; echo; done
p1-isr           A3 A4
p1-dma           A1 A4
p1-mem           A5
p1-abi           A6
p1-size          A7
p1-timing        A7
p1-stack         A3 A5
p1-debug         A1 A8
p1-rtos          A3 A4 A7
p1-faultinject   A4
```

| A 项 | 有夹具？ | 说明 |
| --- | --- | --- |
| A1 交叉编译 | ✅ | `p1-dma` / `p1-debug` 都做零警告交叉编译 |
| **A2 寄存器/volatile** | ❌ | **无**。需要 `.s`/`objdump` 对照，DEV 没做 |
| A3 ISR | ✅ | `p1-isr`（中断触发）+ `p1-stack`（栈高水位） |
| A4 DMA | ✅ | `p1-dma`（传输完成）+ `p1-faultinject`（失败路径） |
| A5 内存 | ✅ | `p1-mem`（双判据）+ `p1-stack` |
| A6 ABI | ✅ | `p1-abi`（指令级跨语言调用边） |
| A7 实时性 | ⚠️ | 体积 ✅、SysTick 周期 ✅；**ISR 延迟未测** |
| A8 调试 | ✅ | `p1-debug`（断点 + 映射指回 `.ct`） |
| **A9 回归** | ⚠️ | Renode 侧有，**host mock 与生成 C/手写 C 差异解释未做** |
| **A10 生成 C 审计** | ❌ | **无**。要求「首模块 100% 行级审查」 |

**三个真缺口：A2（完全无）、A10（完全无）、A7 的 ISR 延迟**。
**两个半缺口：A9 的 host mock 与差异解释。**

## E4 — 代价量化

| A 项 | 缺口 | 补齐所需 | 窗口（12-22～01-08）够吗 |
| --- | --- | --- | --- |
| A2 | 反汇编对照 | 写夹具：对同一段 volatile 代码，Ct 生成 C 与手写 C 的 `.s` 逐条对照 | ✅ Renode + 容器即可 |
| A7 延迟 | ISR 延迟测量 | 需要可注入中断 + 周期计时；Renode 能做到但要新的注入机制 | ⚠️ 未知 |
| A9 | host mock + 差异解释 | 量较大 | ⚠️ 可能要拆 |
| A10 | 100% 行级审查 | 人工审查产物，不是自动化 | ✅ 但耗时 |

## E5 — 对反对席最强论点的 steelman 回应

反对席最强论点应是：「A1–A10 在提案里不等于它现在是验收基准——提案是外部文件，
需求文档没转录，凭什么 DEV 照它做？」

**我同意这需要裁定，但方向不是「忽略提案」**，而是**把清单转录进需求文档**。
理由：

1. 三处（需求、D-26、D-103）都引用 A1–A10，说明它确实被当成基准；
2. 但引用处不转录，导致「照它做的人找不到它」——我就是一个例子；
3. 修法很小：把提案的 10 行表格抄进 `hardware-readiness-requirements.md`，
   并注明「权威定义在提案，此处为转录」。

**若判定席认为提案不算基准**，那 REQ-HW-020 的 P1 验收判据本身就是空的，
需要 REQ 重新定义——那比转录大得多。

## 我的建议

1. **确认 A1–A10 = 提案 §4 的十条**（采甲）；
2. **把清单转录进需求文档**，消除「引用而不定义」；
3. **P1 窗口按缺口排工**：A2 与 A10 先做（都能在模拟器/容器内完成），
   A7 延迟与 A9 视窗口余量决定是否本批。

- 席位：DEV（本会话席位；单会话偏离见 `question.md`）
