# selfhost 独有能力自食狗粮分析（Ct 用不用自己的 Ct）

> 中文。REQ 起草 2026-11-30，HEAD `de1a6613`。
> 回答所有者的问题：**如果 CT 自身都不采用 CT 所具备的独特能力，那 CT 代码本身质量就有问题；
> 如果还都是 C 风格代码，那 CT 的优势就是自吹自擂——这方面做一个全面的分析。**
>
> 本文是**现状测量 + 根因判定 + 口径提案**，不改任何 `selfhost/**` 源码。
> 与 [selfhost-oo-refactor-analysis](2026-11-30-selfhost-oo-refactor-analysis.md)（怎么拆）互补：
> 本文管**拆进去的代码用什么范式**；执行载体是 [SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)（v1.3）。
> 历史施工记录见 [dogfooding](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)（S8b，已完成 D1–D6 + R1–R8）。

## 0 结论先行

1. **批评成立（就主线规模而言）**：编译器主线 `selfhost/ct-ast/**` 共 85,585 行，
   去注释实测的独有能力使用是——`String` / `Str` / `Map<` / `Box<` / `new` / `Drop` /
   `foreach` / `into {}` / `?.` / 模板字面量 / `ref`/`out` / `atomic` / 切片 **全部为 0**，
   `Vec<` 仅 9 处（全在 `Symbols.h.ct` 的表行块），`errdefer` 1、`return err:` 3、函子签名 7。
   同期 C 风格信号：`->` 38,981、`char*`/`void*` 5,647、`return NULL`/`return -1` 2,659、
   `#define` 3,142、`ct_*` 运行时直调 3,321、`g_*` 全局 1,617、定长数组 1,630、
   libc 字符串/内存函数 1,987、`else if` 619、`malloc`/`free` 562、`goto` 176、`#include` 222。
2. **但不是"零狗粮"**：S8b 已在三个域真用过 `Vec`/`Result`/`?`/`errdefer`/`match`/函子签名
   （[dogfooding §3.5–§3.8](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)），trait/impl/match 也已成规模
   （47/50/22）。examples（9,366 行）与夹具（25,352 行）里这些能力被密集使用——
   **能力是真的、能用的，只是旗舰代码没有吃**。
3. **狗粮密度对比是难看的量化**：L2 特征使用密度 selfhost ≈ **1.6 处/千行**，
   examples ≈ **35 处/千行**，夹具 ≈ **43 处/千行**——门面代码的独有能力密度是
   编译器自身的 **20 倍以上**；反向指标 `->` 密度 selfhost 455/千行 vs examples 32/千行。
4. **根因不是"不想用"，主要是三道锁**：
   ① S8b 验收口径第一规则是「用户语料生成 C 逐字节不变」，把狗粮化锁死成
   **等价微替换**，范式级改写天然过不了这道口径；
   ② **真实语言缺口**卡住了最有价值的替换点（§4.2：LANG-36 使 `Vec<Node>` 声明即失败、
   模板字面量只出 stdout 而发射器写 `FILE* out`、泛型单态化整体发射导致 C 膨胀、
   match 复合字面量 sharp edge）；
   ③ 少数是**合理工程选择**（arena 节点池、Intern 去重、lib/core 基底，§4.3，应保留）。
5. **质量代价已经兑现过一次**：LANG-36 的两个缺陷（`pop` 误报、声明初始化 UAF）是
   **外部用户**在 `Vec<Node>`/`Map<String,Node>` 上踩出来的——85k 行生产负载从未压测过
   自己的内置容器，这就是"自举不用自身能力"的直接后果，不是假想风险。
6. **处置**：1.2 tag 前不动 `selfhost/**`（goldens/seed/dist 三重成本，与 SH-126 同一裁定）；
   v1.3 把狗粮化**并入 SH-126 每个拆分批次**，新增判据 S10/S11（§6），
   立 `REQ-FMT-1`（模板字面量的非 stdout 出口）为发射器改造的语言前置，
   并把 `REQ-DOGFOOD-1` 基线刷新到本文数据。

## 1 方法与口径

- 范围四组：`selfhost/ct-ast/**`（72 文件 / 85,585 行）、`lib/core/**`（9 / 2,579）、
  `examples/**`（9,366）、`test/**` 夹具（25,352）。
- 每个文件先剥 `//`、`/* */`、字符串/字符字面量外的注释，再按正则计数；
  反引号不是模板字面量语法（spec §4.82 的触发位置是**字符串字面量接收者** `.print`/`.println`
  + 花括号），已按真实语法重测：selfhost / examples 的 `.ct` 源码均为 **0** 处，
  只有 `test/ast/lang32_*.sh` 的内嵌程序在用。
- 局限：正则是近似（如「自由函数」按 `pub` 非方法声明式匹配，含声明行）；
  计数用于**量级对比与趋势棘轮**，不用于逐处定性。复现脚本与原始输出在 `/tmp/dogfood/`
  （一次性，不入库；`precise.py` / `precise2.py`）。

## 2 数据全景

### 2.1 独有能力使用（去注释）

| 能力（spec 节） | selfhost | lib/core | examples | 夹具 |
| --- | ---: | ---: | ---: | ---: |
| trait 声明 / impl 块（§4.55、batch36） | 47 / 50 | 3 / 12 | 81 / 104 | 326 / 308 |
| `match` 块 / 分支（§4.73） | 22 / 920 | 0 | 15 / 70 | 101 / 327 |
| `enum`/ADT 声明（§4.73） | **1** | 0 | 84 | 81 |
| `Vec<`（§4.51） | 9 | 8 | 46 | 237 |
| `Map<` / `Box<` / `new` | **0 / 0 / 0** | 10 / 8 / 0 | 13 / 16 / 1 | 76 / 162 / 24 |
| `String` / `Str`（§4.70） | **0 / 0** | 39 / 39 | 64 / 87 | 249 / 163 |
| `Drop` / `use Drop`（§4.56） | **0** | 9 | 18 | 103 |
| `errdefer` / `return err:` / `?`（§4.58/4.61/4.62） | 1 / 3 / 0 | 0 | 4 / 5 / 0 | 35 / 19 / 1 |
| 可选链 `?.`（§4.65） | **0** | 0 | 2 | 20 |
| `into {}` 接收者块（§4.52） | **0** | 0 | 4 | 41 |
| 模板字面量（§4.82，LANG-32） | **0** | 0 | **0** | 0（仅 shell 内嵌） |
| `ref`/`out` 参数（§4.68） | **0** | 0 | 0 | 0 |
| 函子签名 `(A,B)=>R`（§4.77） | 7 | 0 | 32 | 107 |
| `atomic`（§4.59）/ 切片 `T[]`（§4.69） | 0 / 0 | 0 / 0 | 1 / 0 | 24 / 0 |
| `foreach`（§4.51） | **0** | 0 | — | — |

### 2.2 C 风格信号（去注释）

| 信号 | selfhost | lib/core | examples | 夹具 |
| --- | ---: | ---: | ---: | ---: |
| `->` 指针接收者/成员 | 38,981 | 906 | 301 | 766 |
| `char*`/`void*` | 5,647 | 98 | 134 | 524 |
| `return NULL`/`return -1` | 2,659 | 11 | 6 | 14 |
| `#define` | 3,142 | 0 | 3 | 15 |
| `ct_*` 运行时直调 | 3,321 | 126 | 10 | 198 |
| 定长数组 `[N]` | 1,630 | 10 | 216 | 407 |
| `g_*` 全局 | 1,617 | 0 | 53 | 117 |
| libc 字符串/内存函数 | 1,987 | 14 | 7 | 24 |
| `malloc`/`free`/`realloc`/`calloc` | 562 | 47 | 20 | 150 |
| `static` 顶层 | 658 | 4 | 166 | 206 |
| `else if` 链 | 619 | 9 | — | — |
| `goto` | 176 | 0 | 5 | 26 |
| `#include` | 222 | 19 | 49 | 153 |
| `backend/**` 写流 `fprintf`/`fputs`/`fputc` | 1,421（`backend/emit/` 1,017） | — | — | — |

### 2.3 密度对比（每千行）

| 指标 | selfhost | examples | 夹具 |
| --- | ---: | ---: | ---: |
| L2 特征使用（trait+impl+match+容器+错误糖+函子） | ≈1.6 | ≈35 | ≈43 |
| `->` | 455 | 32 | 30 |
| `char*`/`void*` | 66 | 14 | 21 |

**判读**：编译器主线与门面代码之间不是"风格差异"，是**范式代差**。
examples/夹具证明能力可用，selfhost 证明这些能力在旗舰代码里被系统性回避。

## 3 判定：哪些批评成立、哪些不成立

| 命题 | 判定 | 依据 |
| --- | --- | --- |
| "selfhost 是披着 .ct 的 C 代码" | **大体成立** | §2.2；85k 行里 L2 特征 ≈140 处，且 47 个 trait 中约 2/3 是 SH-94 拆分用的**单实现 trait**（trait 47 : impl 50 ≈ 1:1），是命名空间不是多态 |
| "完全没用自身能力" | **不成立** | match 920 臂是节点分派主力；`Vec<struct Fn>` 等 9 处；S8b 真交付过 `Result`/`?`/`errdefer`/函子（dogfooding §3.5–§3.8） |
| "优势是自吹自擂" | **部分成立** | 能力在 examples/夹具可复现，不是纸面；但**旗舰负载不压测容器/字符串/错误糖**，LANG-36 由外部用户首报即为代价实证（§5.1） |
| "因为 bootstrap 落后所以用不了" | **已过时** | seed 现为 `Generated by ct v1.2.0`（`bootstrap/ct-ast/*.c` banner），v1.2 全部能力对 selfhost 可用；历史上成立过（AGENTS §v0.88：字面 `match` 曾不可写入 ct-ast，v1-PH-0 seed cutover 才解锁） |
| "lib/core 的 C 风格也是问题" | **不成立** | 内置层是能力的实现基底（Z2「标准库只包一层 C」），C 风格是本职 |

## 4 为什么走到这一步（根因）

### 4.1 验收口径把狗粮化锁成"等价微替换"

[dogfooding](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md) §1 规则 1：**用户语料生成 C 逐字节不变**（goldens 25/25），
规则 2：生成 C 只要求可读；§4 非目标：节点池 `kind` 不改 ADT、不为用特性而用。
这套口径保护用户，副作用是**任何改变发射产物或布局的范式改写都先天违规**。
结果 S8b 两轮做完 D1–D6 + R1–R8，`String`/`Map`/`Box`/`Drop` 仍是 0——不是 DEV 偷懒，
是判据只允许"数得清的替换"。这是**口径问题，不是执行问题**。

### 4.2 真实语言缺口（最有价值替换点的硬阻塞）

| 缺口 | 卡住的替换 | 状态 |
| --- | --- | --- |
| **LANG-36**：含 owning 字段 struct 作容器元素，声明即失败（守卫按形状误报） | `Vec<Node>`、`Vec<Symbol>`、`Map<String,Node>` ——即 D2 三大表容器化的正身 | **1.2 tag 前修**（C20，[LANG-36](../../issues/lang/lang-36-owning-aggregate-container-elements.md)） |
| **模板字面量只有 stdout 出口**（§4.82 触发位置 = 字面量接收者 `.print`/`.println`） | `backend/**` 1,421 处（`emit/` 1,017）`fprintf`/`fputs`/`fputc` 写的是 `FILE* out`，一个都替换不了；也不存在把模板变成 `String` 的出口 | **已立卡 [LANG-37](../../issues/lang/lang-37-template-literal-outlet.md)**，所有者 2026-11-30 裁定**进 1.2、tag 前**：D1 = 新增 `.format()` / `.fprint` 方法名，既有字符串语义零改动（`REQ-FMT-1`，见 §6.3） |
| 泛型**整方法体单态化发射** | 每实例化一个 `Vec<T>` 膨胀生成 C/seed 行数（p88 live pin、seed 两轮逐字节） | 未立卡；SH-126 B4 前需实测实例化成本 |
| match sharp edge：复合字面量不进 `self` 重写、`return` 复字面量缺单元前缀 | match 扩展域（R8 已登记，主语须先绑局部） | 已登记（dogfooding §3.5/§3.6），待 emit 修复 |
| Z5 类型检查 opt-in | 大规模范式改写没有编译期安全网，只能靠 cc + goldens 兜底 | 语言既定选择，v1.3 靠 `ct check --types` 加严流程缓解 |
| 容器装不了接口值 / 容器嵌容器（[modern-oo-gap](https://github.com/samxxu/ct-governance/blob/main/docs/modern-oo-gap.md) §0） | 「节点池改 trait 对象」这类真多态路线 | 评估结论，未立项 |

### 4.3 合理选择（应保留，不计缺陷）

- **arena 节点池 + `kind` int**：D32 布局冻结 + 越界语义 + 缓存局部性；dogfooding §4 已列为非目标。
- **Intern 驻留文本**（`const char *text` 指针行）：去重、指针赋值即拷贝，比 `String` 更适合编译器符号文本
  （S1a-0 C2n-2 的设计说明写在 `Arena.h.ct` 的 Node 注释里）。
- **lib/core 的 C 基底**：Z2 约束，本职如此。
- **单线程 `goto` 回滚**（176 处）：部分是解析器回溯的惯用形；`errdefer` 化要有收益才做，不为改而改。

## 5 质量代价（回答"代码质量本身有问题"）

1. **容器缺陷由外部首报**：LANG-36 的误报与 UAF 都是 ct-json 项目用户踩出来的；
   编译器自己 0 使用 `Map`、9 处 `Vec`，85k 行负载没有给内置容器做过一天压力测试。
   **自举不用容器 = 发布面最大的测试缺口**。
2. **手工内存面**：562 处 malloc 系 + 374 处 `free` + 2,659 处 `return NULL/-1`，
   安全网只有 `check-sanitizers`（662 项）与 ASan 抽查；`Box`/`Drop`/`errdefer` 的
   既有能力没有用来缩小这块面。
3. **strict 欠账同源**：222 处 `#include` + 3,142 处 `#define` 与 REQ-STRICT-1（S9，
   全局 strict 迁移，V1 欠账）是同一病灶——selfhost 长期按 C 翻译单元书写。
4. **trait 的伪多态成本**：SH-94 拆分产生约 2/3 单实现 trait，OO 分析报告原型实测
   每个 trait 字段 +8B vptr + 间接调用（S1 原型，51 行 vs 33 行）——用了 OO 的语法，
   没拿到 OO 的收益，还付了运行时代价。这是"老范式搬新文件"的具体形态。

## 6 处置与排期（REQ 口径）

### 6.1 1.2 tag 前：不动 selfhost 一行

与 SH-126 同一裁定：tag 前改 `selfhost/**` 触发 goldens 25/25、p85/p88 pin、seed 两轮、
dist 重出（D1）全套重钉；1.2 只保留 LANG-36（C20）这一处**缺陷修复**性改动。

### 6.2 v1.3：狗粮化并入 SH-126，逐批"换范式"而非"搬文件"

SH-126 每批次（B0–B4）的验收在既有 S1–S9 之外新增两条判据（已同步写入
[SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)）：

- **S10 范式换血**：批次搬移的每个函数，落地形态必须按 OO 分析报告的设计签名改写——
  自由函数→方法、并行数组→行块/`Vec`、`snprintf` 拼名→`ct_internf`/`String`（视 REQ-FMT-1）、
  `else if` 同主语链→`match`、手工回滚→`errdefer`/`?`；
  保留 C 形态的每处必须在批次报告里写明理由（缺口卡号或 §4.3 类）。
- **S11 棘轮指标**：新增 `tools/dogfood_metrics.py`（对齐 `limits_sync.py`/`p88_metrics` 惯例），
  按域输出 §2.1/§2.2 计数并钉基线，**C 风格信号只降不升、L2 特征只升不降**，进 `check-docs`
  同级治理门禁。

### 6.3 立卡

| 卡 | 内容 | 窗口 |
| --- | --- | --- |
| `REQ-FMT-1` / **LANG-37** | 模板字面量的**非 stdout 出口**：`"…{x}…".format()`（唯一模板入口）→ `String`，再由 `Str` / `String` 的 `.fprintln(out)` 纯写出到 `FILE*`；`print`/`println` 回归透传。覆盖 `backend/**` 1,421 处（`emit/` 1,017）`fprintf`/`fputs`/`fputc` 的替换前提；**既有字符串语义零改动、零新增诊断**（D1 裁定，见卡 §2 S0） | **v1.2.0 tag 前**（所有者 2026-11-30 裁定；原排 v1.3 已撤销） |
| `REQ-DOGFOOD-1`（刷新） | 基线从 2026-11-26（59,038 行）刷到本文 HEAD 数据；状态注记「S8b 已做完等价微替换；范式级自食并入 SH-126 hotfix v1.2.5」 | v1.2.5，随 SH-126 批次 |

### 6.4 明确不做

- 不为用特性而用：arena 节点池、Intern、lib/core 基底、单线程解析回溯 `goto` 保持现状（§4.3）。
- 不在 v1.3 前承诺具体行数收益；S11 棘轮只锁趋势。

## 7 关联

- 施工史与旧基线：[dogfooding](https://github.com/samxxu/ct-governance/blob/main/docs/planning/dogfooding.md)、[s8b-remaining-construction](s8b-remaining-construction.md)
- 拆分设计（怎么搬）：[selfhost-oo-refactor-analysis](2026-11-30-selfhost-oo-refactor-analysis.md)、[SH-126](../../issues/selfhost/sh126-selfhost-large-unit-split-backlog.md)
- 能力缺口：[modern-oo-gap](https://github.com/samxxu/ct-governance/blob/main/docs/modern-oo-gap.md)、[LANG-36](../../issues/lang/lang-36-owning-aggregate-container-elements.md)、[LANG-32](../../issues/lang/lang-32-variadic-methods-and-print-template.md)
- strict 欠账：REQ-STRICT-1（[requirements-pool](../planning/requirements-pool.md)）、[strict-include-audit](https://github.com/samxxu/ct-governance/blob/main/docs/planning/strict-include-audit.md)
- 发版链：[s10-closeout](../phases/v1-PH-2/s10-closeout.md) §13（C20/D1/D3）
