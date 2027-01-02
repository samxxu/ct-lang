# ISR / DMA / Cache 失效矩阵（REQ-HW-023）

> 中文 · 硬件边界需求
>
> **适用对象**：在 Ct 里写中断服务程序、DMA 通道、需要与 Cache/MPU 打交道的固件。
> **不覆盖**：Ct 语言本身（见 [语言规范](language-spec.md)）、Pico 上板流程
> （见 [Pico 硬件开发示范](pico-hardware-guide.md)）。
>
> **一句话**：ISR 入口、DMA buffer 生命周期、Cache/MPU 维护、内存屏障，
> **仍由 C/汇编与驱动设计负责**。Ct 的 `own` / `Drop` **不单独承担**这些语义。

---

## 0 为什么 Ct 不管这些

Ct 的所有权模型是**单线程、顺序执行**的心智模型：一个 `own` 值在作用域结束时 `Drop`。
中断打破了这个前提——ISR 可以在主流程持有某个值的**任意时刻**抢占它。

因此：

| Ct 保证 | 在 ISR/DMA 场景下的状态 |
| --- | --- |
| `own` 值在作用域末 `Drop` | ✅ 主流程成立；ISR 看不到主流程的局部 `own` |
| 借用不越出作用域 | ⚠️ ISR 可能看到**已被 Drop** 的全局 buffer（Ct 不建模） |
| 无隐藏分配 | ✅ 成立，但 **ISR 里仍然不该分配**（见 §2） |
| 无数据竞争 | ❌ **不建模**——Ct 不分析中断上下文 |

**结论**：Ct 帮你写好顺序逻辑；**并发正确性由你负责**。

---

## 1 失效矩阵

下面每一条都是「Ct 不拦、必须自己做」的地方。**逐行核对，不要跳**。

### 1.1 ISR 入口

| # | 失效模式 | 症状 | 必须由谁负责 |
| --- | --- | --- | --- |
| I-1 | ISR 里调用可能**分配**的 Ct 函数（`String::to_string`、容器 `put`、`concat`） | 堆在中断上下文被改写 → 主流程的分配器状态损坏 | 设计：ISR 只做标记，处理放到主循环 |
| I-2 | ISR 里调用可能**清理**的 Ct 函数（`release`、`Drop`、容器 `release`） | 释放了主流程正在用的对象 → UAF | 设计：ISR 不持有所有权 |
| I-3 | ISR 与主流程**共享可变全局**且无 `volatile` / 无临界区 | 编译器把访问提到循环外 → 读到陈旧值 | 代码：`volatile` + 关中断/自旋锁 |
| I-4 | ISR 栈超出分配的栈空间 | 静默踩坏相邻内存 | 链接脚本 + **栈高水位实测**（见 A3） |
| I-5 | ISR 里调用不可重入函数（`printf`、`malloc`、某些 SDK 辅助） | 偶发死锁/损坏 | 设计：白名单式约束 ISR 可调用的函数 |

### 1.2 DMA buffer 生命周期

| # | 失效模式 | 症状 | 必须由谁负责 |
| --- | --- | --- | --- |
| D-1 | DMA 仍在读/写时 buffer 被 `Drop` / `release` | DMA 写入已释放内存 → 堆损坏 | 设计：DMA 完成中断后再释放 |
| D-2 | 传 Ct `own` 值的**内部指针**给 DMA，Ct 不知道被外部持有 | 主流程 Drop 后 DMA 仍在用 | 设计：DMA buffer 用 **raw / 静态**存储，不经 `own` |
| D-3 | buffer 对齐不满足外设要求（如 4 字节、cache line 对齐） | 传输错位或部分失败 | 代码：`alignas` / 链接段属性 |
| D-4 | 传输期间 buffer 被主流程改写 | 数据错乱 | 设计：单生产者单消费者 + 明确的所有权移交点 |
| D-5 | 关闭通道时仍有在途传输 | 残留事务写坏后续 buffer | 代码：abort + 等待 busy 清零 + 状态复核 |

### 1.3 Cache / MPU

| # | 失效模式 | 症状 | 必须由谁负责 |
| --- | --- | --- | --- |
| C-1 | CPU 写了 buffer，DMA 读之前**未 clean** cache | DMA 读到旧数据 | 代码：`clean_dcache_range` |
| C-2 | DMA 写了 buffer，CPU 读之前**未 invalidate** cache | CPU 读到脏 cache 行 | 代码：`invalidate_dcache_range`（注意：只 invalidate 未被 CPU 写过的区域，否则丢数据） |
| C-3 | invalidate 的范围**覆盖了主流程正在写的相邻变量** | 静默丢写 | 代码：cache line 对齐 + 隔离热变量 |
| C-4 | MPU 区域配置与 DMA 访问冲突 | 总线错误 / HardFault | 设计：MPU 区域规划 |
| C-5 | 双核（RP2040）下两个核的 cache 视图不一致 | 读到对端未刷新的数据 | 代码：核间同步原语 |

### 1.4 屏障与可见性

| # | 失效模式 | 症状 | 必须由谁负责 |
| --- | --- | --- | --- |
| B-1 | 写外设寄存器后无屏障，后续写被重排 | 配置未生效 | 代码：`__DSB()` / 编译器屏障 |
| B-2 | 关中断后仍在 `volatile` 之外访问共享数据 | 优化器重排 | 代码：`volatile` + 屏障配对 |
| B-3 | 中断标志清除时机不对（清了还没读完数据源） | 丢中断 / 中断风暴 | 代码：先读数据再清标志 |

---

## 2 ISR 可调用函数的三条硬规矩

REQ-HW-023 的第三条验收是「ISR 不调用可能分配/清理的 Ct 函数」。落到可执行的判据：

1. **不分配**：ISR 内不出现 `String` 构造、`to_string`、`concat`、容器 `put`，
   以及任何会触发 `malloc` 的路径。
2. **不清理**：ISR 内不出现 `release`、`Drop`、容器 `release`；不交出 `own`。
3. **不阻塞**：ISR 内不出现 `sleep_ms`、`for` 等锁、`stdio_puts`（在 CDC 上可能阻塞）。

**推荐形态**（ISR 只做最小工作）：

```ct
volatile int g_tick;

void on_timer_irq(void)
{
    g_tick = g_tick + 1;      /* 一个 volatile 写，仅此而已 */
}
```

主循环里消费 `g_tick`，所有分配与释放都在**非中断上下文**完成。

---

## 3 验收状态（诚实记录）

REQ-HW-023 的三项验收：

| 验收项 | 状态 | 说明 |
| --- | --- | --- |
| 文档列失效矩阵 | ✅ **本文** | 1.1–1.4 四张表 + §2 三条硬规矩 |
| pilot P1 的 A3 通过（ISR 上板中断测试 + 栈高水位） | 🟡 **模拟器侧通过** | 2026-12-19：`p1-isr`（SysTick）、`p1-nested`（SysTick 抢占 IRQ0）、`p1-stack`（栈高水位 24B）在 Renode 通过；真板未跑 |
| pilot P1 的 A4 通过（DMA 失败注入 + ASan/板上断言） | 🟡 **模拟器侧通过（部分）** | 2026-12-19：`p1-dma`（DMA→USART2 payload）、`p1-faultinject`（失败注入）在 Renode 通过；close-race/alignment/cache 不在当前 STM32F4 模型覆盖范围 |
| ISR 不调用分配/清理函数 | ⚠️ **部分** | 本文件给了判据（§2），但**尚无机械门禁**检查代码是否违反；见下 |

### 为什么还不是完整的真板 P1

A3/A4 属于 pilot **P1**（[提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-hardware-pilot-proposal.md) 的 H3/H4 工作项），
需要：

- A3：板上中断源 + 栈高水位测量（如填充栈后扫描水位线）；
- A4：DMA 通道 + 可控失败注入（中止传输、对齐错误），并用 ASan 或板上断言验证。

2026-12-19 P1 Renode 窗口提前启动，`test/hardware/p1-*` 给出了模拟器侧证据；
真板 P1 仍按 D-31/D-51 的“特定条件、USER 提出再测”处理，本文不把模拟器结论写成
真板已验或整项 verified。close-race/alignment/cache 在当前模型不可构造，留待真板或
更强的 DMA/cache 模型，不在模拟器里硬写假用例。

### §2 的三条规矩可以被机械检查吗

可以，但需要一个门禁：扫描 ISR 函数体（`on_*_irq` / `*_isr` / `*_handler` 命名约定，
或显式 `ct-irq` 标注），拒绝其中的分配/清理/阻塞调用。**本仓尚未实现此门禁**——
在没有它之前，§2 只是人工审查清单。

---

## 4 与其它文档的关系

| 文档 | 关系 |
| --- | --- |
| [语言规范 §4.53](language-spec.md#453-可选类型检查-ct-check---typesphase-32) | Ct 类型检查的能力边界（REQ-HW-022）；本文是它在**并发/硬件**维度的延伸 |
| [Pico 硬件开发示范](pico-hardware-guide.md) | 上板流程、USB CDC、构建与烧录 |
| [C Shim 契约](c-shim-contract.md) | ISR 如何经 shim 接入向量表（`<base>.shim.h` 的写法） |
| [pilot 提案](https://github.com/samxxu/ct-governance/blob/main/docs/proposals/ct-hardware-pilot-proposal.md) | A3/A4 的原始定义与 H3/H4 工作项 |

- 文档：DEV（2026-12-17，依 REQ-HW-023；A3/A4 未做，原因见 §3）
