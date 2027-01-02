# Claude Proposal：selfhost 编译器全面采纳 ADT / `match`

> **来源**：Claude（外部 proposal，英文原稿存档见
> [2026-12-25-claude-adt-adoption-proposal-en.md](2026-12-25-claude-adt-adoption-proposal-en.md)）
> **配套分析**：[2026-12-25-claude-adt-match-analysis-zh.md](2026-12-25-claude-adt-match-analysis-zh.md)（基线 `e3d240ade`）
> **采纳状态**：**2026-12-25 D-79 合并采纳**（USER 批"同意你的建议，落库吧"）——与
> D-78 已采纳的 antigravity 版 proposal 大面积重叠，裁定**合并而非替代**：
> A1/A3/A5/A6 追加进 Wave 0；W1 与 antigravity Wave 1 试点合并同批；
> NodeView/W3a–d 挂 [LANG-79](../../issues/lang/lang-79-adt-match-ergonomics-wave0.md) 备选窗
> （以 Wave 1 数据为启动条件）；W4 维持缓行；Decision D 取选项 A 的"allow"半版。
> **译注**：①原稿"check-goldens-ast 25/25"为旧数，现基线 33/33；
> ②原稿引用的 spec 6.7.1 PN-12/PN-15 仓内未检得，编号分配时以 REQ 台账为准。

## 0. 目标："全面采纳"的可度量定义

| # | 终态判据 | 现状 | 目标 |
| --- | --- | ---: | ---: |
| G-1 | `selfhost/ct-ast` 中带载荷的变体 | 0 | ≥ 40 |
| G-2 | 绑定载荷值的 match 臂 | 0 | ≥ 150 |
| G-3 | 对未受检 `(T){ .tag = k }` 视图的 match | 63 | **0**（全部走受检转换或类型化视图） |
| G-4 | 对裸 `int` kind 字段的字面量模式 match | 12 | 0 |
| G-5 | 已迁移域中 kind ADT 上的 `_` 臂 | 61 | 0（除非带 lint 可识别的豁免注释） |
| G-6 | `.kind`/`k`/`nk ==/!= X_*` 比较 | 1,570 | ≤ 600（−60%） |
| G-7 | `#define N_*` / `TK_*` / `RT_*` kind 常量副本 | 1,357+ | 每 kind 族单一事实源（即 ADT 本身） |
| G-8 | 手工和类型（`target_kind/a/b/key` 等） | ≥ 1（已知） | 0 |

这些成为**棘轮度量**（Track B），采纳只能前进不能后退。

## 1. 策略一段话

**先修语言，再改政策，然后在棘轮之后迁移。** 关键使能器是我用当前编译器验证过的
**类型化视图（typed view）**模式：一个 `Arena.view(n)` 函数把扁平 `Node` 槽位一次读出，
返回一个**载荷 ADT**（`NodeView.Bin(op, lhs, rhs)`、`NodeView.Var(name)`、…）。
调用方随后用绑定 match 它。arena 布局、节点下标、缓存行为完全不变——"D32"顾虑得到尊重。
而槽位语义从此集中在一个函数里，而不是约 1,100 个调用点。

原型证据（`/tmp/adtprobe/nv.ct`）：编译通过，生成 C 是朴素的 `if (tag == k)` 加字段拷贝，
含 **0 次 retain/release**（载荷非拥有型），结果正确（`42`）。

## 2. Track A：语言与编译器修复（一个 MINOR 阶段）

| 任务 | 交付 | 验证（红先行，T-7） | 工作量 |
| --- | --- | --- | --- |
| A1 | **受检视图转换**：`T.from_tag(int)` 返回 `T`，越界 tag 陷阱（诊断点名 `T` 与值）；`--types` lint 报手写 `(T){ .tag = e }` 视图 | 新 `test/ast/<lang>_from_tag/`：越界用例非零退出 + 固定消息；lint 夹具触发；现状 `tag=99` 静默落末臂（已复现） | M |
| A2 | **内建 `Option`/`Result` 可匹配**：`Option.Some(v)`/`Option.None()`、`Result.Ok(v)`/`Result.Err(e)`，语句 + 表达式 match；含穷尽性；布局与 `?` 不变 | 夹具现状红：`match arm names 'Option', which is not an ADT`（已复现）；绿：穷尽检查、缺臂报错、生成 C 测 `.has`/`.ok` | M |
| A3 | **表达式 match 臂类型统一**：整数字面量臂沿用已确立的类型；ternary 臂类型可推断 | 现状红：`match arm yields 'int', but an earlier arm yields 'long'` 与 `cannot determine the type yielded by this match arm`（均已复现） | S |
| A4 | **复合字面量锐边**：复合字面量内改写 `self`；`return` 复合字面量内补 unit 前缀 | 两条锐边的夹具（登记于 dogfooding §3.5/§3.6）；移除 `Memory.type.ct:434` 与 `Intern.h.ct:179` 的 workaround | M |
| A5 | **lint `match-wildcard-over-kind`**（`ct check --types`；用户 opt-in，**selfhost 开**）：≥ 8 变体的 ADT 上的 `_` 告警，除非臂带 `/* ct: wildcard-ok <reason> */` | 正负夹具；selfhost 运行产出报告（不失败） | S |
| A6 | *（可选，度量门控）* 对 tag 分发 emit C `switch`——当无臂含跳出 match 的 `break`/`continue` | 基准：selfhost 自编译 84 臂分发耗时；**≥3% 更快且 C 保持可读才采纳**；否则记"not adopted"+数据 | M |

**版本影响**：这些是新语言特性，按 6.7 V-1/V-2 收为一个 MINOR bump 阶段。A1 加陷阱、A2 加模式；
用户语料 golden 只在新语法被使用处变化。存量用户程序生成 C 逐字节不变（`check-goldens-ast` 验证）。

## 3. Track D：节点池非目标的正式决策

规划文档以「节点池 `kind` 不改 ADT（D32 布局契约不动）」挡住这项工作。
"D32"是 phase-9 评审注记，不是 `D-xxx` 决策。我提议正式决策，三个选项：

| 选项 | 内容 | 代价 | 建议 |
| --- | --- | --- | --- |
| **A** | 保留 `Node` 布局与 `int kind` 存储。**允许并要求**类型化载荷视图（`Arena.view`）供消费者使用；TIR/LIR 行*可*内嵌 ADT 字段 | 中，渐进；布局与性能不变 | **推荐** |
| **B** | 把 `Node` 本身改成载荷 ADT（每 kind 一个 union） | 高：约 1,100 处槽位访问、arena 分配器、seed 一次扰动 | 现在不做；W3 数据后再议 |
| **C** | 维持现状（仅 int 视图） | 无，但 G-1…G-8 无法达成 | 拒绝 |

决策还应写明：**每个新的 IR "kind" 族必须声明为 ADT；不得新增 `#define X_*` kind 族。**

## 4. Track B：基础设施与棘轮

| 任务 | 交付 | 验证 | 工作量 |
| --- | --- | --- | --- |
| B1 | 扩展 `tools/dogfood_metrics.py`：`match` 拆为 `match_payload`/`match_view`/`match_int`；新增 `payload_variant`/`bind_arm`/`wildcard_kind`/`kind_cmp`/`kind_define`（升/降清单） | `--selftest` 每个新计数加一个红例；刷新基线后 `--check` 绿 | S |
| B2 | kind 编号单一事实源：生成器（或 `lower_kind_check.py` 扩展）从 ADT 声明派生 `N_*`/`TK_*`/`RT_*`，存量副本对照检查，直至 W3 清完 | 变异测试：改一个变体顺序即红 | M |
| B3 | selfhost 门禁以 report mode 跑 A5 lint；计数以 `wildcard_kind`（降）入棘轮 | 报告出现在 `check-all` 输出；+1 即棘轮红 | S |

## 5. Track C：迁移波次（selfhost 重构，用户不可见）

顺序：爆炸半径最小、信号最强优先。每波独立成批：一切片一域、红先行、独立回退（T-1…T-7）。

| 波 | 范围 | 落地形态 | 依赖 | 工作量 |
| --- | --- | --- | --- | --- |
| W1 | TIR 调用目标：`Texpr.target_kind/a/b/key` 加三份 `RT_*` | `CallTarget` 载荷 ADT 字段：`Direct(int fn)`、`Var(int v)`、`Virtual(const char *key, const char *slot)`、`Indirect()`、`Intrinsic(…)`、`Builtin(…)`、`Recipe(…)`；`TModule.type.ct:779` 的字面量 match 变成有名字的穷尽 match | A3 | M |
| W2 | 所有权：`OwnDecision`/`OwnPlaceKind` 加旁挂数据 | 载荷变体（`Move(int var)`、`Release(int temp)`…） | — | M |
| W3a | `NodeView` + `Arena.view(n)`（唯一的槽→字段映射）+ `semantics/` 消费者 | 类型化视图；删除该域 `N_*` 副本 | A1、D | M |
| W3b | `emit/` 消费者（37 match、144 kind 比较） | 同上 | W3a | M ×2–3 切片 |
| W3c | `grammar/` 消费者（205 kind 比较、8 match） | 同上 | W3a | M ×3 切片 |
| W3d | `lir/` + `tir/` 的 AST 读取方 | 同上 | W3a | M |
| W4 | TIR/LIR 行形状：用每 kind 的 `shape` ADT 字段替换通用 `aux/num/text/op` | 先以 W1–W3 数据评估（内存与编译时数字）；go/no-go | W1、W3 | L → 启动前先拆分 |
| W5 | 可失败查找：选定的 `-1`/`int *out` API 改返回 `Option<T>`/`Result<T,E>`，调用方用 `match` | 从符号/类型查找 API 起步 | A2 | 每域 M |

**每波验收（每次相同）**：
- 用户语料生成 C 逐字节不变（`check-goldens-ast`）；`check-ast` 全绿；seed 两轮不动点。
- selfhost 自身发射 C 可变（D-017 第 2 层）。`p88`/emit 尺寸 pin 同提交重定基线，理由写明。
- selfhost 编译时长 ≤ 基线 +3%（5 次运行取中位，原始输出附档）。
- 棘轮：触域的 `payload_variant`/`bind_arm` 上升，`kind_cmp`/`match_view`/`wildcard_kind` 下降；无域变差。

## 6. 门禁与流程适配

1. 狗粮规则中保留"用户语料逐字节不变"；**Decision D 签署后，对 selfhost 内部结构放开"不改布局"**——这就是前份分析定位到的锁（"口径问题，不是执行问题"）。
2. 移除 [dogfooding.md](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md) §4 与 [s8b-remaining-construction.md](https://github.com/samxxu/ct-governance/blob/main/docs/design/s8b-remaining-construction.md) §1 的非目标行，替换为新决策的链接。
3. 更新 spec §4.75 的"过渡拼写"注记：指向本计划，而不是未兑现的"v1.2 Typed IR"承诺。

## 7. 风险与缓解

| 风险 | 缓解 |
| --- | --- |
| seed 扰动与大 diff | 一切片一域；每切片 seed 重生成一次；W3 拆 a–d |
| 视图构造导致编译时回退 | 载荷是普通 int 与指针（原型 0 retain/release）；+3% 预算逐波强制 |
| 10 万行负载下 ADT codegen 暴露更深的编译器 bug | 这是收益（LANG-36 教训）。每个 bug 走常规 issue → fix → PATCH 路径 |
| A2 破坏存量用户代码 | 纯增量：只加模式；布局、`?`、字段访问不变；goldens 证明 |
| 通配 lint 噪音过大 | 用户 opt-in；selfhost 先 report mode，棘轮随后收紧 |

## 8. 粗排期

```mermaid
flowchart LR
  D["Decision D (node-pool policy)"] --> W3a
  A["Track A: language phase (MINOR)"] --> W1
  A --> W3a
  A --> W5
  B["Track B: metrics + lint"] --> W1
  W1 --> W2 --> W3a --> W3b --> W3c --> W3d --> W4{"W4 go/no-go"}
```

Track A、B、D 可并行启动。A3 落地后 W1 即可开始。W4 是基于数据的独立决策。

## 9. 需要用户裁定的事项

1. **Decision D**：选项 A（类型化视图，推荐）、B 还是 C？
2. **A1 语义**：越界 tag **陷阱**（推荐），还是落入强制 `_` 臂？
3. **A6**：纳入可选的 `switch` 发射实验，还是砍掉？
4. **打包**：Track A 作为一个 MINOR 阶段、Track C 各波为**不取 MINOR bump** 的批（类似 PH-8 迁移批）？还是每波独立成阶段？
5. **阈值**：接受 G-1…G-8 目标与 +3% 编译时预算，还是调整？

## 10. 明确不做

- 不改 ADT 内存布局/ABI（§4.73 冻结清单），A2 之外不加新模式语法。
- 本 proposal 内不把 `Node` 存储改成 ADT（选项 B）。
- 不做无收益的强制重写：单 kind guard 的 `if (k == N_X)` 可保留，lint 不告警。
