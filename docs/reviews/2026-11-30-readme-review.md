# README 重新评审（2026-11-30）

| 项 | 值 |
| --- | --- |
| 基线 | `afb9efe0` |
| 日期 | 2026-11-30 |
| 席位 | REVIEW |
| 对象 | [README.md](../../README.md)（260 行）、[README.en.md](../../README.en.md)（260 行） |
| 范围 | 只评审，不改 README |

## 0. 结论

**这一版已经合格，结构问题基本解决。** 不再是上一版“600 行 showcase 埋住 Quick Start”的形态：

- 260 行，TOC 完整；
- 顶层 `##`，Quick Start 在 L37；
- Showcase 前三个是纯 Ct（trait/String、ADT/match、泛型）；
- C 互操作移到 §7 高级节；
- 英文镜像同为 260 行，结构同步；
- docs map、生态/工具、兼容性、构建/测试/贡献、许可都在。

剩余问题不是“结构不合理”，而是**几个最新事实与首屏样例还没跟上 LANG-33/D-036**。

| 维度 | 分 | 说明 |
| --- | ---: | --- |
| 结构/导航 | 4.5 | TOC、h2、Quick Start 前移、Showcase/高级节分层都成立 |
| 首屏样例 | 3.0 | Hello World 仍用 `String` + `release`，没有用已落地的 core `CharStr` |
| 最新特性同步 | 3.5 | 缺 `core::CharStr` 的零 import 字符串入口；§8 兼容段仍是旧改名口径 |
| 语言项目完整性 | 4.0 | requirements/状态/生态/工具/贡献/安全都有；可再补一点平台/安装细节 |
| 双语一致性 | 4.5 | 中英同为 260 行、同结构，check-docs 的 EN 链接通过 |

## 1. 开篇保持短，把“痛点的细节”放到 §1

你说得对：开篇不该再扩成五段。**开篇只负责“一句话价值主张 + 一句痛点”，细节放 §1「Ct 是什么」。**

当前 L6–12 的问题不是长度，而是内容分配：

- 先讲 `source-to-source`、vtable、`_self`，像编译器实现摘要；
- `--check-level` 是构建配置，不该占语言第一印象；
- “不自称 C 超集”是兼容性边界，应该留给 §8；
- C 的痛点没有出现，读者不知道 Ct 为什么存在。

### 1.1 建议的开篇（保持约 4 行）

```text
C 的极简是优点，但现代抽象往往变成手写样板：接口要 vtable，字符串/数组要带长度，
所有权与错误要约定，ADT 要 tag + union + switch，泛型/容器要宏或 void*。
Ct 把这些能力——trait / impl、泛型、ADT / match、String / Str、Box / Vec / Map、Result / ?——
补到 C 上，再编译成可读、无托管运行时的普通 C；保留 C ABI，也能从单个文件渐进接入。
```

这一版只保留：

- **C 的痛点**：一句列出“手写样板”的五个方向；
- **Ct 的答案**：一句列能力，一句说“编译成普通 C、保留 ABI、渐进接入”；
- **不出现**：`source-to-source`、vtable、`_self`、`--check-level`、C 超集声明。

英文 README 同步为等长的两段，不要逐字硬译。

### 1.2 细节应该放 §1「Ct 是什么」

§1 现在只有 2 行 + 2 个 bullet，信息量偏少；把“C 的税”放在这里最合适。建议 §1 改成：

```text
## 1. Ct 是什么

Ct 是一个 source-to-source 编译器，目标不是取代 C，而是把 C 缺少的现代抽象补上：
用 trait / impl / use 描述行为，用 String / Str、切片、ref / out、Box、ADT / match 写日常代码，
再把这些展开成可读的普通 C。

### 1.1 传统 C 的税

| 在 C 里要手写 | 具体成本 | Ct 的对应 |
| --- | --- | --- |
| 接口 / 多态 | struct Vtbl + 函数指针 + void *self + 强转；每加一个实现都要改 vtable 和包装 | trait / impl / use，vtable 自动生成 |
| 字符串 / 数组 | NUL + strlen / strdup / free；T *a, int n 成对传；切片手算指针 | String / Str / T[]，.len 与借用视图 |
| 所有权 / 清理 | malloc/free 顺序、每个错误出口重复 release、goto cleanup | own / Drop / defer / errdefer，清理边生成 |
| 错误 / ADT | 返回码 + out 参数 + goto；tag + union + switch + default，缺穷尽检查 | Result/?/errdefer；ADT + 穷尽 match |
| 泛型 / 容器 | 宏、void*、每种类型重写；realloc / capacity / 元素释放自己维护 | 泛型单态化；Vec / Map / Option / Result |

C 的极简、可预测与 ABI 是优点；问题在于项目变大后，这些手写样板从一次性成本变成持续维护成本。
Ct 不试图消除 C 的边界，只是把日常抽象、字符串、所有权和错误路径的样板收进语言。

### 1.2 取舍

- **不是 C 超集**：C 核心透传，但函数式宏、strict C 边界下的直接 `#include` 等不承诺。
- **不是内存安全语言**：它减少样板和约定负担，不替代审查 / ASan / 测试。
- **保留 C ABI**：生成物是普通 C，可链接现有 C 库，也能从一个文件渐进接入。
```

这个 §1 约 30 行，会把 README 从 260 行带到约 285 行，仍低于 300；如果不想变长，可压缩 §3 的能力表
（§1 已承担“为什么”，§3 可只留一行能力索引）。

### 1.3 位置映射

| 内容 | 放哪 |
| --- | --- |
| C 的痛点一句话 | 开篇 L6，约 4 行 |
| 五类手写成本的细节 | §1.1 表格 |
| Ct 的能力清单 | §1.2 短列表，§3 保留索引 |
| 不是 C 超集 / 不是内存安全 | §1.2 或 §8，不要占开篇 |
| `ct build --check-level` | §2 快速开始 / §9 命令段 |
| C 互操作细节 | §7 高级节 |

### 1.4 结论

**开篇保持现在的“大小”，只换内容：把实现摘要换成“痛点一句话 + Ct 一句话”。**
**详细解析放到 §1，不放在 title 下面。** 这样既不打散首屏节奏，也不会让 README 为了讲清楚而变成长文。

### 1.5 口号 “Modern C, still C.” 的评估

**作为副标题/口号：合适，8/10。** 它短、对称、有记忆点，准确传达了“现代抽象 + 仍是 C 生态”的定位；
放在 `# Ct — C with Traits` 下方，比一上来写 `source-to-source` 更有吸引力。

**作为开篇第一句、且没有下一句限定：不够合适，5/10。** 风险有三个：

1. **“Modern C”已有歧义**：C11/C17/C23 也被称为 modern C，读者可能以为这是新的 C 标准；
2. **“still C”容易被读成 C 超集/源码全兼容**：但 Ct v1.0 起明确不承诺 C 全集，strict 边界下
   `#include`、函数式宏都不接受；
3. **口号不等于价值主张**：它没有说 trait/泛型/ADT/String/所有权/错误这些 Ct 具体给了什么，
   也没有说“编译成普通 C、保留 ABI、渐进接入”。

### 1.6 建议的用法

保留口号，但让它当“钩子”，下一句立刻给出定义：

```text
> **Modern C, still C.**

Ct 把 trait / impl、泛型、ADT / match、String / Str、所有权句柄与 Result / ? 
带到 C 上，再编译成可读的普通 C；保留 C ABI，可渐进接入，不引入托管运行时。
```

然后 §1.2 或 §8 明确：

```text
“still C” 指 C ABI、C 生态和生成物仍是普通 C，不表示 C 超集；
C 核心透传，但函数式宏、strict C 边界的直接 #include 等不承诺。
```

如果不想在首屏出现“不是超集”的限定，至少要把口号放在**副标题**而不是**第一句定义**，
让紧随其后的定义句承担“不是 C 超集”的澄清；不要把口号单独留在首屏。

备选口号（更精确但不如原句有记忆点）：

- `Modern abstractions, plain C.`——直接说“抽象 + 普通 C”；
- `C with traits, compiled back to C.`——更准确，但更长；
- `Modern C, still C.` 保留为 brand line，定义句补足事实。

**结论**：口号可以用，但必须“口号 + 一句定义”成对出现；不能把口号当成完整开篇。

### 1.7 对 “A modern C way, a better C way” 的评估

**结论：不建议用这个替代 “Modern C, still C.”。** 它的问题比原口号更多：

| 维度 | 问题 |
| --- | --- |
| 语法/节奏 | `A modern C way` 少了介词/动词，像半句；`a better C way` 与前半句不平行（一个说现代，一个说更好） |
| 语义 | “a better C way” 是主观比较，容易被读成“比 C 更好 / 替代 C”，与 Ct 保留 C ABI、渐进接入的定位相冲突 |
| 范围 | 仍然没有说 trait/泛型/ADT/String/所有权/错误，也没有说“编译成普通 C” |
| 风险 | 对 C 用户，“better C” 有贬低意味；对一个建立在 C 之上、明确不称 C 超集的项目，这句话会把关系讲反 |
| 记忆点 | 两句都像广告词，但没有 “still C” 那种“保留 C 生态”的清晰对照 |

如果确实想用 “way”，更自然的写法是：

- `A modern way to write C.`——语法通顺，但仍需下一句解释 Ct 是什么；
- `Modern abstractions, plain C.`——最精确，直接说“现代抽象 + 普通 C”；
- `C with traits, compiled back to C.`——最准确，但更长，适合副标题而非口号。

**推荐排序：**

1. `Modern C, still C.`（品牌句）+ 一句定义；
2. `Modern abstractions, plain C.`（更精确的替代）；
3. `A modern way to write C.`（如果一定要用 way）；
4. `A modern C way, a better C way`（不建议）。

关键不是“哪个更燃”，而是口号必须让读者知道三点：**Ct 给现代抽象、产物仍是普通 C、保留 C ABI**。
“better C”没有增加信息，只增加了争论。

## 2. P1：Hello World 还没用上 core `CharStr`

当前首屏：

```ct
// shape: Hello World；完整样例（trait + String + 工厂）见 §4
int main(void)
{
    String msg = "Hello, Ct!";
    msg.println();
    msg.release();
    return 0;
}
```

这仍然正确，但已经不是最短、最有代表性的写法。LANG-33 / D-036 已把 `CharStr` 放进 `lib/core`，
`print()` / `println()` 在 `char *` 上零 import 可用；当前 main 实测：

```console
$ ct build /tmp/hello.ct -o /tmp/hello && /tmp/hello
Hello, Ct!
```

建议首屏改成：

```ct
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

- `String` + `release()` 的版本移到 §4.1 或“所有权”小节，用来解释 owning；
- 不要写 `import std::str::CharStr;`：`CharStr` 已迁入 core，std 0.20 的单元只是迁移窗口，
  std 0.21 删除；
- 首屏无需 `ct get ct/std`，因为 `CharStr` 是内置层；std 留在 §6 生态段展示。

## 3. P1：§8 兼容段仍是旧改名口径

当前 §8 写：

```text
std::str::String → std::str::CharStr、lib/std → lib/core 的迁移/弃用窗口……
```

这漏掉了 2026-11-29 的新事实：

- `CharStr` 已迁入 `core`，零 import；
- `std::str::CharStr` 只在 std 0.20 迁移窗口存在，core 优先并 warn，std 0.21 删除；
- 规范拼写是 `core::CharStr`。

**建议**改为：

```text
std::str::String → std::str::CharStr（std 0.20）→ core::CharStr（v1.2 起零 import）；
std 0.21 删除包内 CharStr。
```

否则读者会以为 `CharStr` 仍是 std 包入口，且会遗漏 std 0.21 的删除窗口。

## 4. P1：§3 字符串能力没有列 `CharStr`

§3 的“字符串”行只有：

```text
String / Str / print / println
```

没有 `CharStr`（`char *` 宿主映射，零 import）。这是 LANG-33 的核心增量，也是首屏想展示的能力。
建议改成：

```text
String 拥有 / Str 借用 / core::CharStr 的 char * 宿主映射，
print() / println() 零分配；NUL 与 len 两族语义分开
```

并明确 `CharStr` 是 NUL 终止、`Str` 是按 `len` 写全字节。

## 5. P2：其他小项

- README 260 行，略高于之前建议的 180–240，但已低于 G4 的 300 行上限；可接受。
- 几处表格行很长（§3 的 capability 行），不影响正确性，但可读性一般。
- §9 已覆盖 8 道门禁、`check-docs`、`check-warnings`、feature matrix、seed；很好。
- §1 的“ADT/match 见 §4.73；ADT 见 §18；kind 判别见 §6”略重复，可压缩成一句。
- 英文 README 与中文结构一致；修改上述三处时需同步 `README.en.md`。

## 6. 保留的优点

1. **结构正确**：TOC、Quick Start 前移、Showcase 与 C 互操作分层。
2. **样例纯 Ct 优先**：§4.1/4.2/4.3 不再先教 `char *`/shim/C 边界。
3. **生态可见**：§6 明确 `ct-pkg`/`std`/`ct-vscode`/dist，不再把 std 藏起来。
4. **贡献/安全入口**：§9 有 issue、邮件、门禁命令。
5. **双语镜像**：260 行对齐，check-docs 的 EN 结构校验通过。

## 7. 结论与建议顺序

1. 首屏 Hello World 改为 `"Hello, Ct!".println();`，`String` 版本移到 §4.1/所有权；
2. §3 字符串行补 `core::CharStr`；
3. §8 兼容段改为 `core::CharStr` / std 0.21 删除口径；
4. 同步英文 README；
5. 其余结构项无需大改；260 行可接受，若要压缩再把 §3 表格行拆短。

**总体：README 结构评审通过；剩余是三个“最新事实同步”问题，不是结构重做。**
