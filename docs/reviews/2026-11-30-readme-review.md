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

## 1. 开篇：从“编译器实现摘要”改成“痛点 + 价值”

当前 L6–12 的开篇是：

> Ct 是一个 **source-to-source 编译器**：…… vtable、`_self` 强转……
> `ct build` 默认以 `--check-level=error`…… Ct 自 v1.0 起不再自称 C 超集……

它没有说错，但顺序和价值都不对：

| 问题 | 后果 |
| --- | --- |
| 先讲“source-to-source”、vtable、`_self` | 读者先看到实现机制，不知道 Ct 为什么存在 |
| 没列 C 的痛点 | 手写 vtable/函数指针/宏、字符串/数组带长度、所有权约定、返回码错误、tagged union + switch——这些才是 Ct 要解决的 |
| 没写差异化 | 为什么不用 C++/Rust/Go？Ct 的答案是：不要求重写、无托管运行时/GC、生成可读 C、保留 C ABI 与渐进接入 |
| 兼容防御占首屏 | “不自称 C 超集”很重要，但应放在兼容性段，不该挤掉第一句价值主张 |
| 首段讲 `--check-level` 开关 | 这是 build 的配置细节，不是语言卖点；放 Quick Start/命令段更合适 |

### 1.1 传统 C 的“啰嗦”具体在哪

“C 缺现代语言能力”如果只写一句，读者没有体感。建议把痛点拆成五类，每类都给出手写成本：

| C 里要手写 | 具体啰嗦在哪 | Ct 对应 |
| --- | --- | --- |
| 接口/多态 | `struct Vtbl` + 函数指针 + `void *self` + 每次强转；新增一种实现要改 vtable 初始化、包装函数和调用点 | `trait` / `impl` / `use`，接口值自动装箱，vtable 由编译器生成 |
| 字符串/数组 | `char *` + NUL 约定；`strlen` / `strdup` / `free` 满天飞；`T *a, int n` 成对传参，切片要手算指针和长度 | `String` / `Str`、`T[]`、`.len`；借用视图零拷贝，边界由类型表达 |
| 所有权/清理 | `malloc` / `free` 顺序、每个错误出口重复 release、`goto cleanup`；漏一条就是泄漏/双重释放 | `own` / `Drop`、`defer` / `errdefer`、`String`/`Box` 句柄；清理边由编译器生成 |
| 错误/ADT | 返回码 + out 参数 + `goto`；`enum tag` + `union` + `switch` + default + 强转，缺穷尽检查 | `Result<T,E>` + `?` + `return err:`；ADT + 穷尽 `match` + S4–S6 模式 |
| 泛型/容器 | 宏、`void *`、每种类型重写一份；动态数组自己 `realloc`、自己维护容量和释放 | 泛型函数/struct/trait 单态化；`Vec` / `Map` / `Option` / `Result` 内置 |

这不是说 C 不好。C 的极简、可预测和 ABI 是优点；问题在于项目变大、实现变多、错误路径变长时，
这些“手写样板”会从一次性成本变成持续维护成本。

### 1.2 建议的开篇

README 开篇不宜把五类全部展开（会变成论文），但应至少用 5 个短句让读者看到痛点：

```text
C 的极简是优点，但项目一大，缺少的现代抽象会变成手写样板：
接口要手写 vtable / 函数指针 / void* 强转；字符串和数组要自己带长度；
所有权与清理靠约定，错误靠返回码和 goto，ADT 靠 tag + union + switch，
泛型与容器靠宏 / void* 或每种类型重写一遍。

C++ / Rust 能提供这些，却通常要求重写代码、引入托管运行时，或把工程锁进新的 ABI。

Ct 选择在 C 之上补一层可读的抽象：trait / impl、泛型、ADT / match、
String / Str、Box / Vec / Map、ref / out、Result / ? 与 defer / errdefer。
它编译成普通 C——没有 VM、GC 或托管运行时；生成物可读、可调试，
能直接链接现有 C 库，也能从一个文件开始逐步接入。

它面向已有 C 工程、嵌入式和资源受限场景，以及希望保留 C ABI、
又不想手写对象/错误/字符串样板的团队。

Ct 不试图做 C 超集，也不声称自己是内存安全语言：
C 的表达式、语句与类型核心按原语法透传，函数式宏、strict C 边界下的直接 #include 等明确不承诺；
C 互操作走显式 shim/manifest，内存问题仍要用审查 / ASan / 测试兜底。
```

要点：

- **第一段讲 C 的痛点**，而且要具体到“手写什么”，不要只写“C 缺现代特性”；
- **第二段讲 C++/Rust 的迁移成本**，说明 Ct 不是“再造一个 C++”；
- **第三段讲 Ct 给什么**（trait/泛型/ADT/String/句柄/错误），再讲“编译成普通 C”；
- **第四段讲给谁**（已有 C 工程、嵌入式、保留 ABI）；
- **兼容性放最后**，“不超集”与“不是内存安全语言”是诚实边界，不是第一印象；
- 把 `ct build --check-level` 移到 Quick Start/命令段，首段不出现配置开关。

英文 README 的对应段落同步重写；英文不是逐字翻译也可以，但四段语义顺序必须一致。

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
