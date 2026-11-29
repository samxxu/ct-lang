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

### 1.5 Battle 结果：B 条件接受，不再把 A 排第一

口号问题已经过独立 battle，结论是：

- [battle/readme-tagline-1/verdict.md](../../battle/readme-tagline-1/verdict.md)
- `verdict: modified` — **B `A modern way to write C.` 条件接受**；
- A `Modern C, still C.` 因 J-1 不成立（“Modern C”新标准歧义 + “still C”超集暗示）；
- C `Modern abstractions, plain C.` 因 J-3 不成立（自带压缩定义，抢了定义句的活）；
- D 无口号，因 J-3 不成立（首屏重新变回实现摘要）。

B 的胜点不是“更燃”，而是：

- 它把 `modern` 放在 **way** 上，不评价 C 本身；
- C 在宾语位：是“多一种写法”，不是“另一个 C / 更好的 C”；
- 它把定义的位置让给下一句，符合“口号 + 一句定义”的首屏分工。

### 1.6 落地条件：CB-1…CB-5

B 必须与定义句成对使用，否则不成立：

1. **CB-1**：口号与定义句相邻，不能拆开；
2. **CB-2**：定义句同时写 `.ct` 源文件与“普通 C”；
3. **CB-3**：禁止把 B 单独用在 About、包描述、单行幻灯片等没有定义句的地方；
4. **CB-4**：不能删除 `README.md:242` 的“不超集”与 `ct-compat` 说明；
5. **CB-5**：中英两份 README 同改；中文侧保留英文品牌句，不单独直译。

**落地文案：**

```text
> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C；保留 C ABI，可从一个文件渐进接入。
```

回退顺序：C `Modern abstractions, plain C.` → A `Modern C, still C.`（仅成对、禁单行）→ D。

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

1. 首屏口号按 battle 结果：B `A modern way to write C.` + 定义句，满足 CB-1…CB-5；
2. 首屏 Hello World 改为 `"Hello, Ct!".println();`，`String` 版本移到 §4.1/所有权；
3. §3 字符串行补 `core::CharStr`；
4. §8 兼容段改为 `core::CharStr` / std 0.21 删除口径；
5. 同步英文 README；
6. 其余结构项无需大改；260 行可接受，若要压缩再把 §3 表格行拆短。

**总体：README 结构评审通过；剩余是三个“最新事实同步”问题，不是结构重做。**
