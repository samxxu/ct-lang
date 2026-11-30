![Ct logo](docs/assets/ct-logo.png)
# Ct — C with Traits 编译器

> **v1.2.0** · 中文 · [English](README.en.md)

> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C：vtable、retain/release 与错误传播等样板由编译器生成，产物人能通读、
能直接交给系统 `cc` 编译，也能与既有 C 库对接。它保留 C ABI 与类型布局——Ct 结构体可直接
传给 C 函数，C 库也能被 `.ct` 直接调用——因此可从单个文件渐进接入，无需重写整个项目。
它不是 C 超集：C 核心直通，但不承诺完整 C 语言，边界见 §8。

<!-- ct-compat: not-c-superset claim=v1.0-not-c-superset spec=1.2 -->

## 目录

- [1. Ct 是什么](#1-ct-是什么)
- [2. 快速开始](#2-快速开始)
- [3. 你能得到什么](#3-你能得到什么)
- [4. 样例展示](#4-样例展示)
- [5. 文档地图](#5-文档地图)
- [6. 生态与工具](#6-生态与工具)
- [7. C 互操作（高级）](#7-c-互操作高级)
- [8. 兼容性与状态](#8-兼容性与状态)
- [9. 构建、测试与贡献](#9-构建测试与贡献)
- [10. 许可](#10-许可)

## 1. Ct 是什么

**Ct** 是一个 **source-to-source 编译器**：把带 trait 语法的 `.ct` 源文件翻译成可读的普通 C。
vtable、`_self` 强转与清理样板由编译器生成，生成物命名契约稳定，可直接交给系统 C 编译器，也能和
已有 C 库对接。`ct build` 默认以 `--check-level=error` 跑静态类型检查；`--check-level=warn` 只报
`warning:`，`--check-level=off` 才静默。它不是 C 超集，边界见 §8；ADT/`match` 见 §4.73；ADT 见 §18（教程），`kind` 判别改写见 §6。

| 在 C 里要手写 | 具体成本 | Ct 的对应 |
| --- | --- | --- |
| 接口 / 多态 | `struct Vtbl` + 函数指针 + `void *self` + 强转；每加一个实现都要改 vtable 和包装 | `trait` / `impl` / `use`，vtable 自动生成 |
| 字符串 / 数组 | NUL + `strlen` / `strdup` / `free`；`T *a, int n` 成对传；切片手算指针 | `String` / `Str` / `T[]`，`.len` 与借用视图 |
| 所有权 / 清理 | `malloc/free` 顺序、每个错误出口重复 `release`、`goto cleanup` | `own` / `Drop` / `defer` / `errdefer`，清理边生成 |
| 错误 / ADT | 返回码 + out 参数 + `goto`；`tag + union + switch + default`，缺穷尽检查 | `Result` / `?` / `errdefer`；ADT + 穷尽 `match` |
| 泛型 / 容器 | 宏、`void*`、每种类型重写；`realloc` / capacity / 元素释放自己维护 | 泛型单态化；`Vec` / `Map` / `Option` / `Result` |

C 的极简、可预测与 ABI 是优点；问题在于项目变大后，这些手写样板从一次性成本变成持续维护成本。
Ct 不试图消除 C 的边界，只是把日常抽象、字符串、所有权和错误路径的样板收进语言。

- **零运行时**：没有虚拟机、GC 或隐藏调度层；trait 派发是 vtable，泛型是编译期单态化。
- **渐进**：`ct compile` 只翻译；`ct build` 默认做静态类型检查；`ct check` 与 `ct check --types`
  提供不同粒度的检查。

## 2. 快速开始

安装（当前唯一路径；需要 C 编译器、`tar` 与 `curl` 或 `wget`）：

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/main/install.sh | sh
ct -v
# ct v1.2.0
```

第一个程序 `hello.ct`：

```ct
// shape: Hello World；完整样例（trait + String + 工厂）见 §4
int main(void)
{
    "Hello, Ct!".println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` 输出 `Hello, Ct!`。下一步读
[tutorial](docs/tutorial.md)（逐章教程，命令可直接粘贴）与
[examples/README](examples/README.md)（全部可运行样例）。

## 3. 你能得到什么

| 能力 | 你能写什么 |
| --- | --- |
| 两档写法 | 轻量路径把方法挂在基础类型上；完整路径是字符串 → 工厂 → trait 对象 → 方法链 <!-- cap:paths --> |
| trait、泛型与容器 | `trait` / `impl` / `use`、默认方法、接口值；泛型函数与 `T: Trait` 约束、泛型 struct / trait、单态化；`Vec` / `Map` / `Option` / `Result` <!-- cap:traits --> <!-- cap:generic-fn --> <!-- cap:generic-struct --> <!-- cap:generic-trait --> <!-- cap:containers --> <!-- cap:option-result --> |
| 内存与参数 | `Drop` / `delete`、`own`、`defer` / `errdefer`、`borrow` + `Handback`、泄漏告警；`ref` / `out` 与 `T[]` 切片 <!-- cap:memory --> <!-- cap:params-slices --> |
| 字符串 | `String` 拥有（引用计数，字面量 immortal）、`Str` 借用视图（零拷贝）、`core::CharStr` 是 `char *` 的宿主映射（NUL 终止、零 import）；`Str` / `String` 以 `{ptr,len}` 为契约，存储与字节 API 按 `len` 保留内嵌 `\0`；`print()` / `println()` 三族共用一套变参透传，均按 C 格式串在首个 `\0` 截断 <!-- cap:strings --> |
| ADT 与单对象句柄 | `enum` 成员带负载即和类型，穷尽 `match` 与 S4–S6 模式；`Box<T>` + `new T { … }`、`b.f` 自动解引用 <!-- cap:adt --> <!-- cap:box --> |
| 模块、映射与透传 | `namespace` / `import` / `pub` / 多文件 `ct build`；`map trait … for instance`、`.m.ct`、shim、`#ct-raw` <!-- cap:modules --> <!-- cap:mapping --> <!-- cap:passthrough --> |
| 库与并发 | C ABI 静态库（`--lib`）、`atomic T` + `ct_atomic_*`、方法级 `pub`、`return err:` / `expr?` <!-- cap:abi --> <!-- cap:atomics --> <!-- cap:method-pub --> <!-- cap:return-err --> <!-- cap:try --> |

v1.2 新增都能在 [examples/README](examples/README.md) 找到完整样例：常量键折叠
[70_const_key_fold](examples/70_const_key_fold)、接口值下标 [71_iface_subscript](examples/71_iface_subscript)、
模式扩展 S4–S6 [67](examples/67_adt_patterns)–[69_generic_adt](examples/69_generic_adt)、UTF-16
[72_u16_strings](examples/72_u16_strings)；默认检查为 `error`，C 边界默认 `strict`。

## 4. 样例展示

前三个都是纯 Ct 的单文件程序，可直接 `ct build` 并有期望输出；C 互操作见 §7。

### 4.1 拥有型字符串与 trait + String + 工厂

`String` 是引用计数的拥有型字符串。字面量绑定的是 **immortal 静态块**（`release` 为
no-op，无需清理）；真正要管的是 `.format()` / `.concat()` 产出的堆拷贝——清理用
`defer { … }` 挂在函数出口，错误分支不漏、不用 `goto cleanup`：

```ct
// shape: 模板 + 堆 owning String + defer；首屏的 char * + core::CharStr 路径零 import
int main(void)
{
    char *who = "Ct";
    String msg = "Hello, {who}!".format();   // format 产出堆上 owning String
    defer { msg.release(); }                 // 函数出口自动执行（LIFO）
    msg.println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` 同样输出 `Hello, Ct!`；`String` 的
引用计数与 `Str` 的借用边界见 §4.70。

`trait` 声明能力，`struct` 用 `use` 采纳，工厂把字段顺序收在实现里，调用点只写业务。

```ct
// source: docs/snippets/README/0.1_greeter.ct
trait Greeter { void greet(Str other); }
struct Person { String name; } use Greeter;

impl Greeter for Person {
    void greet(Str other) { "Hello, {other}! I am {self.name}".format().println(); }
}

static Person person(String name) { return (Person){ .name = name }; }

int main(void)
{
    Person p = person("Tom");
    String jerry = "Jerry";
    p.greet(jerry.as_str());   // as_str() 是零拷贝借用视图
    return 0;
}
```

`ct build docs/snippets/README/0.1_greeter.ct -o /tmp/greeter && /tmp/greeter` → `Hello, Jerry! I am Tom`。
两处的字符串都来自字面量（immortal），无需任何释放。完整样例：[examples/01_greeter](examples/01_greeter)。

### 4.2 ADT + 穷尽 `match`

`enum` 成员带负载即和类型；`match` 必须覆盖全部变体。`=>` 左侧是**模式**、右侧是处理块：
`Msg.Text(body)` 把负载绑定到局部变量 `body`（模式绑定语法，不是闭包），owning payload
由作者显式释放。完整样例：[examples/53_match_adt](examples/53_match_adt)。

```ct
// source: examples/53_match_adt/prog.ct
enum Msg { Text(String body), Empty(), }

int main(void)
{
    Msg m = Msg.Text("hi".to_string());
    match (m) {
        Msg.Text(body) => { body.println(); body.release(); }
        Msg.Empty() => { printf("empty\n"); }
    }
    return 0;
}
```

`ct build examples/53_match_adt/prog.ct -o /tmp/adt && /tmp/adt` → `hi`。

### 4.3 泛型与约束

模板按类型单态化，调用点写显式类型实参；`T: Score` 只接受实现了该 trait 的类型。每个实例是一份
独立 `static` C 函数，没有装箱、没有 vtable。

```ct
// source: docs/snippets/README/0.7_generics.ct
T max_of<T>(T a, T b) { return a > b ? a : b; }

trait Score { int score(void); }
struct Run { int n; } use Score;
impl Score for Run { int score(void) { return self.n * 10; } }

int best<T: Score>(T a, T b) { return a.score() > b.score() ? a.score() : b.score(); }

int main(void)
{
    Run a = { 3 };
    Run b = { 5 };
    printf("max=%d best=%d\n", max_of<int>(3, 7), best<Run>(a, b));
    return 0;
}
```

`ct build docs/snippets/README/0.7_generics.ct -o /tmp/gen && /tmp/gen` → `max=7 best=50`。
更多样例：[21_generic_bound](examples/21_generic_bound)、[16_generic_min](examples/16_generic_min)。

## 5. 文档地图

| 文档 | 内容 | 何时读 |
| --- | --- | --- |
| [docs/README.md](docs/README.md) | 全部文档的索引与阅读路径 | 不知道去哪找 |
| [tutorial](docs/tutorial.md) | 逐章入门：安装 → 第一个程序 → trait → 接口多态 → 模块 → 内存 → `map` → `std`；含命令行速查与常见坑 | 第一次使用 |
| [language-spec](docs/language-spec.md) | `.ct` 的语法、展开规则、命名契约、容量上限与明确不支持 | 想知道「展开成什么 C」 |
| [guide-for-c-programmers](docs/guide-for-c-programmers.md) / [idioms](docs/idioms.md) / [patterns](docs/patterns.md) | C 迁移对照、惯用优先级与设计模式写法 | 从 C 迁移、写代码前定选型 |
| [memory-guide](docs/memory-guide.md) / [glossary](docs/glossary.md) / [std-catalog](docs/std-catalog.md) | 指针层内存实践；术语表；`std` 模块入口 | 写逃生层、查名词与标准库 |
| [diagnostics/codes.md](docs/diagnostics/codes.md) | 稳定诊断码 registry，文本与 JSON 共用 | 接 IDE / CI、改诊断 |

## 6. 生态与工具

- **包管理与标准库**：`ct get` / `ct update` / `ct install` / `ct verify` / `ct migrate` 把包拉进共享（如 `ct get ct/std`）
  store 并写 v2 `ct.lock`；标准库是 ct-pkg 包 `std`，平台包是 `hal` / `hal-posix`。包作者见
  [package-guide](docs/package-guide.md)，索引形态见 [ct-pkg-index](docs/ct-pkg-index.md)。
- **命令**：`ct compile`（单文件 → `.c`）、`ct build`（多文件 → 可执行文件）、`ct check` /
  `ct check --types`（不写产物）、`ct index verify`、`ct -v` / `ct -h`。退出码成功 `0`、错误 `1`，
  诊断格式 `文件:行:列: error: 描述`；完整开关见 [tutorial](docs/tutorial.md)。
- **编辑器与分发**：独立仓 [ct-vscode](https://github.com/samxxu/ct-vscode)；每个 MINOR 发布一份
  Linux x64 产物，内容与校验见 [dist](docs/dist.md)。

## 7. C 互操作（高级）

目标不是“文档里一个指针都没有”，而是**普通 Ct 代码不写指针，C 边界显式说明为什么必须写**。
C 边界全局默认 `strict`：`.ct` / `.h.ct` 禁直接 `#include`、`#ct-raw`、`extern` 与函数式宏，
出口是 `<base>.shim.h` 或 `.m.ct`；包用 `ct.pkg` 的 `c-boundary`，命令用
`--c-boundary=strict|allow`。libc I/O 按调用补头（§4.67）；细节见 [c-shim-contract](docs/c-shim-contract.md) 与
[c-interop-semantics-matrix](docs/c-interop-semantics-matrix.md)。

| 位置 | 普通 Ct（默认） | C 边界（必须指针） |
| --- | --- | --- |
| 字符串 | `String` 拥有 / `Str` 借用，`print()` / `println()` | `char *` + `.cstr()` + `free` |
| 字符串字面量 / `char *` | `"Hi".println()`、`s.len()`（`core::CharStr`，零 import；NUL 终止）；`Str` / `String` 的 `len` 保留内嵌 `\0`，但打印仍在首个 `\0` 截断 | `printf` + `strlen`（C 边界，到首个 `\0`） |
| 堆单对象 | `Box<T>` + `new T { … }` + `.release()` | `malloc` / `free`，`own T *` |
| 结构体字段 | `b.f`（`Box` 自动解引用） | `p->f`（C 结构体指针） |
| 多返回值 | `ref` / `out` / `Result<T,E>` | 出参 `T *`（C ABI） |
| 数组传参 | `T[]` + `.len` | `T *` + 长度参数（C ABI） |

下面**只在需要把数据递给只认 C 的 API 时**才这样写（已登记在 `test/c-boundary-allow.tsv`），
普通代码不要照抄——日常写法见 §4：

```ct
// source: docs/snippets/README/0.13_c_boundary.ct
#include <string.h>
#include <stdlib.h>

int main(void)
{
    String greet = "hello, ct";
    char *view = greet.cstr();   // 跨 C 边界才需要 NUL 结尾拷贝
    printf("%d %s\n", (int)strlen(view), view);
    free(view);
    greet.release();
    return 0;
}
```

`ct build docs/snippets/README/0.13_c_boundary.ct --c-boundary=allow -o /tmp/cb && /tmp/cb` → `9 hello, ct`。
把 trait 挂到改不动的全局实例见 [examples/08_map_binding](examples/08_map_binding)；导出 C ABI
静态库用 `ct build --lib`。

## 8. 兼容性与状态

- **当前版本**：v1.2.0。平台：Linux 与 macOS 可从源码构建（C99 编译器；`atomic` 需要 C11；包管理
  需要 `git`）；预编译产物为 Linux x64。
- **兼容承诺**：v1.0 起不再自称 C 超集；C 核心按原语法透传，但函数式宏、strict 边界下的
  `#include`、旧版管线语法不再承诺。旧工程用 v0.x 编译器或 `ct migrate`；`T a[]`、`Box` 的迁移/弃用窗口见
  [spec §1.2](docs/language-spec.md)。字符串族链为
  `std::str::String` → `std::str::CharStr`（std 0.20）→ `core::CharStr`（v1.2 起零 import）；
  std 0.21 删除包内 `CharStr`，迁移期 core 遮蔽并 warn。
- **稳定性分档**：v1.0 起 C 核心、trait 语义、生成 C 命名契约、ABI、诊断格式与 CLI 子命令已冻结；
  v1.2 的常量键折叠、接口值下标、函子签名糖与 `print` / `println` 已冻结；其余按
  [stable-subset](docs/stable-subset.md) 的三档授权。

## 9. 构建、测试与贡献

从源码构建并安装（种子是冻结的 `bootstrap/ct-ast`，不需要旧编译器链）：

```sh
CT_SOURCE_DIR=. ./install.sh        # 装到 ~/.local/bin
```

开发门禁（仓库根目录）：

- `bash selfhost/check-all.sh`：8 道硬门禁；
- `python3 test/docs/check-docs.py`：文档链接、版本、能力标记与 README 片段一致；
- `bash selfhost/check-warnings.sh`：生成 C 零警告，片段与样例编译运行；
- `python3 tools/check-feature-matrix.py --strict`：特性 × 样例 × 测试矩阵；
- `bash selfhost/check-seed.sh`：冻结种子不动点。

改动前先读 [AGENTS.md](AGENTS.md)；问题与建议开
[Issue](https://github.com/samxxu/ct-lang/issues)；安全报告发 samxxu@gmail.com，不要在公开 issue
里贴可利用细节。

## 10. 许可

GPL-3.0-or-later（编译器本体，见 [LICENSE](LICENSE)）；生成的 `.c` / `.h` 与你的 `.ct`
**不受 GPL 约束**（[LICENSE.EXCEPTION](LICENSE.EXCEPTION)）；`examples/`、`test/`、`editors/` 为 MIT。
商业授权或例外联系 samxxu@gmail.com。作者 Sam X. Xu · 问题与建议优先开
[Issue](https://github.com/samxxu/ct-lang/issues)。
