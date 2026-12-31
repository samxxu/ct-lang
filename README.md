![Ct logo](docs/assets/ct-logo.png)
# Ct — C with Traits 编译器

> **v1.9.0** · 中文 · [English](README.en.md)

> **A modern way to write C.**

Ct 让你用 trait / impl、泛型、ADT / match、String / Str 与 Result / ? 写 `.ct` 源文件，
再编译成可读的普通 C：vtable、retain/release 与错误传播等样板由编译器生成，产物人能通读、
能直接交给系统 `cc` 编译，也能与既有 C 库对接。它保留 C ABI 与类型布局——Ct 结构体可直接
传给 C 函数，C 库也能被 `.ct` 直接调用——因此可从单个文件渐进接入，无需重写整个项目。
它不是 C 超集：C 核心直通，但不承诺完整 C 语言，边界见 §8。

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

**Ct** 是一个 **source-to-source 编译器**：把带 trait 语法的 `.ct` 源文件翻译成普通 C。
vtable、`_self` 强转与清理样板由编译器生成，生成物命名契约稳定。ADT/`match` 见 §4.73；ADT 见 §18（教程），`kind` 判别改写见 §6。
[tutorial](docs/tutorial.md) §18；实现内部的 `kind` 判别改写见 [language-spec](docs/language-spec.md) §4.74。

| 需求 | C 里的写法与代价 | Ct 的对应 |
| --- | --- | --- |
| 接口 / 多态 | `struct Vtbl` + 函数指针 + `void *self` + 强转；每加一个实现都要改 vtable 和包装 | `trait` / `impl` / `use`，vtable 自动生成 |
| 字符串 / 数组 | NUL + `strlen` / `strdup` / `free`；`T *a, int n` 成对传；切片手算指针，长度与生命周期全靠约定 | `String` / `Str` / `T[]`，`.len` 与借用视图 |
| 所有权 / 清理 | `malloc/free` 顺序、`goto cleanup`；每个错误出口重复 `release` | `own` / `Drop` / `defer` / `errdefer`，清理边生成 |
| 错误 / ADT | 返回码 + out 参数 + `goto`；`tag + union + switch + default`，缺穷尽检查 | `Result` / `?`；ADT + 穷尽 `match` |
| 泛型 / 容器 | 宏、`void*`、每种类型重写；`realloc` / capacity / 元素释放自己维护 | 泛型单态化；`Vec` / `Map` / `Option` / `Result` |

C 的极简、可预测与稳定的 ABI 是优点；问题在于项目变大后，这些手写样板会从一次性投入变成持续维护
负担。Ct 不打算给 C 加一层隐藏机制：生成物仍是普通 C，它只是把日常抽象、字符串、所有权与错误路径
的样板收进语言。

- **零运行时**：不依赖额外的运行时库，没有虚拟机、GC 或隐藏调度层；产物自包含——`String` / 容器
  需要的辅助函数直接生成进同一个 `.c`。trait 的对象多态经 vtable 派发，泛型按类型单态化，约束调用
  直接落到具体实现。
- **渐进**：`ct compile` 只翻译；`ct build` 默认跑静态类型检查。`ct check` 默认只做语法与语义检查，
  加 `--types` 才检查类型，且发现一律按错误处理。`ct build` / `ct compile` 的档位统一用
  `--check-level=error|warn|off`：`warn` 只报 `warning:`，`off` 关闭这类检查（语法与语义错误仍会
  报）；该开关对 `ct check` 无效。
- **类型检查不是安全保证**：上述检查是**部分**且 opt-in 的——只覆盖初值、赋值、`return` 与
  容器/泛型实参四处；数组、函数指针、`sizeof`/宏等判不出的位置一律静默，跨单元函数体不检查，
  算术类内部一律兼容。指针生命周期、数组越界、未初始化读、并发竞态等**均不检查**。
  对可靠性或安全敏感的代码（尤其硬件：ISR、DMA、寄存器访问），仍须叠加目标 C 编译器的
  `-Wall -Wextra`、静态分析、人工审查与运行时验证。能力边界与逐项清单见
  [语言规范 §4.53](docs/language-spec.md#453-可选类型检查-ct-check---typesphase-32)。

## 2. 快速开始

安装（从源码构建；需要 C 编译器、`tar` 与 `curl` 或 `wget`。macOS 的 `cc` 由 Xcode Command
Line Tools 提供；Linux x64 也可直接用发布产物，见 §6）：

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/v1.9.0/install.sh | sh
# 钉住发布 tag，勿用浮动 main；安装脚本会校验归档 SHA256SUMS 与签名
export PATH="$HOME/.local/bin:$PATH"   # 若 install.sh 提示不在 PATH
ct -v
# ct v1.9.0
```

默认装到 `~/.local/bin/ct`，内置层在 `~/.local/share/ct/lib/core`；上面的命令装 `main` 最新代码，
要固定版本时改用 `sh -s -- --version <tag>`。源码树（含 `examples/` 与 `tutorial`）保留在
`~/.local/share/ct/src/<ref>/` 并附 `.ct-install-manifest`（ref / 验签 tarball sha256 / 安装日期 UTC）；
`--no-src` 或 `CT_NO_SRC=1` 跳过，`CT_SRC_DIR` 重定向目标根。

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

下表是能力索引；名词与展开见 [glossary](docs/glossary.md) 与 [tutorial](docs/tutorial.md)。

| 能力 | 包含什么 |
| --- | --- |
| [两档写法](docs/tutorial.md#核心范式字符串起手--工厂藏构建--对象方法链) | 轻量路径把方法挂在基础类型上；完整路径是字符串 → 工厂 → trait 对象 → 方法链 |
| [trait、泛型与容器](docs/tutorial.md#1-第一个程序一个-trait一个-struct一次实现) | `trait` / `impl` / `use`、默认方法、接口值；泛型函数与 `T: Trait` 约束、泛型 struct / trait、单态化；`Vec` / `Map` / `Option` / `Result` |
| [内存与参数](docs/tutorial.md#8-内存dropdeleteown泄漏告警) | `Drop` / `delete`、`own`、`defer` / `errdefer`、`borrow` + `Handback`、泄漏告警；`ref` / `out` 与 `T[]` 切片 |
| [字符串](docs/tutorial.md#11-最小样例接口值与-string) | `String` 拥有（引用计数，字面量 immortal）、`Str` 借用视图（零拷贝）；`core::CharStr` 是 `const char *` 的只读宿主映射、`core::MutableCharStr` 是 `char *` 的三方法原地写映射（以 `\0` 结尾、零 import）。`Str` / `String` 以 `{ptr,len}` 为契约、按 `len` 保留内嵌 `\0`；`print()` / `println()` 是数据通道（`Str` / `String` 保留 NUL，`char *` 在首个 `\0` 截断），`printf(...)` 是显式格式通道 |
| [ADT 与单对象句柄](docs/tutorial.md#18-最小-adt-与-matchphase-84v0840-起可用) | `enum` 成员带负载即和类型，穷尽 `match` 与 S4–S6 模式；`Box<T>` + `new T { … }`、`b.f` 自动解引用 |
| [模块、映射与透传](docs/tutorial.md#7-模块化namespaceimportpub多文件) | `namespace` / `import` / `pub` / 多文件 `ct build`；`map trait … for instance`、`.m.ct`、shim、`#ct-raw` |
| [库、原子与错误出口](docs/tutorial.md#1015-原子并发atomic-t-与-ct_atomic_phase-41) | C ABI 静态库（`--lib`）、`atomic T` + `ct_atomic_*`、方法级 `pub`、`return err:` / `expr?` |

<!-- cap:paths -->
<!-- cap:traits -->
<!-- cap:generic-fn -->
<!-- cap:generic-struct -->
<!-- cap:generic-trait -->
<!-- cap:containers -->
<!-- cap:option-result -->
<!-- cap:memory -->
<!-- cap:params-slices -->
<!-- cap:strings -->
<!-- cap:adt -->
<!-- cap:box -->
<!-- cap:modules -->
<!-- cap:mapping -->
<!-- cap:passthrough -->
<!-- cap:abi -->
<!-- cap:atomics -->
<!-- cap:method-pub -->
<!-- cap:return-err -->
<!-- cap:try -->

v1.2 的新增特性都能在 [examples/README](examples/README.md) 找到完整样例：常量键折叠
[70_const_key_fold](examples/70_const_key_fold)、接口值下标 [71_iface_subscript](examples/71_iface_subscript)、
模式扩展（字面量 / 守卫 / 泛型 ADT）[67_adt_patterns](examples/67_adt_patterns)–[69_generic_adt](examples/69_generic_adt)、
函子签名糖 [66_functor](examples/66_functor)、UTF-16 [72_u16_strings](examples/72_u16_strings)、
`print` / `println` [48_string_steps](examples/48_string_steps)。

**字符串写法（最佳实践，SH-225 / SH-227）。** `Str` 是借用视图（接口/传递首选）、`String`
是拥有存储、`CharStr` 是 C 互操作出口（`const char *` 只读宿主，写方法在 `MutableCharStr`）；命名 `as_` 借视图、`to_` 新拷贝，C 出口用
`to_char_str(buf, cap)`。参数位 `String`/`CharStr` → `Str` 自动插视图转换，拥有方向必须显式。
Ct 源码面不写裸 `char *`：C API 调用点直接传 `CharStr`（同一表示），唯一合法落点是
`lib/core/CharStr.m.ct` 的两条绑定声明 `map trait CharStr for type const char *` 与 `map trait MutableCharStr for type char *`；详见
[语言规范 §4.78](docs/language-spec.md#478-字符串出口print--println-数据通道charstrprintf-c-互操作)。

## 4. 样例展示

4.1–4.3 是单文件程序，可直接 `ct build` 并有期望输出；4.4 是多单元工程，同样可直接构建。
C 互操作见 §7。

### 4.1 拥有型字符串与 trait + String + 工厂

`String` 是引用计数的拥有型字符串。字面量绑定的是 **immortal 静态块**（`release` 为
no-op）；`.format()` / `.concat()` 产出的堆拷贝，**离开作用域或表达式时由编译器自动释放**
（owning 局部按作用域出口、临时值按整条表达式结束，return 与错误分支同样覆盖），不用手写
`release`，也不用 `goto cleanup`：

```ct
// shape: 模板 + 堆 owning String 自动释放；Str 绑定字面量，零拷贝
int main(void)
{
    Str who = "Ct";
    String msg = "Hello, {who}!".format();   // 堆拷贝；作用域出口自动释放
    msg.println();
    return 0;
}
```

`ct build hello.ct -o /tmp/hello && /tmp/hello` 同样输出 `Hello, Ct!`。`defer { … }`
留给没有 Drop 胶水的资源（fd、`FILE *`）或需要显式定序的场合；`String` 的引用计数与
`Str` 的借用边界见 [language-spec](docs/language-spec.md) §4.70。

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
    p.greet(jerry);   // Str 形参：String 自动转成零拷贝借用视图
    return 0;
}
```

`ct build docs/snippets/README/0.1_greeter.ct -o /tmp/greeter && /tmp/greeter` → `Hello, Jerry! I am Tom`。
两处的字符串都来自字面量（immortal），无需任何释放。完整样例：[examples/01_greeter](examples/01_greeter)。

### 4.2 ADT + 穷尽 `match`

`enum` 成员带负载即和类型；`match` 必须覆盖全部变体。`=>` 左侧是**模式**、右侧是处理块：
`Msg.Text(body)` 把负载绑定到局部变量 `body`（模式绑定语法，不是闭包）；owning payload
按 retain 副本进绑定，由作者显式释放副本、不影响原值。示例里的 `"hi"` 直接在该 owning
payload 位绑定为 immortal `String`（绑定点是 ADT 构造实参，与声明初始化同规则），不需要先
`.to_string()`。完整样例：[examples/53_match_adt](examples/53_match_adt)。

```ct
// source: examples/53_match_adt/prog.ct
enum Msg { Text(String body), Empty(), }

int main(void)
{
    Msg m = Msg.Text("hi");
    match (m) {
        Msg.Text(body) => { body.puts(); body.release(); }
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

### 4.4 链式调用：一条 HTTP 请求

[examples/47_chain_factory](examples/47_chain_factory) 用三级接收者把一次请求写成一条表达式：
字符串起手 → 请求对象 → 响应对象。配置方法按值返回对象本身，链不会断；调用点看不到请求对象的
字段和类型名（宿主是 struct，由 `http.m.ct` 绑到 C 函数，没有 vtable）。

```ct
// shape: 链式调用的形状；完整可运行工程见 examples/47_chain_factory
int status = "https://api.example.com/users"
                 .method("GET")
                 .header("Accept", "application/json")
                 .timeout(3000)
                 .send()
                 .status();
```

`ct build examples/47_chain_factory/src/main.ct -o /tmp/http && /tmp/http` → `200 {"users":3}`。
`send()` 是 stub，不联网；接 curl 时只替换 `src/http/http.shim.h` 的实现，这条链与 `http.m.ct`
不用改。

## 5. 文档地图

| 文档 | 内容 | 何时读 |
| --- | --- | --- |
| [docs/README.md](docs/README.md) | 全部文档的索引与阅读路径 | 不知道去哪找 |
| [tutorial](docs/tutorial.md) | 逐章入门：安装 → 第一个程序 → trait / 接口值 / String → 方法派发 → 接口多态 → 模块 → 内存 → map / bindings → 核心范式 → std；含命令行速查与常见坑 | 第一次使用 |
| [examples/README](examples/README.md) | 按特性编号的全部可运行样例 | 想先跑起来、按特性找例子 |
| [language-spec](docs/language-spec.md) | `.ct` 的语法、展开规则、命名契约、容量上限与明确不支持 | 想知道「展开成什么 C」 |
| [guide-for-c-programmers](docs/guide-for-c-programmers.md) | C 迁移对照：同一件事在 C 与 Ct 里怎么写 | 从 C 迁移 |
| [idioms](docs/idioms.md) | 惯用优先级：所有权分层、String / Str、切片、ref / out、ADT、遍历 | 写代码前定选型 |
| [patterns](docs/patterns.md) | 设计模式在 Ct 里的写法与取舍 | 写代码前定选型 |
| [memory-guide](docs/memory-guide.md) | 指针层内存实践：什么时候必须碰指针 | 要碰指针 / C 边界时 |
| [glossary](docs/glossary.md) | 术语表 | 查名词 |
| [std-catalog](docs/std-catalog.md) | `std` 模块入口 | 查标准库 |
| [diagnostics/codes.md](docs/diagnostics/codes.md) | 稳定诊断码注册表，文本与 JSON 共用 | 接 IDE / CI、改诊断 |

表中所列是语言与示例文档；包、分发与贡献文档见 §6 与 §9。

## 6. 生态与工具

- **包管理与标准库**：`ct get` 把包拉进共享 store（`$CT_HOME` 下的目录）并写 v2 `ct.lock`；
  本构建没有内置 pin 表，来源必须显式给出（git URL / 本地目录 / 索引行，如
  `ct get --index <file> ct/std@0.20.0`）；`ct update` / `ct install` / `ct verify` 离线校验
  store 与 lock，`ct migrate` 把 v1 `vendor/` 迁入 store。标准库是 ct-pkg 包 `std`；外部包
  不再参与本仓的示例与门禁，也不再按名字解析。包作者见
  [package-guide](docs/package-guide.md)，索引形态见 [ct-pkg-index](docs/ct-pkg-index.md)。
- **命令**：`ct compile`（单文件 → `.c`）、`ct build`（多文件 → 可执行文件）、`ct check` /
  `ct check --types`（不写产物）、`ct pkg check`（校验包目录）、`ct index verify`、`ct -v` / `ct -h`。
  退出码成功 `0`、硬错 `1`；诊断格式 `文件:行:列: error: 描述`；命令与开关见
  [tutorial](docs/tutorial.md) §11 与 `ct -h`。
- **编辑器与分发**：独立仓 [ct-vscode](https://github.com/samxxu/ct-vscode)；每个 MINOR 发布一份
  Linux x64 产物，内容与校验见 [dist](docs/dist.md)。

## 7. C 互操作（高级）

目标不是“文档里一个指针都没有”，而是**普通 Ct 代码不写指针，C 边界显式说明为什么必须写**。
C 边界默认 `strict`：`.ct` / `.h.ct` 禁直接 `#include`、`#ct-raw`、`extern` 与函数式 `#define`，
出口是 `<base>.shim.h` 或 `.m.ct`；包用 `ct.pkg` 的 `c-boundary`，命令用
`--c-boundary=strict|allow`。内部层与迁移工程有显式 allow 窗口（见 spec §4.66）。libc I/O 按调用补头
（[language-spec](docs/language-spec.md) §4.67）；细节见 [c-shim-contract](docs/c-shim-contract.md) 与
[c-interop-semantics-matrix](docs/c-interop-semantics-matrix.md)。

| 位置 | 普通 Ct（默认） | C 边界（必须指针） |
| --- | --- | --- |
| 字符串 | `String` 拥有 / `Str` 借用；`len` 保留内嵌 `\0`，打印在首个 `\0` 截断 | `char *` + `.to_char_str(buf, cap)`（栈缓冲） |
| 字面量 / `const char *` / `char *`（宿主映射） | `"Hi".println()`、`s.len()`（`core::CharStr`，零 import；以 `\0` 结尾）；原地写走 `core::MutableCharStr`（`fill` / `copy_from` / `move_from`，`mut`） | `printf` + `strlen`（C 边界，到首个 `\0`） |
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
    char view[16];               // 跨 C 边界才需要以 \0 结尾的缓冲区
    greet.to_char_str(view, 16);
    printf("%d %s\n", (int)strlen(view), view);
    greet.release();
    return 0;
}
```

`ct build docs/snippets/README/0.13_c_boundary.ct --c-boundary=allow -o /tmp/cb && /tmp/cb` → `9 hello, ct`。
`greet` 绑定的是字面量，`release` 是 no-op；只有真实的堆串才需要手动释放。把 trait 挂到改不动的
全局实例见 [examples/08_map_binding](examples/08_map_binding)；导出 C ABI 静态库用 `ct build --lib`。

## 8. 兼容性与状态

- **当前版本**：v1.9.0。平台：Linux 与 macOS 可从源码构建（GCC/Clang 兼容的 C99 `cc`；生成 C 可能使用
  GNU 扩展如 `__attribute__`、`__atomic_*`、GNU 语句表达式；`atomic` 需要 C11；
  `ct get` 需要 `git`）；预编译产物为 Linux x64。
- **兼容承诺**：v1.0 起不再自称 C 超集；C 核心按原语法透传，但函数式宏、strict 边界下的
  `#include` / `#ct-raw` / `extern`、旧版管线语法不再承诺。旧工程用 v0.x 编译器或 `ct migrate`
  （后者只处理锁与 C 边界键，源码仍按窗口手改）；`T a[]`、`Box` 的迁移/弃用窗口见
  [spec §1.2](docs/language-spec.md#12-兼容承诺v10-起不再自称-c-超集)。字符串族链为
  `std::str::String` → `std::str::CharStr`（std 0.20）→ `core::CharStr`（v1.2 起零 import）；
  std 0.21 删除包内 `CharStr`，迁移期 core 遮蔽并 warn。
- **稳定性分档**：v1.0 起 C 核心、trait 语义、生成 C 命名契约、ABI、诊断格式与 CLI 子命令已冻结；
  v1.2/v1.3 新增面中，常量键折叠、接口值下标、函子签名糖、`print` / `println` 数据通道与
  `printf` 格式通道、C 边界默认 `strict`
  与 ADT 模式扩展（字面量 / 守卫 / 泛型 ADT）已冻结；UTF-16 类型对（`U16String` / `U16Str`）
  仍在冻结中，其余按 [stable-subset](docs/stable-subset.md) 的三档授权。

## 9. 构建、测试与贡献

从源码构建并安装（种子是冻结的 `bootstrap/ct-ast`，不需要旧编译器链）：

```sh
CT_SOURCE_DIR=. ./install.sh        # 装到 ~/.local/bin
```

开发门禁（仓库根目录；需要 `cc`、`diff`、`git`、`python3`）：

- `bash selfhost/check-all.sh`：一键跑完 13 道硬门禁（先过 G0 规范落地、G8 版本一致性两道治理门禁）：
  `test/run.sh`、`test/pkg/run.sh`、`check-ast.sh`、`check-warnings.sh`、`check-semantics.sh`、
  `test/docs/check-docs.py`、`check-goldens-ast.sh`、`check-seed.sh`、`test/security/run.sh`、
  `test/ast/lib_contract.sh`、`check-c-quality.sh`、`check-abi-quality.sh`；
  末尾的 acceptance 探针只报告、不阻塞；
- `bash tools/ci-gates.sh g1 g2 g4 g5 g6 g7 g9`：逐条跑七道治理门禁并打印每道的退出码
  （CI 的 Linux `ubuntu-gcc` 与 macOS `macos-clang` 主 job 都显式执行这一条；前置检查
  Python >= 3.7，缺脚本或依赖直接失败，不 skip）；
- `python3 tools/check-feature-matrix.py --strict`：特性 × 样例 × 测试矩阵（不在 13 道硬门禁内，
  由 `tools/check.sh` 的治理门禁调用）。

改动前先读 [AGENTS.md](AGENTS.md)；问题与建议开
[Issue](https://github.com/samxxu/ct-lang/issues)；安全问题见 §10，不要在公开 issue 里贴可利用细节。

## 10. 许可

GPL-3.0-or-later（编译器本体，见 [LICENSE](LICENSE)；`-or-later` 的版本声明在
[LICENSE.EXCEPTION](LICENSE.EXCEPTION) 开头）。生成的 `.c` / `.h` 与你的 `.ct` **不受 GPL 约束**
（[LICENSE.EXCEPTION](LICENSE.EXCEPTION)）；`examples/`、`test/`、`editors/` 为 MIT，条款写在同一文件；
其余（含 `docs/`）为 GPL-3.0-or-later。安全问题、商业授权或其他许可例外联系 samxxu@gmail.com。
作者 Sam X. Xu。
