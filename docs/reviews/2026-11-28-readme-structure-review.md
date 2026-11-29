# README 全面评审：结构 + 样例代表性

| 项 | 值 |
| --- | --- |
| 基线 | `22bc8380` |
| 日期 | 2026-11-28 |
| 席位 | REVIEW |
| 对象 | [README.md](../../README.md)（727 行）、[README.en.md](../../README.en.md)（103 行） |
| 范围 | 只评审，不改 README；不涉及实现 |

## 0. 结论

**内容强，但结构和样例选择都不合格。**

上一版评审只盯“Quick Start 太靠后”，漏掉了更根本的问题：**README 的样例没有先展示 Ct 最典型、
最有特色的语法，反而把 `char *` 这种不鼓励的 C 互操作写法放在最前面。** 这会让读者先形成
“Ct 是 C 加 trait，指针还是日常写法”的错误第一印象。

总体评分：

| 维度 | 分 | 判断 |
| --- | ---: | --- |
| 内容真实性 | 4.0 | 大量实测、`// source:` 纪律好、C 边界说明诚实 |
| **样例代表性** | **1.5** | 前两个主样例是 C 边界；最有特色的 trait/String/ADT/泛型被埋到后面 |
| 首屏/第一印象 | 1.5 | 首屏先出现 `char *`、`.m.ct`、shim、`--c-boundary=allow` |
| 信息架构 | 2.0 | 600 行 showcase 在 Quick Start 之前；无 TOC；顶层用 `###` |
| 快速开始 | 2.5 | 安装命令在 L622；L0 回退路径失效；首个样例不是 Hello World |
| 语言项目完整性 | 2.0 | 缺 requirements、平台、生态/工具、贡献、状态/稳定性 |
| 双语一致性 | 1.5 | 英文 103 行，内容与中文不同且已过期 |
| 可维护性 | 2.5 | 章节号 0.1–0.13 已断号，内容持续追加 |

**最重要的三条修改：**

1. **前三个样例必须是纯 Ct**：trait/`impl`、`String`/`Str`、ADT/`match`（或泛型）；
2. **把 Quick Start 移到 Showcase 之前**，Hello World 用 `examples/01_greeter`；
3. **把 C 互操作（`char *`、`.m.ct`、shim、`--c-boundary`）移到专门的高级章节**，不要放在首屏。

## 1. P0：样例选择把 C 边界当成了 Ct 的第一印象

### 1.1 前两个主样例都不是典型 Ct

| 小节 | 内容 | 问题 |
| --- | --- | --- |
| §0.1（L32） | HTTP 链、静态宿主 | 第一个代码块是 `// shape:` 的**非可运行目标形态**；正文大量 `char *`、`.m.ct`、shim、C 边界 |
| §0.2（L64） | `char *` 上的 `split_once` | 这是 std 对 C 字符串函数的映射（`CharStr`），不是 `String`/`Str` 的日常写法 |
| §0.3（L82） | trait/impl/Vec/foreach | 第一个真正纯 Ct 的代表样例，已经到 L82 |
| §0.5（L149） | String/Str | 到 L149 才出现 `String`，而且样例仍用 `msg.cstr()`（见 §1.2） |

`README.md` 的 `char *` 主要出现在 §0.1、§0.2、§0.11、§0.13（4/13 个 showcase 子节），
但它们是**最前面两个**和**最明确的边界段**；再加上开头 B-7 警告，读者先看到的不是语言，
而是“哪里必须用指针”。

### 1.2 最典型的 Ct 语法被埋在 80–500 行之后

| 典型语法 | README 首次出现 | 问题 |
| --- | --- | --- |
| `trait` / `impl` / `use`、接口值 | L82（§0.3） | 首个纯 Ct 样例仍使用 `printf`；没有 Hello World 级别的 trait 示例 |
| `String` / `Str` / `print` / `println` | L149（§0.5） | 样例用 `printf("%s", msg.cstr())`，与“零分配 `println`”背道而驰 |
| ADT `enum` + 穷尽 `match` | L185（§0.5.1） | 在 String/Box/ref 之后 |
| 泛型 / 泛型 trait / 约束 | L246（§0.7） | 在 C 边界、String 之后 |
| S4/S5/S6 模式 | L501（§0.12） | 接近文末 |
| 常量键折叠 / 接口值下标（I1/I2） | **README 未覆盖** | 最新特性只在 `examples/70`、`examples/71`；矩阵 26 行还写 `README —` |

`examples/01_greeter` 才是理想的第一个样例：`trait Greeter`、`use Greeter`、`String` 字段、
`impl`、工厂、两个调用，**没有 `char *`**；但 README 只在 Quick Start 命令行里提了一次，
没有展示它，也没有展示输出。

### 1.3 `String` 示例自己用了不鼓励的 `cstr()` + `printf`

`README.md:174` 附近：

```ct
String msg = greet(who.as_str());
printf("%s\n", msg.cstr());
msg.release();
```

这里的问题不是“能不能跑”，而是**示范了错误的默认写法**：

- D-030 已提供零分配 `msg.println()`；README 却在“String/Str”主样例里用 `cstr()` + `printf`；
- `cstr()` 会分配一份 NUL 结尾的 C 字符串，示例没有 `free` 这份分配，语义上也不干净；
- 读者会以为 Ct 的 String 仍要回到 C 字符串才能输出；这正是 C 边界文案想避免的误解。

**这一处应改为：**

```ct
String msg = greet(who.as_str());
msg.println();
msg.release();
```

并把“需要 `cstr()` 的 C 函数”留给 §0.13 的 C 互操作段。

### 1.4 其他“不典型/不干净”的样例点

- §0.1 是**非可运行 shape**，却承担“第一个完整样例”的位置；
- §0.8 的可选链用 `struct Cell *` 而不是 `Box<Cell>`；虽然正文说明 Box 可选链未开放，但仍在展示指针；
- §0.11 `map` 绑定是 C 实例绑定，放在普通 showcase 中过早；
- §0.13 是**应该保留的 C 边界对照**，但它已经是全文最清楚的“不要照抄”说明——说明 C 边界内容本身有价值，
  只是位置不对，不应成为普通用户的第一课。

### 1.5 样例代表性的验收建议

新增/重排后的 README 前三个可执行样例应满足：

- 单文件、可直接 `ct build`、有期望输出；
- 不含 `char *` / `->` / `malloc` / `--c-boundary=allow` / `.m.ct` / shim；
- 至少覆盖：trait/接口值、`String`/`Str`、ADT/`match`（或泛型）；
- 推荐顺序：
  1. `examples/01_greeter`（trait + String + 工厂）；
  2. `examples/53_match_adt`（ADT + 穷尽 match）；
  3. `examples/0.7` 或 `examples/0.10` 的泛型/约束最小片段。

C 互操作样例移到 `C interoperability` 高级节；`examples/70`/`71` 作为“最新特性”链接，
即使不在 README 内联，也应在 Showcase 末尾列出。

### 1.6 关于“更短的一行 Hello World”

`"Hello, Ct!".println()` 看起来更短，但**在 v1.2 不是合法语句**。字符串字面量的静态类型仍是
`char *`；`println` 是 `Str` / `String` 的方法，`char *` 没有这个方法。最小复现：

```ct
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

```console
$ ct build /tmp/lit_print.ct -o /tmp/lit_print
/tmp/lit_print.ct:3:1: error: no method 'println' for type 'char *'
```

**首屏应该展示 std，而不是把 std 藏起来。** 标准库是这个产品的核心包；`CharStr` 是
`char *` 的**纯静态映射**：调用点直接展开成 shim 里的 `static inline` 函数，没有 vtable、
没有装箱、没有分配。这正是应该让消费者第一眼看到的东西。

目标 Hello World（std 提供方法后）：

```ct
import std::str::CharStr;

int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

Quick Start 必须同时写清依赖：

```sh
ct get ct/std
ct build hello.ct -o hello && ./hello
```

这不是“可选装饰”。`ct get ct/std` 是官方 pin 包；Quick Start 不写这一步，复制样例就会因
找不到 `std::str::CharStr` 失败。

**但当前 std 0.20.0 还没有这两个方法**：`CharStr.m.ct` 只有 `length` / `find` / `slice` /
`compare` / `to_int` 等，没有 `print` / `println`。所以今天的
`import std::str::CharStr; "Hello, Ct!".println();` 仍会报
`no method 'println' for type 'char *'`。要落地需要：
- std 的 `CharStr` trait 增加 `void print()` / `void println()`；
- `CharStr.shim.h` 增加 NUL 字符串实现（`fputs` / `fputc`，需要 `<stdio.h>`）；
- 明确它与 `Str.println` 的差异：`CharStr` 按 C 字符串到第一个 NUL，`Str` 按 `len` 写全部字节；
- std 版本 bump + 单测；这是 std 包的版本线，不是 Ct 编译器版本线。

**顺序建议：**

1. **先补 std 的 `CharStr.print` / `println`**（std 仓，带版本与测试）；
2. README/教程的首个 Hello World 用 `import std::str::CharStr; "Hello, Ct!".println();`，
   Quick Start 明确 `ct get ct/std`；
3. 在 std 方法到位前，文档只能把 `Str msg = "Hello, Ct!"; msg.println();` 作为**临时回退**，
   不能把它包装成“推荐长期写法”；也不能在 std 未发布时伪造 literal 调用。

性能要说准确：`CharStr` 是零成本**调用/派发**映射，但 `println` 走 `fputs` 需要 NUL 扫描；
`Str.println` 是长度已知的 `fwrite` 路径。两者都不分配、无 vtable；不要用“完全零开销”掩盖
NUL 扫描与 C 字符串语义。

**不要**为了这一行给编译器加 `char * → Str` 的隐式绑定；寄生到 `CharStr` 更符合分层。

## 2. P0：事实/可执行性问题（不只是结构）

### 2.1 Quick Start 的 L0 回退路径已不存在

`README.md:635` 写“本地四级自举”，`README.md:639` 写：

```sh
gcc selfhost/l0/ctc.c -o ctc
```

但当前树只有 `selfhost/ct-ast`，没有 `selfhost/l0`（也没有 `l1`/`l2`）。`README.md:701`
仍描述 `l0 → l1 → l2 → ct-ast` 的自举链，同样与当前 L1/L2 退役后的结构不符。

英文 README 也有同一行（`README.en.md:26`）和同一段自举链描述（`README.en.md:79`）。

**处理**：删除 L0 回退与四级自举叙述；只保留当前可执行的安装路径和 `selfhost/ct-ast` 主线。

### 2.2 英文 README 已过期，且与中文口径冲突

| 项 | 中文 | 英文 |
| --- | --- | --- |
| 门禁数 | `README.md:708` 写 8 道硬门禁 | `README.en.md:90` 写 11 hard gates |
| 默认类型检查 | `README.md:7` 写 `ct build` 默认 `--check-level=error` | `README.en.md:9` 写 compilation path “performs no type checking” |
| 最新特性 | 已有 `print/println`、U16、常量键折叠、接口值下标 | 基本未覆盖这些 1.2 能力 |

**处理**：二选一并写清：
- **完整镜像**：与中文同步重写；
- **短版概览**：明确“这是简版，完整事实以中文 README 为准”，并同步修正 8 门、默认检查、
  最新特性三处。

## 3. P1：信息架构与阅读路径

### 3.1 Quick Start 被 600 行 showcase 埋住

- `### 1. 快速开始` 在 `README.md:622`，全文 727 行；
- 它前面是 `### 0. 真实用法展示` 的 13 个子节（`0.1`–`0.13`），从 L25 到 L621；
- 新用户先看到 HTTP/C 互操作、`char *`、`--c-boundary=allow`、`Phase 78/79/81/84/…`，
  而不是“怎么装、怎么跑 Hello World”。

### 3.2 首个“完整样例”不是 Hello World

`### 1` 开头说“0.1 的静态宿主链就是本仓库的第一个完整样例”，然后让用户构建
`examples/47_chain_factory`（需要多单元、C 边界、shim）；而 `examples/01_greeter`
只在后面的命令示例里出现一次，也没有展示输出。

### 3.3 没有 TOC，顶层使用 `###`，章节号已漂移

- 全文只有 `#` 标题和 `### 0`–`### 7`，没有 `##` 顶层节；
- 没有 Table of Contents；
- 小节号从 `0.8` 直接到 `0.10`，缺 `0.9`，又插入 `0.5.1`；
- `0.10`–`0.13` 是后续追加，编号不再表达顺序。

### 3.4 语言项目缺少的首页信息

| 栏目 | 现状 | 建议 |
| --- | --- | --- |
| Requirements / platforms | 只写 `gcc`，没有 OS/arch/C 标准 | 明确 Linux/macOS/Windows、C99/C11、`git`（包管理） |
| Status / stability | 只有 `v1.2.0`，没有“稳定/实验/未定稿”口径 | 一段状态表；说明 1.x 的兼容窗口 |
| Ecosystem | 只在命令表里提 `ct-pkg`/`std` | 单独“Packages & stdlib”段 |
| Tooling | 未提 `ct-vscode` 编辑器 | 一行链接 + 独立仓事实 |
| Examples index | 未链接 `examples/README.md` | 在 Quick Start 后直接链接 |
| Docs map | 只在 §5 一行 | 表格：tutorial/spec/guide/idioms/patterns/memory |
| Contributing / security | 只有联系邮箱 | 贡献入口、issue 模板、安全报告渠道（至少 TBD） |
| Build from source / tests | 安装命令有，开发流程无 | 一段 `selfhost/check-all.sh`、`check-docs`、`check-seed` |

### 3.5 其他内容层级问题

- 首屏（L7–L19）同时讲编译模式、类型检查、C 兼容/迁移，信息过密；兼容细节应移到 Compatibility 段。
- §3 能力一览是 changelog 式罗列，Phase 号过多；应先给 6–8 条用户能力。
- `README.md:43/73/87/123` 的代码围栏是 ```c，但内容是 Ct 扩展（`Vec<Shape>`、`foreach`、
  `split_once`、`Map<String,int>`）；应统一为 ```ct，纯 C 对照才用 ```c。

## 4. 建议的新结构

```text
Logo / 标题 / 一句话定位 / 版本 / 徽章（可选）

## 1. What is Ct
   3–5 行：source-to-source、trait、生成可读 C、不声称 C 超集

## 2. Quick start
   安装（当前唯一有效路径）
   ct -v
   Hello World：examples/01_greeter 及期望输出
   下一步：tutorial、examples/README

## 3. What you get
   6–8 条能力：trait / 内存与所有权 / String/Str / 泛型 / ADT+match / 包与工具
   每条一行 + spec/示例链接

## 4. Showcase（纯 Ct，最多 3 个）
   1) trait + String + 工厂（01_greeter）
   2) ADT + 穷尽 match（53_match_adt）
   3) 泛型 + 约束（0.7 的最小片段）
   最新特性链接：examples/70、examples/71（不内联大段）

## 5. Documentation map
   tutorial / language-spec / guide-for-c-programmers / idioms / patterns / memory-guide

## 6. Ecosystem & tooling
   ct-pkg/std、ct-vscode、包管理命令、examples 索引

## 7. C interoperability（高级，明确“不要照抄”）
   char *、.m.ct、shim、--c-boundary、cstr/free；保留 §0.13 的对照表

## 8. Compatibility & status
   v1.2.0、C 不超集、strict C boundary、迁移、版本/稳定性

## 9. Build, test, contribute
   源码构建、check-all/check-docs/check-seed、贡献入口、安全报告

## 10. License / contact
   保留现有 GPL + exception + MIT 说明
```

目标：README **180–240 行**；Quick Start 进前 60 行；`§0.1–§0.13` 大部分移到
`docs/showcase.md` 或 `examples/README.md`；README 里只留纯 Ct 的 3 个 showcase。

## 5. 保留的优点

- `// source:` / `// shape:` 的可执行片段纪律很好；
- C 互操作边界与“不假装 clean”的说明很好——它应该保留，只是应放在高级节；
- GPL + `LICENSE.EXCEPTION` + MIT 说明清楚；
- 例子覆盖广；问题不是缺素材，而是**首屏使用了最不典型的素材**。

## 6. 建议优先级

| 优先级 | 动作 |
| --- | --- |
| P0 | 前三个 showcase 换成纯 Ct；删除 §0.5 的 `cstr()+printf`，改用 `println()` |
| P0 | 删除/替换失效的 `selfhost/l0` Quick Start 与四级自举描述 |
| P0 | 修英文 README 的 11 gates / 无类型检查 / 最新特性三处，或降级为“短版概览” |
| P1 | 加 TOC；顶层改 `##`；Quick Start 移到前 60 行；Hello World 先行 |
| P1 | 把 0.1–0.13 拆到 `docs/showcase.md`，C 互操作单列高级节 |
| P1 | 增加 Requirements/Status/Ecosystem/Tooling/Examples/Docs map 段 |
| P2 | 统一 `ct` 代码围栏；压缩 Phase 号；补 Contributing/Security |
