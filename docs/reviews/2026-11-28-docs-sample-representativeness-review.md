# 其他文档样例代表性评审（README 之后）

| 项 | 值 |
| --- | --- |
| 基线 | `4fb7e4e9` |
| 日期 | 2026-11-28 |
| 席位 | REVIEW |
| 范围 | tutorial / guide-for-c-programmers / idioms / patterns / memory-guide / docs README / snippets / spec |
| 结论 | **问题不在所有文档，而在“第一入口”文档。** `tutorial` 与 README 同类，甚至更严重；`guide`/`memory-guide` 的 C 前置是**有意的边界文档**，`idioms`/`patterns` 已是值优先。 |

## 0. 总表

| 文档 | 定位 | 是否先教 C 指针 | 判定 |
| --- | --- | --- | --- |
| [README](../../README.md) | 项目首页 | **是**，前两个主样例是 C 边界 | **需重排**（见独立报告） |
| [tutorial](../tutorial.md) | 新用户教程 | **是**，前 250 行是 HTTP/C 互操作 | **P0，需重排** |
| [guide-for-c-programmers](../guide-for-c-programmers.md) | 给 C 程序员 | 是，但**读者假设就是 C** | **可接受**，保留 C 对照 + Ct 对照 |
| [memory-guide](../memory-guide.md) | 指针层/逃生层内存指南 | 是，但开头明确“新代码先读 guide” | **可接受**，定位诚实 |
| [idioms](../idioms.md) | 惯用优先级 | 否，值优先；C 互操作在 §11.1 | **合格** |
| [patterns](../patterns.md) | 设计模式 | 否，纯 Ct 例子；C `switch` 只作对照 | **合格** |
| [docs/README](../README.md) | 文档导航 | 无样例 | **合格** |
| [docs/snippets/README](../snippets/README) | 可执行片段 | `0.13` 明确是 C 边界对照 | **合格** |
| [language-spec](../language-spec.md) | 规范 | C 边界例子是规范内容 | **不适用**（不是入门材料） |
| [c-interop-semantics-matrix](../c-interop-semantics-matrix.md)、[c-shim-contract](../c-shim-contract.md) | C 边界文档 | 本来如此 | **不适用** |

## 1. P0：`tutorial.md` 与 README 是同一类问题

### 1.1 前 250 行是 C 互操作，不是 Ct 入门

[tutorial](../tutorial.md)（2502 行）的开头：

- L23 `## 核心范式：字符串起手 → 工厂藏构建 → 对象方法链`；
- L25 立刻声明这是 **C 互操作边界（B-7）**，正文是 `char *`、`.m.ct`、`map trait`、shim；
- L56 第一个代码围栏是 `#include <stdio.h>` + `char *`；
- L252 才到 `## 0. 安装`；
- L279 才到 `## 1. 第一个程序：一个 trait、一个 struct、一次实现`。

**`tutorial` 自称“入门教程”，却先教 C 映射，再教安装和第一个 Ct 程序。** 这和 README 的问题
同源，只是更长：新用户必须读 250 行 C 边界，才看到 `trait`/`String`。

### 1.2 “核心范式”这个标题本身会误导

`## 核心范式` 的样例是：

```c
int status = "https://api.example.com/users"
                 .method("GET")
                 .header("Accept", "application/json")
                 .timeout(3000)
                 .send()
                 .status();
```

这是 **C 映射 + 静态宿主 + 字符串起手** 的组合，不是普通 Ct 的默认写法。标题应改为
“C 互操作：完整路径的宿主链”，或者移到教程后半的 C interop 章；`## 1. 第一个程序` 才是
“核心入门”的起点。

### 1.3 最典型的语法仍然被埋在 300–2400 行

| 语法 | 首次出现 |
| --- | --- |
| `trait` / `impl` / `use` | L279（§1） |
| `String` / `Str` | L2388（§22） |
| ADT / `match` | L2111（§18） |
| 泛型 / 泛型 trait | 中后段 |
| 接口值下标（I2） | L497（§6.1，较早） |
| 常量键折叠（I1） | **没有独立章节** |

`examples/70_const_key_fold` 和 `examples/71_iface_subscript` 是 v1.2 的最新特性；tutorial 只覆盖了
I2，I1 没有样例入口。`§1.1` 的矩阵把 `70` 的 doc 写成 `README —`，tutorial 也未补。

### 1.4 `c` 围栏远多于 `ct` 围栏

`tutorial.md` 中：

```text
```c 围栏：79
```ct 围栏：40
```

但大量 `c` 围栏里是 Ct 扩展（`Vec`、`foreach`、`trait`、`match`、`String`）。这会影响高亮，
也会让读者把 Ct 语法当 C 语法。应统一：

- 纯 Ct 代码 → ```ct；
- 真正的 C 对照/生成 C → ```c，并在段首标注“C 对照”。

### 1.5 教程过长，缺少可导航结构

2502 行、26 个 `##` 章节；开头有“按层阅读”但没有全量 TOC。README 的问题在 tutorial 被放大：
用户不知道该跳到 §22 还是从 §0 开始。至少应加一个章节表，并明确“入门路径”：

```text
安装 → 第一个程序 → trait/接口 → String/Str → ADT/match → 泛型 → 高级/C 互操作
```

## 2. 不需要“去指针”的文档

### 2.1 `guide-for-c-programmers.md`：C 前置是读者契约

[guide-for-c-programmers](../guide-for-c-programmers.md) 的读者假设就是熟悉 C 的 `malloc`/`free`/
指针。它开头的 C 代码不是“错误示范”，而是迁移对照。且 §1.1 已经明确标注“C 对照/不是推荐写法”，
右侧给 Ct 写法。**不应为了“去指针”重写它。**

唯一建议：确保每个 C 块后紧跟对应的 Ct 块，并保留“C 对照”标签；不要把它变成通用入门文档。
它是“给 C 程序员”的专门文档，这个定位是合理的。

### 2.2 `memory-guide.md`：指针层/逃生层，定位清楚

[memory-guide](../memory-guide.md) 开头就写：

> **新代码先读** guide-for-c-programmers；本文保留 `own` / `borrow` / `Drop` 的指针层模型，
> 主要面向逃生层、旧代码与自定义分配器。

因此它先讲 `own Box *b = malloc(...)` 是**正确的**：它讲的就是指针层。需要保留这个前置声明，
不让读者误以为这是默认写法；不需要按 README/tutorial 的标准重排。

### 2.3 `idioms.md`：值优先已经成立

[idioms](../idioms.md) 的正文顺序是所有权 → String/Str → 切片 → ref/out → Result → ADT →
foreach → 堆与指针；§11.1 明确 C 互操作只用于边界。**合格。**

### 2.4 `patterns.md`：纯 Ct 对照

[patterns](../patterns.md) 的代码围栏以 `ct` 为主；`switch (n->kind)` 只作为“改写前”的 C 对照，
正文紧接着给 `match`。**合格。**

## 3. 建议修改（按文档）

| 优先级 | 文档 | 动作 |
| --- | --- | --- |
| P0 | `docs/tutorial.md` | 把 §“核心范式”C 互操作段移到后面的 C interop 章；开头先放安装 + `examples/01_greeter`；前三个例子纯 Ct |
| P0 | `docs/tutorial.md` | 补 I1 常量键折叠小节（链接 `examples/70_const_key_fold`）；I2 已有 §6.1，保留 |
| P0 | `docs/tutorial.md` | 统一 Ct 围栏为 ```ct；C 对照保留 ```c 并标注 |
| P1 | `docs/tutorial.md` | 加 26 章 TOC / 入门路径；2502 行考虑拆成 tutorial + advanced |
| P1 | `docs/guide-for-c-programmers.md` | 保持 C-first 定位；只检查 C→Ct 配对与标签 |
| P2 | `docs/memory-guide.md` | 保留顶部“新代码先读 guide”声明；不重排为入门 |
| — | `idioms` / `patterns` / `docs/README` / snippets | 不改 |

## 4. 判断标准

不要把所有文档都改成“值优先”。按读者契约区分：

- **第一入口**（README、tutorial）：必须先给纯 Ct 的典型语法；`char *` 只能是后面的边界章；
- **C 迁移/逃生文档**（guide-for-c-programmers、memory-guide）：可以 C-first，但必须明确读者假设和
  “这不是默认写法”；
- **规范/边界文档**（language-spec、c-interop、shim contract）：C 代码是内容本身，不应删；
- **惯用/模式文档**（idioms、patterns）：值优先，C 只作对照。

当前真正需要动的是 **tutorial**；README 已另有报告；`guide`/`memory-guide` 的 C 前置不是缺陷，
只要保留清晰的定位声明。

> 本报告只评审，不改文档；`check-docs` 通过。
