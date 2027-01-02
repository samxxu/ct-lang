# Ct 入门教程

> 中文 · [English](tutorial.en.md)

> **适用版本**：当前主线 **ct-ast**（不在此固定版本号，实际版本以 `ct -v` 为准）。本教程只使用
> `examples/**` 与 `test/**` 中已被门禁跑过的写法，每条命令都可以直接粘贴执行；语法细节以
> [language-spec](language-spec.md) 为准。
>
> 读完你会知道：怎么装、怎么编译第一个程序、生成物长什么样、方法派发怎么写、接口怎么装箱、
> 多文件怎么组织、内存怎么管、`map` 怎么把 trait 绑到已有 C 库，以及哪些写法会直接报错。

## 目录（26 章）

**入门路径**（先跑起来，再补概念）：

1. [安装](#0-安装)：装好 `ct`，确认 `ct -v`。
2. [第一个程序](#1-第一个程序一个-trait一个-struct一次实现)：`examples/01_greeter`，一个 trait、一个 struct、一次实现。
3. [接口值与 `String` 最小样例](#11-最小样例接口值与-string)：先看接口值怎么装箱，再看 `String` 怎么用。
4. [trait 当类型（接口多态）](#6-trait-当类型接口多态) 与 [`String` / `Str`](#22-string--str拥有还是借用phase-80v0800-起可用)。
5. [ADT / `match`](#18-最小-adt-与-matchphase-84v0840-起可用)。
6. [泛型](#105-泛型函数一份源码多种类型) 与 [泛型 struct / 容器](#108-泛型-structvec--map-与容器-foreach)。
7. [高级 / C 互操作](#9-map-与-bindings把-trait-绑到已有的-c-库)：`map` / bindings，以及 §9 之后的[核心范式](#核心范式字符串起手--工厂藏构建--对象方法链)（C 互操作章）与 §10 之后的专题。

**全部 26 章**（编号保持原样、不重排；无编号的「核心范式」已移到 §9 之后作为 C 互操作章）：

- [0. 安装](#0-安装)
- [1. 第一个程序：一个 trait、一个 struct、一次实现](#1-第一个程序一个-trait一个-struct一次实现)
- [2. 看懂生成物：命名契约](#2-看懂生成物命名契约)
- [3. 方法派发：接收者可以是什么](#3-方法派发接收者可以是什么)
- [4. 多个 trait 与对象协作](#4-多个-trait-与对象协作)
- [5. 组合、数组与堆对象](#5-组合数组与堆对象)
- [6. trait 当类型：接口多态](#6-trait-当类型接口多态)
- [7. 模块化：namespace、import、pub、多文件](#7-模块化namespaceimportpub多文件)
- [8. 内存：Drop、delete、own、泄漏告警](#8-内存dropdeleteown泄漏告警)
- [9. map 与 bindings：把 trait 绑到已有的 C 库](#9-map-与-bindings把-trait-绑到已有的-c-库)
- [核心范式：字符串起手 → 工厂藏构建 → 对象方法链](#核心范式字符串起手--工厂藏构建--对象方法链)
- [10. 内置层、std 包与语言特性专题](#10-内置层std-包与语言特性专题)
- [11. 命令行速查](#11-命令行速查)
- [12. 会踩的坑](#12-会踩的坑)
- [13. 链中物化 $name（Phase 76，v0.76.0 起可用）](#13-链中物化-namephase-76v0760-起可用)
- [14. 可选链 `?.` / `?[`（Phase 53，v0.53.0 起可用）](#14-可选链---phase-53v0530-起可用)
- [15. ref / out 参数（Phase 78，v0.78.0 起可用）](#15-ref--out-参数phase-78v0780-起可用)
- [16. 可选的类型检查：`ct check --types`（Phase 32）](#16-可选的类型检查ct-check---typesphase-32)
- [17. Box<T> 与 new（Phase 81，v0.81.0 起可用）](#17-box-与-newphase-81v0810-起可用)
- [18. 最小 ADT 与 match（Phase 84，v0.84.0 起可用）](#18-最小-adt-与-matchphase-84v0840-起可用)
- [19. 词法边界：长名字、长字符串与相邻字面量](#19-词法边界长名字长字符串与相邻字面量v0-ph-86v1-ph-2-s1a-0-c2o-起按需)
- [20. 解析器/检查器的判别式：先切片，再换 match（已迁 selfhost/README）](#20-解析器检查器的判别式先切片再换-matchv0-ph-87v0870)
- [21. 发射器切片与自举不动点：日常 2 轮，tag 前 3 轮（已迁 selfhost/README）](#21-发射器切片与自举不动点日常-2-轮tag-前-3-轮v0-ph-88v0880)
- [22. String / Str：拥有还是借用（Phase 80，v0.80.0 起可用）](#22-string--str拥有还是借用phase-80v0800-起可用)
- [23. 切片：长度跟着指针走（Phase 79，v0.79.0 起可用）](#23-切片-t长度跟着指针走phase-79v0790-起可用)
- [24. 下一步](#24-下一步)

**按层阅读（备选）**：值 / 所有权 → §1–§5、§8；借用视图 → §22、§23；句柄 → §17；ADT → §18；
模块与 `map` / std → §7、§9、§10；参数糖 `ref` / `out` → §15。稳定章节以**实跑过的命令**为锚
（`examples/**` / `test/**` 的门禁用例），本教程不再逐字重述 spec。

## 0. 安装

需要三样东西：一个 C 编译器（`cc`，macOS 的 clang 或 GCC ≥ 8）、`curl` 或 `wget`、`tar`。

```sh
curl -fsSL https://raw.githubusercontent.com/samxxu/ct-lang/v1.9.0/install.sh | sh
```

它会：下载源码归档 → 本地四级自举（L0 → L1 → L2 → **ct-ast**）→ 把 `ct` 装到 `~/.local/bin`
→ 用符号链接补上 `ctc` 别名。只下载源码，**不下载预编译二进制**，也不需要 `git`。

```sh
ct -v            # ct v<版本>        （安装入口，能力最全；版本以实际输出为准）
ctc -v           # ctc v<版本>       （兼容别名，同一个二进制）
```

| 需求 | 做法 |
| --- | --- |
| 装到别处 | `install.sh --prefix "$HOME/bin"` |
| 装指定版本 | `install.sh --version <tag>`（默认装 `main`；`<tag>` 形如 `v<major>.<minor>.<patch>`，以 release 页为准） |
| 从本地 clone 装（离线） | `CT_SOURCE_DIR=. sh install.sh` |
| 换编译器 | `CC=gcc sh install.sh` |
| 只想临时试一下 | `CT_SOURCE_DIR=. sh install.sh --prefix /tmp/ct-try/bin`（装进临时前缀，删 `/tmp/ct-try` 即清理） |

`install.sh` 是本仓库**唯一**的安装脚本：没有 Makefile、没有第三方依赖、不进编译路径。
GCC ≥ 8 用户不必手工加 `-Wno-format-truncation`，脚本会自己探测。

## 1. 第一个程序：一个 trait、一个 struct、一次实现

`.ct` 文件就是「普通 C 代码 + 几个声明式构造」的混合体。下面这个文件只多了 `trait`、`impl`
与一个工厂（完整版见 [examples/01_greeter/greeter.ct](../examples/01_greeter/greeter.ct)）：

```ct
trait Greeter {
    void greet();
    void greet_name(String name);
}

struct Person {
    String name;
    int age;
} use Greeter;

impl Greeter for Person {
    void greet() {
        printf("Hello, I'm ");
        self->name.print();
        printf(", age %d\n", self->age);
    }
    void greet_name(String name) {
        printf("Hello ");
        name.print();
        printf(", I'm ");
        self->name.print();
        printf("\n");
    }
}

/* 工厂：字段顺序与默认值属于实现，调用点只给业务参数。 */
static Person person(String name, int age) {
    Person p = { .name = name, .age = age };
    return p;
}

int main() {
    Person p = person("Tom", 36);
    String jerry = "Jerry";
    p.greet();
    p.greet_name(jerry);
    return 0;
}
```

三条命令跑起来：

```sh
ct hello.ct -o hello.c        # 生成 hello.c（普通 .ct 不写 .h；只有 .h.ct 单元才写）
cc hello.c -o hello           # 生成物是普通 C，编译器只需看到 .c
./hello
```

```text
Hello, I'm Tom, age 36
Hello Jerry, I'm Tom
```

三件事要记住：

1. **`self` 是隐式的**。`impl` 里的方法体直接写 `self->name`，不用声明参数，也不用强转。
2. **`use Greeter` 放在 struct 收尾处**，决定这个 struct 带哪些 vptr 字段。
3. **`impl` 必须实现 trait 的每一个方法**，少一个就编译期报错。
4. **`name` 用 `String` 而不是 `char *`**：字符串字段要拥有数据；只借用时写 `Str`（§22）。
   打印走 `print()` / `println()`，不再把字段塞给 `printf("%s")`。

`String` / `Str` 的取舍与 `print()` / `println()` 的完整规则在第 22 章；这里先按示例用即可。

### 1.1 最小样例：接口值与 `String`

第一个程序已经用了 trait 方法；下面把「接口值」和「`String`」各压缩成一个最小样例。两者都是纯 Ct，
不含 `char *` 或 C 互操作——C 边界留到 §9 与「核心范式」章。

**接口值**：把 trait 名当类型写，就得到 `{ self, vt }` 胖指针；`Show s = one;` 是装箱
（[完整章节](#6-trait-当类型接口多态)）：

```ct
trait Show { void show(); }

struct Lit { int v; } use Show;

impl Show for Lit {
    void show() { printf("%d\n", self->v); }
}

int main(void)
{
    Lit one = { .v = 1 };
    Show s = one;          /* 装箱：{ &one, &Lit_Show_vtable } */
    s.show();              /* 1 */
    return 0;
}
```

**`String`**：拥有数据的字符串；字面量可直接初始化，`as_str()` 借出 `Str` 视图，`release()` 结束所有权
（[完整章节](#22-string--str拥有还是借用phase-80v0800-起可用)、
[examples/40_str_ownership](../examples/40_str_ownership/str_ownership.ct)）：

```ct
int main(void)
{
    String who = "ct";
    Str prefix = "hello, ";
    String msg = prefix.concat(who.as_str());
    msg.println();         /* hello, ct */
    msg.release();
    return 0;
}
```

判定只有一条：这份数据过了这行还要活着 → `String`；只看一眼 → `Str`。

## 2. 看懂生成物：命名契约

生成的 C 是可读的，规则固定（[language-spec §5](language-spec.md)）：

| 产物 | 规则 | 例子 |
| --- | --- | --- |
| vtable 类型 | `<Trait>_vtbl` | `struct Greeter_vtbl` |
| 接口值类型 | `<Trait>_iface` | `struct Greeter_iface`（`{ self, vt }` 胖指针） |
| struct 里的 vptr 字段 | `__<trait 小写>_vptr` | `__greeter_vptr` |
| 方法实现 | `<Struct>_<Trait>_<method>` | `Person_Greeter_greet` |
| vtable 变量 | `<Struct>_<Trait>_vtable` | `Person_Greeter_vtable` |
| 隐式参数 | 固定 `self`，体内强转目标固定 `_self` | — |

把 `hello.ct` 展开后，`p.greet();` 变成 `p.__greeter_vptr->greet(&p);`——**所有方法调用都是
vptr 调用**，没有类型检查、没有特例。这就是它「不做优化、生成物可读」的意思。

## 3. 方法派发：接收者可以是什么

同一套 `对象.方法()` 重写覆盖多种接收者形态（见 [examples/03_receivers](../examples/03_receivers/receivers.ct)、
[examples/04_rvalue](../examples/04_rvalue/rvalue.ct)、[examples/05_body_dispatch](../examples/05_body_dispatch/body_dispatch.ct)）：

| 写法 | 生成 |
| --- | --- |
| `p.greet();` | `p.__greeter_vptr->greet(&p);` |
| `q->greet();`（`q` 是 `Person *`） | `q->__greeter_vptr->greet(q);` |
| `ps[i].greet();` | 先算下标，再取 vptr |
| `slots[0]->greet();`（指针数组元素） | 同上，元素当指针用 |
| `b.who->greet();`（字段链） | 逐级解引用后派发 |
| `make_person("Ann", 30).greet();` | 接收者**只求值一次**，提升到临时变量 |
| `impl` 方法体里的 `self->lhs->emit();` / `o->m();` / `one.m();` | 同样走 vptr——递归数据结构靠它 |

`examples/05_body_dispatch` 用一棵 `Add`/`Num` 树演示最后一条：这正是编译器自己遍历 AST 的手法。

## 4. 多个 trait 与对象协作

一个 struct 可以 `use` 多个 trait，同一个 trait 也可以落在多个 struct 上各给一份实现
（[examples/02_market](../examples/02_market/market.ct)）：

```ct
trait Purse { int balance(); int spend(int amount); void earn(int amount); }
trait Reporter { void report(); }

struct Trader { String name; int coins; } use Purse, Reporter;
struct Shop   { String name; int price; int units; int coins; } use Purse, Reporter;

impl Purse for Trader {
    int spend(int amount) {
        if (amount > self->coins) { return 0; }   /* 钱不够，拒绝 */
        self->coins -= amount;
        return amount;
    }
    ...
}

impl Purse for Shop {
    int spend(int amount) {
        printf("shop ");
        self->name.print();
        printf(" never spends %d\n", amount);
        return 0;                                 /* 店家永远不花钱 */
    }
    ...
}
```

对象之间的交互就写在普通 C 代码里：`fruit.earn(alice.spend(fruit.price() * n))` —— 返回值在对象
之间流转，每一跳都按各自的 vtable 派发。trait 在这里的作用是**约束形状**，不是继承。

## 5. 组合、数组与堆对象

> **B-7 边界（先读）**：本节演示的 `Person *` / `malloc` 是**结构体引用与生命周期**形态
> （E4/E2 例外），不是日常首选。单对象堆分配优先 §17 的 `Box<T>` + `new`；只有接 C、或样例的
> 课题就是 `delete` / `own` 的释放时点时，才保留 §5 的指针写法。

struct 字段可以直接用别的 struct 的**指针**；数组、堆对象的 vptr 由编译器补
（[language-spec §4.4 / §4.7](language-spec.md)；下面片段沿用第 1 章的 `Person` / `Greeter`）：

```ct
struct Box { Person *who; };

Person p = { .name = "Tom" };               /* 声明处补 vptr */
Person ps[2];
ps[0].name = "Ann";                         /* 数组：逐元素写 vptr（循环变量固定 __ct_i） */
Person *q = malloc(sizeof(struct Person));  /* 堆对象：声明后自动写 vptr */
q->name = "Bob";
Box b = { .who = q };

p.greet();        /* hi Tom */
ps[0].greet();    /* hi Ann */
b.who->greet();   /* hi Bob */
delete q;
```

三条实用规则：

- **数组只能** `Type name[<n>];`——无初始化式、下标必须是常量。
- **堆对象**只认 `T *p = malloc(sizeof(struct T));` / `calloc(...)` 这两类初始化，写完即补 vptr。
- **文件作用域的 struct 对象**由编译器生成的构造器 `__ct_init`（`__attribute__((constructor))`）在
  `main` 之前写 vptr，因此全局实例也能直接派发。

## 6. trait 当类型：接口多态

把 trait 名当类型写，就得到「接口值」——一个自带 vtable 指针的胖指针（[language-spec §4.8](language-spec.md)）：

```ct
trait Node { void show(); }

struct Lit { int v; } use Node;
struct Add { Node lhs; Node rhs; } use Node;   /* 接口作为字段 */

impl Node for Lit {
    void show() { printf("%d", self->v); }
}

impl Node for Add {
    void show() {
        printf("(");
        self->lhs.show();                      /* 值字段派发：lhs.vt->show(lhs.self) */
        printf(" + ");
        self->rhs.show();
        printf(")");
    }
}

int main(void) {
    Lit one = { .v = 1 };
    Lit two = { .v = 2 };
    Add sum;
    sum.lhs = one;                             /* 语句赋值时自动装箱 */
    sum.rhs = two;
    sum.show();                                /* (1 + 2) */
    return 0;
}
```

完整可运行版本见 [examples/06_iface_field](../examples/06_iface_field/iface_field.ct)，输出 `(1 + 2)`。

装箱规则：

| 写法 | 结果 |
| --- | --- |
| `Node n;` | 空接口值 `{0, 0}`——**派发即崩**，与 C 一致 |
| `Node n = p;` | 装箱：`(struct Node_iface){ &p, &Lit_Node_vtable }` |
| `Node n = q;`（`q` 是 `Lit *`） | `self` 取 `q` 本身，不加 `&` |
| `n = p;` | 按 `n` 声明的 trait 装箱 |
| `void f(Node n);` + `f(p);` | 实参按签名里的 trait 装箱 |
| `Node n = f();`（返回接口） | 直接用返回的胖指针 |

ct-ast 还放宽了 L0 的三条限制：接口**数组**、接口**数组字段**、以及**构造点装箱**都能用
（`test/cases/**` 与 `docs/language-spec.md §4.8` 有逐条对照）。

### 6.1 接口值下标：`s[k]` / `s[k] = v`（I2 / D-034，v1.2 起可用）

接口值也能用下标，但这是 **trait 声明给的方法**，不是新容器协议：在 trait 方法签名的参数
列表之后、`;` 之前写上下文修饰词 `index`（如 `int get(int k) index;`；`index` 不是保留字，
其它位置仍是普通标识符），该方法就成为“接口值可下标”的读版本；再声明
`void set(int k, int v) index;` 后 `s[k] = v` 也能写。读只看 trait 声明、按键的静态类型
逐字匹配（字符串字面量的静态类型是 C 字符串指针，`Str` 形参不命中，需先把键绑成 `Str`
变量），写要求 `set` 返回 `void` 且键类型匹配；trait 没声明 `index set` 时写入是编译期
硬错，不存在“只读实现被静默写入”的运行期分支。它不新增 vtable 槽，生成 C 与显式
`s.get(k)` / `s.set(k, v)` 同形；具体 struct 的 `x[k]` 仍走 §4.64 的固有 `impl`，两者不
互相兜底——想用接口值下标就先把值装进接口变量。完整样例见
[examples/71_iface_subscript](../examples/71_iface_subscript/prog.ct)，细节见
[language-spec §4.80](language-spec.md)。

### 6.2 常量键折叠：`p["x"]` → `p.x`（I1 / D-031，v1.2 起可用）

读形态的字符串字面量键如果正好是 **非指针用户 struct 值**的字段名，编译器在解析期把它折成字段访问；
生成物与手写 `p.x` 同形，没有 `get` 调用、没有临时量
（[examples/70_const_key_fold](../examples/70_const_key_fold/prog.ct)）：

```ct
struct Point { int x; int y; }

int main(void)
{
    Point p;
    p.x = 7;
    p.y = 9;
    printf("%d %d\n", p["x"], p["y"]);   /* 7 9 */
    return 0;
}
```

- **只折叠读形态**：`p["x"] = v`、`p["x"] += v`、`p["x"]++` / `--` 仍走 §4.64 的写规则，不折叠；
  `&p["x"]` 是读位置，可折成 `&p.x`。
- **键必须逐字命中字段**：单个、无转义、无拼接的字符串字面量；变量键、`'x'` 字符字面量、
  嵌套键 `p["a"]["b"]`、数组 / 切片 / 容器 / 接口值都不在本节。
- **优先级**：字段命中且类型没有匹配的实例 `get(char *)` → 折叠；字段与 `get` 同时命中 → 编译期
  歧义硬错（D031-1）；字段未命中但有 `get` → 交回既有 `get` 解析；两者都没有 → 未知字段硬错（D031-2）。
- 规范见 [language-spec §4.79](language-spec.md#479-常量键折叠v1-ph-2-s8a仅-ct-ast)，裁定见
  [D-031](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-031.md)。

I2（接口值下标 `s[k]` / `s[k] = v`）是另一套机制，见 §6.1；两者边界是「struct 字段读」vs
「trait 的 `index` 方法槽」，§4.79 / §4.80 有逐条对照。

## 7. 模块化：namespace、import、pub、多文件

一个文件一个单元，`ct build` 把多个单元编到同一目录。三个关键字分工明确：

```ct
/* shapes.h.ct —— 文件名以 .h 结尾时，同时发布 shapes.h，供其它单元共享类型 */
pub trait Speak { void hi(); }
pub struct Dog { int n; } use Speak;
```

```ct
/* impl_dog.h.ct —— 承载 impl 的单元必须写成 .h.ct 才能被 import；
   impl 与它建的 vtable 都是 static，只在本单元可见 */
import shapes;
#include <stdio.h>

impl Speak for Dog {
    void hi() { printf("woof %d\n", self->n); }
}

static Dog g_dog = { .n = 7 };
pub struct Dog *dog_get(void);
struct Dog *dog_get(void) { return &g_dog; }
```

```ct
/* main.ct —— 只看得见类型和访问器，靠指针上的 vptr 派发 */
import shapes;
import impl_dog;

int main(void) { dog_get()->hi(); return 0; }
```

```sh
ct build -I . main.ct -o app        # 默认：生成的 C 放进 .ctbuild/，一步产出可执行文件 app
./app                               # woof 7（shapes.h.ct / impl_dog.h.ct / main.ct）
ct build --emit-c -I . main.ct -o build   # 只发 C：用户 TU + ct_runtime.c/.h，并打印建议的 cc 行
ct build --emit-c=single -I . main.ct -o one  # 单文件：用户代码在前，运行时段后置
```

要点：

- **`pub` 才导出**。`pub` 的函数/struct/trait 写进 `.h`；`impl` 的方法与 vtable 永远 `static`。
- **承载 `impl` 的单元要写成 `.h.ct`**：`import x;` 接受 `x.h.ct` 或映射单元 `x.m.ct`；普通 `.ct`
  不发布接口、不能导入（写 `import impl_dog;` 时磁盘上必须是 `impl_dog.h.ct`；同一 root 下
  `x.h.ct` 与 `x.m.ct` 并存报 import 歧义；完整规则见 `language-spec` §4.10）。
- **跨单元只走指针 + vptr**：vtable 符号不出单元，「把对象传出去」比「把类型传出去」更省事。
- **`namespace a;` 是文件级声明**（分号式），块式 `namespace A { … }` 会被拒绝；目录也可以用
  `--ns-root <dir>` 映射成 namespace（`src/hal/uart.h.ct` → `hal`）。
- **跨命名空间调用必须带限定**：`a::one()`、`Point::size(p)`；裸调用只在同命名空间内合法。
- **`import` 支持别名**：`import app::model::Point as Point;`。

以上写法在 `test/modules/{split,ns_funcs,ns_qual,ns_dir}` 里是每日回归的一部分。

## 8. 内存：Drop、delete、own、泄漏告警

> **日常首选**：单对象堆分配用 §17 的 `Box<T>` + `new`，释放用 `.release()`；本节保留
> `malloc` / `own T *` / `delete`，因为它们是**句柄协议与泄漏告警的行为本体**（E2 生命周期例外），
> 也是 C 互操作的逃生通道。不要为了“去指针”把本节样例改成 `Box`——那会删掉被演示的释放时点。

三种释放手段，按需要选（`test/modules/autodrop`、`test/modules/leak`）。
完整的所有权、工厂与池化实践见 [memory-guide](memory-guide.md)（其中记录了 AutoDrop 缺陷 SH-33 已于 0.16.0 修复）。

```ct
#include <stdio.h>
#include <stdlib.h>

struct Box { int n; } use Drop;

impl Drop for Box {
    void drop() { printf("drop %d\n", self->n); }
}

int main(void) {
    Box *p = malloc(sizeof(struct Box));
    p->n = 1;
    delete p;                     /* -> if (p) { Box_Drop_drop(p); free(p); p = 0; } */

    {
        own Box *b = malloc(sizeof(struct Box));
        b->n = 2;                 /* 作用域出口自动释放 */
    }

    Box *leak = malloc(sizeof(struct Box));
    leak->n = 3;
    return 0;                     /* 未释放：编译期告警 */
}
```

运行结果是 `drop 1` 之后紧接 `drop 2`，外加一条告警：

```sh
$ ct leak.ct -o leak.c
leak.ct:20: warning: potential leak: 'leak' (Box*) allocated but never deleted
```

- **`delete p;`** 立刻释放：有 `Drop` 就先调 `drop()`，再 `free`，**并把可赋值的实参置空**
  （`p = 0;`），所以之后 `p == 0` 恒成立，不需要手工清空；实参不是左值（如 `delete get();`）时
  只释放、不赋值。
- **`own T *p = malloc(...)`** 交所有权：作用域闭合 `}` 与每个 `return` 之前自动释放，
  按声明逆序；重新赋值或把 `p` 当独立右值传出（`q = p;`、`return p;`）即视为所有权转移，不再兜底。
  约束：必须是带 `use Drop` 的**结构体指针**、必须由 `malloc`/`calloc` 初始化；`}` 必须位于
  **行首**，`return` 则没有位置要求（行内的 `if (c) return 1;` 同样会在分支内注入释放）。
  该「行首」要求其实只属于冻结的 L2 行重写管线。
- **泄漏是告警不是错误**，格式固定：

```sh
$ ct leak.ct -o leak.c
leak.ct:20: warning: potential leak: 'leak' (Box*) allocated but never deleted

$ ct --diagnostics=json leak.ct -o leak.c    # 机器可读，写 stdout
```

逃逸判定是**保守**的（宁可漏放，不可错放）。要让它闭嘴就真的释放，不要指望它猜。

### 8.1 块级 `defer`

`defer { … }` 在块退出时按后进先出执行，覆盖正常落出、`return`、`break`、`continue`；
同一块内它先于 `own` 的自动释放。只收块形态，且只能在函数体内使用。

```ct
int read_file(const char *path)
{
    FILE *f = fopen(path, "rb");
    if (!f) return -1;
    defer { fclose(f); }
    return parse(f);
}
```

`return expr` 会先把值存进临时量再跑 defer，所以 defer 里改写局部变量不会改变返回值。
`goto` 跨出带 defer 的块是硬错；defer 内禁止 `return` / `break` / `continue` / 嵌套 defer。
可运行样例见 `examples/42_defer`。

## 9. `map` 与 bindings：把 trait 绑到已有的 C 库

> **C 互操作边界（B-7）**：整节都是 Ct↔C 接缝，`char *`、`->`、`#include` 是库/ABI 的一部分；
> 不要在这里按“去指针”改写签名。普通 Ct 代码的写法见 §1–§8、§15–§23。

不想为了用 C 库而改库的代码，就用 `map` 把一个**已声明的全局实例**绑定成 trait 实现。
这是把假 HAL 接进 Ct 的官方做法（[test/bindings/mock-hal/uart.h.ct](../test/bindings/mock-hal/uart.h.ct)）：

```ct
#include "mock_hal.h"          /* 直通，让你看见库的真实声明 */

trait Controller { int send(char *buf, int len); }

struct mock_uart { int fd; };  /* 镜像库里的布局 */
struct mock_uart uart1;        /* 必须是已声明的全局变量 */

map trait Controller for instance uart1 {
    send(buf, len) -> mock_uart_send(&uart1, buf, len);
}

pub int mock_hal_send(char *buf, int len) {
    Controller c;
    c = uart1;                 /* 用实例级 vtable 装箱：Uart 不必 use Controller */
    return c.send(buf, len);
}
```

编译器为实例发射 `<实例>_<Trait>_<方法>` 包装函数与 `<实例>_<Trait>_vtable`，`c.send(...)` 经它派发。
硬约束：实例必须是文件作用域全局；绑定要覆盖 trait 的**每个**方法且**只绑一次**；`->` 右侧只接受
受限的调用子集（字面量、可见名字、以实例为根的成员路径）。

`map` 只在 **ct-ast** 支持，L0 与 L2 都不认识。可直接跑的完整例子见
[examples/08_map_binding/](../examples/08_map_binding/map_binding.ct)（两个实例、各自一份 vtable）。

### 9.1 零成本映射：`.m.ct` 与类型宿主

不需要对象、也不想要 wrapper 时，把映射写进后缀 `.m.ct` 的**映射单元**。它只承载 `#include` /
`#define`、`pub trait` 与 `map`，**不产生任何 `.c` / `.h`**；文件所在目录必须等于它的 `namespace`：

```ct
/* libc/libc.m.ct */
#include <stdlib.h>

namespace libc;

pub trait Env { char *get(char *name); }

map trait Env for namespace libc {
    get(name) -> getenv(name);
}
```

```ct
/* main.ct */
import libc::libc;

int main(void)
{
    char *home = libc::Env::get("HOME");
    ...
}
```

`ct build --emit-c main.ct -o out/` 产出 `main.c` 与独立的 `ct_runtime.c/.h`（没有内嵌运行时），调用点被直接替换成 `getenv(("HOME"))`；
prologue 的 `#include <stdlib.h>` 已展开进 `main.c`，没有 wrapper、没有 vtable。类型宿主同理：
`map trait CStr for type char *` 让 `char a[] = "42"; a.to_int()` 直接变成 `atoi((a))`。
可运行例子见 `test/modules/map_unit{,_type,_cross}`。

### 9.2 伴生 C shim：recipe 写不出的形状

recipe 只能写**一次顶层调用**，宏、全局量、需要转换的调用都写不了。给映射单元加一对同目录同名的
C 文件 `<base>.shim.h` / `<base>.shim.c`，把适配写在里面，recipe 绑到它：

**C 对照**（shim）：

```c
/* posix/socket.shim.h —— 头文件式 shim，没有 .shim.c */
#include <errno.h>
#include <sys/socket.h>

static inline int ct_sock_pair(int *sv) { return socketpair(AF_UNIX, SOCK_STREAM, 0, sv); }
static inline int ct_sock_errno(void) { return errno; }
```

```ct
/* posix/socket.m.ct */
namespace posix;

pub trait Socket { int pair(int *sv); int err(); }

map trait Socket for namespace posix {
    pair(sv) -> ct_sock_pair(sv);
    err() -> ct_sock_errno();
}
```

消费者的生成 `.c` 自动带上 `#include "socket.shim.h"`，`ct build` 组出的 `cc` 命令行自动加
`-I <shim 目录>`（有 `.shim.c` 时同时把它列为源文件）。`posix::Socket::err()` 于是展开成
`ct_sock_errno()`。完整例子见 `test/bindings/posix-socket/`；改了 shim 会让消费者重建。
有 `.shim.c` 却没有 `.shim.h` 时报 `a shim source needs a matching .shim.h`。
C 头文件里的 `enum` 常量 Ct 也不认识（全大写拼写只是撞上宏启发式，不算解析），同样用这层 shim
包成函数再绑定；判据与各类符号见 [language-spec §4.43](language-spec.md)。

### 9.3 原样块：`#ct-raw`

映射 / shim 之外的第三种接法：把一段 C **逐字节**带进生成的 `.c`。`#ct-raw` 与 `#ct-endraw`
必须各占一行且位于第 1 列，块内文本不经过词法/语法分析：

```ct
#ct-raw
#define TRIPLE(x) ((x) * 3)
static int raw_helper(int n) { return n + 1; }
#ct-endraw
```

生成物在块后写一行 `#line`（恢复到块后的源行号）；`--no-line` 只去掉这行锚点，块内容不变。
一个块上限 65536 字节（形式上限 `TEXT_LIMIT`，只作资源保护）；`.m.ct` 仍只接受 `#include` / `#define`；ct-ast 自身的源码不得使用块。
规则与诊断见 [language-spec §4.41](language-spec.md#441-raw-透传ct-rawphase-173仅-ct-ast)。

## 核心范式：字符串起手 → 工厂藏构建 → 对象方法链

> **本章位置（DOC-102）**：这是 **C 互操作**的完整走读章，已从教程开头移到 §9 之后；开头按
> 「安装 → 第一个程序 → trait/接口 → `String` → ADT/`match` → 泛型 → 高级/C 互操作」排列。
> 日常代码先读 §1–§8、§15–§23；只有接 C 库、shim 或映射单元时才回到本章。

> **C 互操作边界（B-7）**：本节与 §9 的 `char *` / `map trait` 是 **C 映射单元的 ABI**（factory
> 挂在映射后的宿主上），不是普通 Ct 字符串写法。日常代码用 §1–§8、§15–§23 的 `String` / `Str` /
> `Vec` / `Map` / `Box` / 切片 / `ref`·`out`；边界的逐文件理由见
> [pointer-free-exemptions](https://github.com/samxxu/ct-governance/blob/main/docs/planning/pointer-free-exemptions.md)。

Ct 最主要的编程范式只有一句话，三段顺序固定：

1. **起点是字符串**，不是构造器。
2. **通过 factory 创建由 trait 定义的对象类型**，不是 struct；struct 是实现细节，不出现在使用者代码里。
3. **链式调用挂在接口上**，配置方法返回同一接口类型。

这三段、两档路径的判断依据、当前断点都只在
[language-spec §4.10.1](language-spec.md#4101-链式构建器范式权威定义与两档路径) 完整讲一次，本节不重复，
只按它走读样例。

**先选档，再看样例**（判断依据同见 §4.10.1）：

| 你的对象 | 走哪档 | 本教程样例 |
| --- | --- | --- |
| 无状态、单一实现、调用方不需要面向接口 | 轻量：基本类型直接挂方法，方法返回自身类型 | [最小机制](#最小机制轻量路径字符串切分) |
| 有状态、多种实现、调用方要面向接口 | 完整：字符串 → factory → trait 对象 → 接口链 | 下面的 HTTP 走读 |

轻量路径不是错写法；简单转换套接口只是绕。

**注意**：本节 HTTP 走读展示的是完整路径的**目标形态**。在 v0.88.3 上它仍不能原样跑：第 2 段
（字符串 factory → trait 对象）仍受 §4.10.1 的跨单元 / 装箱边界约束；第 3 段「接口值落变量后逐跳」
已可跑（SH-72 / SH-74），一条表达式连跳也已由 SH-110 解除；跨单元 factory / 装箱边界仍按
§4.10.1 核对。所以可运行版
[examples/47_chain_factory](../examples/47_chain_factory/src/main.ct) 是**静态宿主形态**：宿主在映射单元
内部是 struct，使用者代码里看不到它。先看调用点：

```ct
//@ct-requires: ct-ast
import http::http;              /* 工厂与对象方法都由这个映射单元提供 */

#include <stdio.h>

int main(void)
{
    /* 1. 字符串起手：接收者还是 char *，method("GET") 是挂在 char * 上的工厂。 */
    /* 2. 从 .method("GET") 返回开始，接收者已经是请求对象；                   */
    /*    header()/timeout() 都按值返回对象本身，所以能继续链。                */
    int status = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .timeout(3000)
                     .send()
                     .status();     /* 3. send() 返回响应对象；status() 在它上面收口 */

    /* 4. 同一条入口再走一次：工厂每次都产出一个新请求对象，链之间互不影响。 */
    char *body = "https://api.example.com/users"
                     .method("GET")
                     .header("Accept", "application/json")
                     .send()
                     .body();

    printf("%d %s\n", status, body);   /* 200 {"users":3} */
    return 0;
}
```

这段代码没有把「请求对象怎么搭」泄漏到调用点。三层接收者与三个文件的分工是：

**第 1 层：`char *` 只挂工厂。** `http.m.ct` 里的映射把 `method()` 绑到 C 函数
`http_request_new()`：

```ct
pub type CRequest = struct HttpRequest;
pub type CResponse = struct HttpResponse;

pub trait HttpEntry {
    CRequest method(char *verb);
}

map trait HttpEntry for type char * {
    method(s, verb) -> http_request_new(s, verb);
}
```

**第 2 层：请求对象的配置方法都返回宿主本身。** `CRequest` 是内部宿主别名（实现细节，调用点
看不到它）；`header()` / `timeout()` 的返回类型就是它，所以每一跳之后接收者仍是同一个对象类型，
链不会断：

```ct
pub trait RequestBuilder {
    CRequest header(char *name, char *value);
    CRequest timeout(int ms);
    CResponse send();
}

map trait RequestBuilder for type CRequest {
    header(r, name, value) -> http_request_header(r, name, value);
    timeout(r, ms)         -> http_request_timeout(r, ms);
    send(r)                -> http_request_send(r);
}
```

**第 3 层：`send()` 换成响应对象。** 响应宿主上只挂收口方法：

```ct
pub trait ResponseView {
    int status();
    char *body();
}

map trait ResponseView for type CResponse {
    status(r) -> http_response_status(r);
    body(r)   -> http_response_body(r);
}
```

**构建与 stub 在 `http.shim.h`（普通 C）。** 工厂把字段一次填好；`send()` 是唯一将来接
curl 的位置，当前固定返回 200 + JSON：

**C 对照**（shim）：

```c
struct HttpRequest { char *url; char *verb; char *accept; int timeout_ms; int headers; };
struct HttpResponse { int status; char *body; };

static inline struct HttpRequest http_request_new(const char *url, const char *verb)
{
    struct HttpRequest r;
    r.url = (char *)url;
    r.verb = (char *)verb;
    r.accept = "";
    r.timeout_ms = 0;
    r.headers = 0;
    return r;
}

/* stub：不发网络。接 curl 时把这里换成 curl_easy_perform。 */
static inline struct HttpResponse http_request_send(struct HttpRequest r)
{
    struct HttpResponse resp;
    if (r.timeout_ms < 0) {
        resp.status = 408;
        resp.body = "stub: timeout";
    } else {
        resp.status = 200;
        resp.body = "{\"users\":3}";
    }
    return resp;
}
```

完整 shim 与其余三个函数见
[examples/47_chain_factory/src/http/http.shim.h](../examples/47_chain_factory/src/http/http.shim.h)。

生成物是一条嵌套 C 调用，没有 wrapper、vtable 或接口值：

**C 对照**（生成物）：

```c
int status = http_response_status((http_request_send((http_request_timeout(
    (http_request_header((http_request_new(("https://api.example.com/users"), ("GET"))),
                         ("Accept"), ("application/json"))), (3000))))));
```

跑一遍：

```sh
ct build examples/47_chain_factory/src/main.ct -o /tmp/http47
/tmp/http47
# 200 {"users":3}
```

### 最小机制（轻量路径：字符串切分）

上面那条是有状态的请求对象，必须走完整路径。如果只是对字符串做几次无状态转换，不需要对象，也
不需要 vtable——直接把方法挂到 `char *` 上，方法返回 `char *`，链就成立（完整程序见
[examples/48_string_steps](../examples/48_string_steps/src/main.ct)）：

```ct
import text::text;

int main(void)
{
    int n = "alpha,beta,gamma".split_once(',').split_once(',').len();
    char *last = "alpha,beta,gamma".split_once(',').split_once(',');
    printf("%s %d\n", last, n);   /* gamma 5 */
    return 0;
}
```

映射单元只有两张表，没有状态、没有接口值：

```ct
pub trait TextSteps {
    char *split_once(char sep);
    int len();
}

map trait TextSteps for type char * {
    split_once(s, sep) -> text_split_once(s, sep);
    len(s)            -> text_len(s);
}
```

生成物同样是嵌套裸 C 调用，`char *` 一路进、`char *` 一路出：

**C 对照**（生成物）：

```c
int n = text_len((text_split_once((text_split_once(("alpha,beta,gamma"), (','))), (','))));
```

```sh
ct build examples/48_string_steps/src/main.ct -o /tmp/text48
/tmp/text48
# gamma 5
```

**两档差在哪**：这一档没有对象、没有多实现、也没有接口值；一旦字符串要承载状态、或有多种实现、
或调用方要面向接口，就必须回到完整路径。判断依据见 [§4.10.1](language-spec.md#4101-链式构建器范式权威定义与两档路径)。

### 两个常见误读

**误读一：把「impl 方法不能作接收者」读成「Ct 不支持链式」。**
正确读法是：**两条路径要分开看**。类型宿主静态映射（本节）的每一跳都是 recipe 替换，
接收者可以是字面量、变量、Ct 已声明函数的调用结果，链任意长；经典 `impl` / 固有 `impl`
走派发路径，自 SH-110 起方法结果按 hop 物化后也可作下一跳接收者（只求值一次）。
所以「链式」在两条路径上都成立；历史边界见
[实测记录](https://github.com/samxxu/ct-governance/blob/main/docs/history/reports/chain-builder-paradigm/probe.md)。

**误读二：把「`char *` 上挂工厂」读成「给字符串加状态」。**
正确读法是：`char *` 宿主上**只挂工厂**，它没有字段、也不存状态；状态在工厂返回的
请求对象里（内部是 struct，属于实现细节）。`char *` 也不支持 `impl`（`impl Trait for char *` 报
`impl for undefined struct 'char'`）；方法只来自被导入的 `.m.ct` 映射单元，
没有导入就不存在，调用会报 `no method 'get' for type 'char *'`。

## 10. 内置层、`std` 包与语言特性专题

`std` 是独立的 **ct-pkg 包**（发布方 `ct`，包名 `std`，namespace 仍是 `std::<mod>`），不随本仓库
发布，也不在 `ct` 二进制里；`ct get` 把它写进共享 store 并写 v2 `ct.lock`，`ct build` 自动从 lock
补 store 的 include root，消费者不再手写 `-I`：

```sh
ct get --index <file> ct/std@0.20.0   # 或 ct get <git-url> / ct get ./local-checkout
ct build main.ct -o main
```

本构建**没有内置官方 pin 表**，也不按名字解析外部包：裸名 `std` 与 `ct/std` 都会给出明确诊断，
指向 git URL / 本地目录 / 显式索引；命名包必须写 `<publisher>/<name>` 并配 `--index` / `CT_INDEX`。
`ct get` 的输出把来源写成 `url@<包版本>`，tag 单列；旧工程的 `std/std` 锁只告警、不再自动迁移。

模块清单、入口 `import` 与完整 API 入口见 [std-catalog](std-catalog.md)；`Vec<T>` / `Map<K,V>` 是
编译器内置层，不在包里，也不需要 import。

namespace 固定为 `std::<mod>`，调用只有一种形态：方法。宿主是 C 已有类型的模块（`str` / `fs` /
`utf8`）用 `<Trait>.m.ct` + 同基名 `<Trait>.shim.h` 的静态映射；Ct 自有类型（`arena` / `test`）
在 `.h.ct` 里直接写 `pub trait` + `struct ... use Trait` + `impl`：

```ct
import std::test::Test;

int main(void)
{
    Test t;
    Test *tp = &t;
    char buf[32];

    tp->init();
    tp->check_eq_int("ct".len(), 2, "len");          // 展开成 ct_str_len("ct")；core 零 import
    tp->check_eq_int("a".concat("b", buf, 32), 0, "concat");
    return tp->report();
}
```

> **strict C 边界**：这个块 import 了 `std`，而 `std 0.20.0` 的 `test` / `arena` 单元里仍有
> `#include`。包默认 strict，直接 build 会报
> `error: a strict C boundary forbids '#include'; use .m.ct or <base>.shim.h`；此时显式加
> `--c-boundary=allow`（或在自己的 `ct.pkg` 写 `c-boundary = allow`），例如
> `ct build main.ct -o main --c-boundary=allow`。

包的 `ns-root` 为本机安装后的 `$CT_HOME/pkg/ct/std/<version>/<ns-root>/`。
`std::vec` / `std::map` 已在 std 0.3.0 删除，容器改用内置 `Vec` / `Map`；其余模块的入口
统一在 [std-catalog §2](std-catalog.md#2-std-包模块)。

容器、arena、test 的调用形状一致，但机制不同：`Arena` / `Test` 走原生 OO，每个 struct 带
`use ...Ops`，方法经 vtable 分派；`Vec` / `Map` 是编译器内置的泛型 struct，方法直接调用、
没有 vtable，也不需要 import。两边都支持 `p->method()`（栈上值和堆对象都成立）与
`v.method()`；原生 OO 的声明值由编译器在声明处补 vptr 并传 `&v`，但 `malloc` 出来的对象在
赋入初始化过的值之前不能直接调方法（vptr 是垃圾，实测段错误），所以下面一律先有值再取地址：

```ct
import std::arena::Arena;
import std::test::Test;

int main(void)
{
    Vec<int> v = {};
    Vec<int> *p = &v;
    p->push(1);
    int n = p->len();

    Map<String, int> m = {};
    Map<String, int> *mp = &m;
    Str key = "k";
    mp->put(key, 1);

    Arena a;
    Arena *ap = &a;
    ap->init(32);

    Test t;
    Test *tp = &t;
    tp->init();
    tp->check_eq_int(n, 1, "vec push");
    tp->check_eq_int(mp->has(key), 1, "map has");
    tp->report();

    v.release();
    m.release();
    a.free_all();
    return 0;
}
```

`Vec` / `Map` 的旧名 `VecInt` / `MapStrInt` 已随泛型容器退场；`Map` 的键不能是借用的 `Str`
（`Map<Str, int>` 是硬错，[spec §4.70](language-spec.md)），要存键用 owning `String`，
`put` 的参数仍是 `Str`，字面量或 `as_str()` 直接传。这个块同样 import 了 `std`，build 时加
`--c-boundary=allow`（见上）。

`str` / `fs` / `utf8` 的接收者是 `char *`，用 `.`；`utf8` 的 `encode` 接收者是输出缓冲区：

```ct
char *path = "a.txt";
path.exists();
path.read(buf, 64);

char *s = "héllo";
int cps = s.count_codepoints();    // 码点；s.len() 数的是字节
buf.encode(233, 16);
```

几个必须记住的点：

- **`lowercase(out, cap)` / `uppercase(out, cap)` 写调用方缓冲区**：接收者只读，结果写进
  `out`；`cap` 是 `out` 的总字节数（含结尾 NUL），成功返回 0、放不下或指针为 `NULL` 返回
  `-1`。它不是原地变换，`"abc".lowercase(buf, 16)` 对字面量也安全，但 `buf` 必须可写。
- **`CharStr.len()` 数字节，`Utf8Ops.count_codepoints()` 数码点**：`"é"` 是 `len() == 2`、
  `count_codepoints() == 1`，两个名字不能互换。
- **原生 OO 的 `use` 会给结构体追加 vptr**：`sizeof` +8，该成员出现在导出头里（形如
  `__<trait>_vptr`）；文件内顺序必须是 `trait → struct(use) → impl`；裸 `malloc`
  出来的对象不能直接调方法（vptr 是垃圾，实测段错误 exit 139），先声明值再用。
- **`use` 结构体的方法不能被内联**：`at()` / `len()` 这种访问器直接调用在 `-O2` 下会被折叠成 0，
  走 vtable 固定约 1 ns/次；机制本身的间接调用开销 ≈0，失去的只是内联。
- **`char *` 上的方法名全局共享**：两个可见 trait 声明同名方法，调用点报
  `ambiguous type-host map for method 'x' on type 'char *'`，新增前先 grep。
- **header-only shim 的实现按消费方复制一份**（`String.shim.h` 约 190 行 / 5.5K），断点要下在
  消费者里；`.m.ct` 的 prologue 只允许 `#include` / `#define`，所以映射模块压不成单文件。

三条约定：缓冲区不够返回 `-1` / `NULL`，绝不静默截断；**不依赖 `delete`**，每个资源类型都有显式
`free()` / `reset()` / `clear()`；`Map` 固定容量、满载拒绝新键，不自动 rehash。详见包内
`std/README.md`（`ct get` 后位于 `$CT_HOME/pkg/ct/std/<version>/<ns-root>/README.md`）。

每个模块的参考（方法全集、参数、返回值、内存归属、本模块的坑）在包内
`std/<mod>/README.md`，路径是 `$CT_HOME/pkg/ct/std/<version>/<ns-root>/<mod>/README.md`；
包内**不再有独立 `tutorial.md`**，各模块的用法示例已并入 README。本文不复制这些内容；
模块与入口 import 的索引见 [std-catalog](std-catalog.md)。

> **本章两部分**：10.1 起大多是**语言特性专题**（闭包、`loop`、`foreach`、泛型、错误出口、原子、
> 闭包契约、函子），不是 `std` 的 API；只想了解包本身，读完本章开头（10.1 之前）即可。

### 10.1 闭包：把上下文带进回调

C 回调的经典麻烦是上下文：函数指针只带得住代码，带不住 `unit`、`limit` 这类局部值，于是要么写成
全局变量，要么手写一个 `struct` 加一层 `void *` 强转。Phase 21 的 `=>` 把这两步收进语言：字面量
在声明处创建，捕获按值拷进一个栈上的环境结构体，调用时 `(fn, env)` 两个词一起走。

表面类型仍然是函数指针，返回类型由左侧声明给出（不推断），参数必须带类型，无参写 `()`；表达式体
与块体在下面的例子里各有一个（`mul` 与 `twice`）。

闭包真正好用是在容器的回调位上。[examples/10_closure_pipeline/closure_pipeline.ct](../examples/10_closure_pipeline/closure_pipeline.ct)
是一个完整、可编译可运行的例子（省掉文件头注释）：

```ct
#include <stdio.h>

static int fold(int (*fn)(void *env, int acc, int x), void *env, int n)
{
    int acc = 0;

    loop(n) {
        acc = fn(env, acc, i + 1);
    }
    return acc;
}

int main(void)
{
    int factor = 3;
    int limit = 1;
    int (*mul)(int acc, int x) = (int acc, int x) => acc + x * factor;
    int (*cap)(int acc, int x) = (int acc, int x) => acc + x + limit;
    int (*twice)(int acc, int x) = (int acc, int x) => {
        int t = acc;

        loop(2) {
            t = t + x;
        }
        return t;
    };

    limit = 100;
    printf("mul %d\n", fold(mul, 3));
    printf("cap %d\n", fold(cap, 3));
    printf("twice %d\n", fold(twice, 3));
    printf("lit %d\n", fold((int acc, int x) => acc + x, 3));

    /* one closure per round: each snapshot keeps that round's `i` */
    loop(3) {
        int (*snap)(int x) = (int x) => x + i * 10;

        printf("snap %d\n", snap(1));
    }
    return 0;
}
```

```sh
ct build closure_pipeline.ct -o closure_pipeline && ./closure_pipeline
# mul 18
# cap 9
# twice 12
# lit 6
# snap 1
# snap 11
# snap 21
```

- **捕获按值、创建点求值**：`cap` 捕获 `limit` 时它是 1，后面 `limit = 100` 改不到闭包里的副本，
  所以 `cap` 那行是 9（`1+1`、`2+1`、`3+1` 的累加）。要共享可写状态就捕获指针，通过 `*p = …` 写回。
- **捕获名只读**：体内写捕获名（`n = …`、`n++`、复合赋值）报
  `a captured variable cannot be reassigned inside a closure`；取地址 `&n` 报
  `the address of a captured variable cannot be taken inside a closure`。
- **捕获不到的东西**：数组（`a closure cannot capture the array 'a' (capture a pointer to it instead)`）、
  `own` / `borrow` 变量、另一个闭包。全局变量、函数名、类型名和枚举常量不进 env，直接按名字用。
- **闭包变量是绑定，不是值**：可以调用（`mul(...)`、`snap(1)`），也可以把绑定整对交给 `(fn, env)`
  参数（`fold(mul, 3)`）；不能拷贝、重赋值、作返回值、作字段或数组元素。需要另一个名字就把字面量
  就地再写一遍（`fold((int acc, int x) => acc + x, 3)`）。
- **两种实参写法**：内联字面量一次填满相邻的 `ret (*fn)(void *env, …)` + `void *env` 两个槽；
  已声明的绑定同样按两项计。两者都要求闭包的参数表与宿主尾部逐参一致（个数与类型），否则报
  `this closure's parameter N is '…', but the expected type is '…'`。
- **env 活不过这次调用**：容器拿到 `(fn, env)` 后只能在本次调用里用，不能存进字段、全局或返回。
  存了就是 E8（见下）。

**闭包进静态映射调用（Phase 25）**

`.m.ct` 的静态映射（见 §9.1）与普通调用同口径接收闭包：只要宿主方法的形参对是
`ret (*fn)(void *env, …)` + `void *env`，`a.each(...)` 就能直接吃闭包，arity 按两项计。

```ct
int base = 10;
int a[4] = { 1, 2, 3, 4 };

a.each(4, (int x) => { printf("%d\n", x + base); });   /* 11 12 13 14 */
```

产物是裸 C 调用，闭包按同一条 `(fn, env)` ABI 落位：

**C 对照**（生成物）：

```c
ct_each_int(a, 4, __ct_cl_tramp_0, &(struct __ct_cl_env_0){ .base = base });
```

recipe 必须把这个实参的 `fn` 与 `env` 各引用一次：重复引用、只引用一半或都不引用、把闭包放在 `...`
尾部，都是编译期硬错。环境仍是栈上的复合字面量，shim 必须在本次调用里同步消费（同上面的「env 活不过
这次调用」）。

**档①：上下文要活过栈帧时**

闭包的环境在声明作用域的栈上，出了作用域就没了，所以三类场景接不了：C API 没有 `void *` 环境槽
（`qsort` 的比较函数只有两个 `const void *`）；回调要被保存下来稍后调用（事件表、定时器、容器
字段）；回调要跨单元、进 `.h.ct`（头文件里只有普通函数指针）。

这时退回档①：`struct` 持有状态、`trait` 描述回调外形、一个两行适配器满足 `(void *self, …)`。
[examples/09_callback](../examples/09_callback/callback.ct) 就是模板——`Adder` 是状态，`IntOp`
是回调形状，`adder_call` 是适配器，容器只认 `(fn, env)`。ct-pkg 把常用签名收成 `Callable` 系列，
本仓未内置。

**编译器看不见的面**

- **E8**：`env` 以 `void *` 交给不透明接收方后被保存。编译器不追踪指针去向，不会拦。
- **E9**：`goto` 跨过闭包声明跳进它的作用域，跳过去的路径上 env 没有初始化；编译器不做支配分析。

**诊断速查**

| 写法 | 报错 |
| --- | --- |
| 声明后 `f = g;` 或 `f2 = f;` | `this closure is a binding, not a value (inline it or use a struct + trait)` |
| `return f;` | `a closure cannot escape through 'return'` |
| 存字段 / 数组元素 | `a closure cannot be stored in a field, an element or a container` |
| 传给不是 `(fn, env)` 的位置 | `a closure argument must fill a '(fn, env)' parameter pair` |
| 全局 / `pub` 全局的初始化式 | `a closure cannot be stored in '<name>' (its scope outlives the closure)` |

完整规则见 [language-spec §4.44](language-spec.md)。

### 10.2 `loop(n)`：只数次数

只要「跑 n 次」时，不用再写 `for (int i = 0; i < n; i++)`。`loop(n) { … }` 展开的正是这条原生
`for`：

**C 对照**（`loop(n)` 展开）：展开式与边界条件以
[language-spec §4.45](language-spec.md#445-loopn-计数循环phase-22仅-ct-ast) 为准，此处不再重复代码块。

- **`i` 从 0 起、到 `n-1`，是一个普通可写 `int`**：体内可以读、可以改（`i++`、`i = i + 1`），
  `break` / `continue` / `return` 与手写 `for` 完全一致。`loop(0)`、`loop(-2)` 都是零轮，不报错。
- **循环之后 `i` 不可见**：`loop(3) { … }` 结束后再写 `i` 就是未声明标识符。要留下结果，累加到
  循环外的变量里（下面例子里的 `calls`）。
- **计数只求值一次**：表达式绑进私有临时量 `__ct_loop_n_K`，条件读临时量。`loop(count())` 无论
  多少轮，`count` 只进一次。
- **`loop` 是上下文关键字**：`int loop = 3;`、`loop:` 标签、`goto loop;`、`x = loop + 1;` 都还是
  普通标识符；只有语句位置紧跟 `(` 时才当语法糖。

**嵌套与遮蔽**：内层 `loop` 遮蔽外层的隐式 `i` 时，编译模式打印
`warning: loop shadows the outer 'i'; use a native for to name the inner counter`；同一段代码在
`ct check` 下记为 `loop_shadow` 错误。体内手写 `int i` 或原生 `for` 属于普通 C 遮蔽，不诊断。
真需要两个计数器，就直接写原生 `for (i = 0, j = n; …)`。

**`own` 与提前跳出**：`own` 变量的释放在块尾、`break` 前、`continue` 前都会执行，所以正常走完
一轮和提前跳出都会释放；原生 `for` / `while` 同样如此。（`goto` 跨层跳出仍是 v1 例外，见 §4.9。）
回归测试里 `test/ast/loop_own_drop` 覆盖正常块尾，
`examples/tour/15_memory/drop_loop_break` 覆盖 `break` / `continue`。

**什么时候退回原生 `for`**

- 循环结束后还要用计数器；
- 需要步长、反向或两个计数器；
- 需要非 `int` 的计数器（`size_t`）或超过 `INT_MAX` 的范围；
- 体内有 `goto` 跨层跳出且持有 `own` 资源（见上；`break` / `continue` 已正常释放）。

[examples/11_loop_semantics](../examples/11_loop_semantics/loop_semantics.ct) 用一个文件覆盖
上面这些行为与 10.3 的区间形式（`main` 原文）：

```ct
int main(void)
{
    /* the implicit counter starts at 0 and stops before the count */
    loop(3) {
        printf("count %d\n", i);
    }
    /* zero rounds are not a diagnostic */
    loop(0) {
        printf("never\n");
    }
    /* the count expression runs once, however many rounds follow */
    loop(count()) {
        printf("once %d\n", i);
    }
    printf("calls %d\n", calls);

    /* half-open [2, 5): the lower bound is evaluated first, once each */
    loop(lo()..hi()) {
        printf("range %d\n", i);
    }
    /* an empty range is silent */
    loop(4..2) {
        printf("never\n");
    }
    /* `loop(0..b)` folds to `loop(b)` and prints the same thing */
    loop(0..3) {
        printf("zero %d\n", i);
    }

    /* break / continue / writing `i` work exactly as in a native for */
    loop(5) {
        if (i == 2) {
            continue;
        }
        if (i == 4) {
            break;
        }
        printf("skip %d\n", i);
    }
    loop(3) {
        printf("write %d\n", i);
        i = i + 1;
    }
    return 0;
}
```

```sh
ct build loop_semantics.ct -o loop_semantics && ./loop_semantics
# count 0
# count 1
# count 2
# once 0
# once 1
# once 2
# calls 1
# eval lo
# eval hi
# range 2
# range 3
# range 4
# zero 0
# zero 1
# zero 2
# skip 0
# skip 1
# skip 3
# write 0
# write 2
```

（`calls 1` 证明 `count()` 只调了一次；`skip` 少了 2 和 4，是 `continue` 与 `break` 的结果；
`write` 只打了 0 和 2，因为体内把 `i` 改大后跳过了下一轮。）

**语法硬错误**：`loop()` → `loop needs a count expression`；`loop(3) printf("x");` →
`loop body must be a block`；`loop(3, x)` →
`loop takes exactly one count; use a native for to name the counter`。静态可判定的非整数计数
（`double` 一类）在编译模式下是一条
`warning: type mismatch: 'loop' count must be an integer (got 'double'); the value is converted to int`，
`ct check` 下同一句变 `error:`，运行时仍按 C 规则转成 `int`。细节见
[language-spec §4.45](language-spec.md)。

### 10.3 `loop(a..b)`：从 a 数到 b-1

起点不是 0 时，把区间写在括号里：`loop(2..5)` 就是 `for (int i = 2; i < 5; i++)`，左闭右开。
展开恰好是：

**C 对照**（`loop(a..b)` 展开）：展开式以
[language-spec §4.46](language-spec.md#446-loopab-半开区间循环phase-23仅-ct-ast) 为准，此处不再重复代码块。

- **半开区间 `[a, b)`**：`i` 从 `a` 起、取到 `b-1`。`b <= a` 零轮，不报错也不告警；没有反向、
  没有步长、没有闭区间。
- **两个边界各求值一次，先 `a` 后 `b`**：两个赋值写在 `i` 的**同一个**初始化器里，靠逗号运算符
  定序（C99 §6.5.17），上界存进私有临时量 `__ct_loop_hi_K`。这里不依赖同一声明里多个声明符
  初始化器的次序——C99 §6.7.8 没有规定该次序。10.2 例子的 `eval lo` 在 `eval hi` 之前、且各一次，
  就是这条。
- **`i` 与 `loop(n)` 完全相同**：作用域、`break` / `continue` / `return`、`i--` / `++i`、闭包按值
  捕获（每轮一个快照）全部照旧。`own` 的释放同样挂在块尾：正常走完一轮会释放，`break` /
  `continue` 跳过块尾也跳过释放（见 10.2 的说明，原生循环同样如此）。
- **`loop(0..b)` 与 `loop(b)` 相同**：字面量 `0` 的下界在解析期折掉，生成物逐字节一致。折叠是纯
  语法的：`0L..b`、`0x0..b` 也折，`-0..b`、`0+0..b` 不折（语义等价但不做常量折叠）。
- **`..` 是单个 token**：`2..8` 不会被切成浮点 `2.` 与 `.8`，`...` 仍是三连点。
- **边界必须是整数**：指针、数组、`struct` / `union` 值、函数指针是硬错误
  `a loop bound must be an integer (got 'int *')`（数组变量是 `(got the array 'a')`）；
  `loop(..b)` / `loop(a..)` 报 `a loop range needs both bounds`；`loop(1..2..3)` 是语法错误。
  `float` / `double` / `void` 这类静态可判定的非整数标量仍只告警（两条边界各报一次），运行时按
  C 规则转成 `int`。
- **边界存进 `int`**：`i` 与临时量都是 `int`，`size_t` / `long` 超出 `INT_MAX` 的边界按 C 的转换
  规则截断。需要大范围计数的场景写原生 `for`。

**和闭包组合**：闭包在体内按值捕获 `i`，每轮一个快照。
[examples/12_closure_in_loop](../examples/12_closure_in_loop/closure_in_loop.ct) 把三件事放在一起
——容器用 `loop(from..to)` 遍历，`shift` 在 `bias = 1000` 之前创建（所以捕获的仍是 7），每轮新建
的 `scale` 钉住当轮的 `i`（原文）：

```ct
#include <stdio.h>

static int map_sum(int *xs, int from, int to, int (*fn)(void *env, int x), void *env)
{
    int sum = 0;

    loop(from..to) {
        sum = sum + fn(env, xs[i]);
    }
    return sum;
}

int main(void)
{
    int xs[5];
    int bias = 7;
    int (*shift)(int x) = (int x) => x + bias;

    loop(5) {
        xs[i] = i * i;
    }
    /* `shift` was built above: it still holds 7, not 1000 */
    bias = 1000;

    printf("shift %d\n", map_sum(xs, 1, 4, shift));

    /* a fresh closure per round, each one pinning its own `i` */
    loop(2..4) {
        int (*scale)(int x) = (int x) => x * i;

        printf("round %d %d\n", i, map_sum(xs, 0, 2, scale));
    }
    return 0;
}
```

```sh
ct build closure_in_loop.ct -o closure_in_loop && ./closure_in_loop
# shift 35
# round 2 2
# round 3 3
```

（`shift` 是 `xs[1..4)` 即 1、4、9 各加 7 的和；`round` 里的 `scale` 把 `xs[0..2)` 即 0、1 乘以
当轮的 `i`。）

细节与诊断见 [language-spec §4.46](language-spec.md)。

### 10.4 `0..n($)`：把表直接写进源码

有些表本来就是从下标算出来的。`0..n(<表达式>)` 让源码保持公式的样子，编译器替你展开：

```ct
#include <stdio.h>

static const int sq[] = 0..11($ * $);

int main(void)
{
    printf("%d %d %d\n", sq[0], sq[3], sq[10]);
    return 0;
}
```

```sh
ct build table.ct -o table && ./table
# 0 9 100
```

`$` 是**下标**，不是变量：它从 `0` 走到 `10`（区间左闭右开），生成物是同长度的花括号列表，
`$` 换成对应的常量：

**C 对照**（`0..n($)` 展开）：

```c
static const int sq[] = { (((int)0) * ((int)0)), (((int)1) * ((int)1)), …, (((int)10) * ((int)10)) };
```

- **没有循环、没有临时量**：产物就是初始化列表，所以能写在文件作用域的 `static const` 上（函数里也行）。
- **边界只收字面量**：`0..n($)` 是编译错误（`a range bound must be an integer literal (got 'n')`）。
  这样 `0..13(` 永远不会被读成函数调用。
- **`$` 出了这个初值就不合法**：`int x = $;` 是语法错误，`int a[$];`、`&$`、`$++` 各有自己的
  诊断，都不会落成「未声明变量」。
- **元素表达式别写副作用**：列表里各初始化器的求值次序 C 不保证。

细节与诊断见 [language-spec §4.47](language-spec.md)。

### 10.5 泛型函数：一份源码，多种类型

`T id<T>(T x)` 声明一个只有一个类型参数的模板；调用时用 `id<int>(42)` 指定具体类型，编译器为每个
具体类型生成一份 `static` C 函数：

```ct
#include <stdio.h>

T id<T>(T x)
{
    return x;
}

int main(void)
{
    int a = id<int>(42);
    char *p = id<char *>("hi");
    printf("%d %s\n", a, p);
    return 0;
}
```

```sh
ct build gen.ct -o gen && ./gen
# 42 hi
```

- **显式实例化**：`id(42)` 是编译错误（`generic function 'id' needs a type argument`），不做类型推导。
- **模板不落成 C 符号**：生成物里只有 `id__ct1`、`id__ct2` 两份 `static` 函数，模板本身不输出。
- **只做函数**：泛型结构体、trait、约束、多类型参数、`pub` 泛型、递归 / 嵌套泛型调用都不支持，
  各自在源码处报错。
- **同一类型只生成一份**：同一 `(模板, 类型)` 在多个调用点复用同一个实例。
- **类型参数在类型位置会真替换**：形参/返回/局部声明、`(T)`、`sizeof(T)`、`_Alignof(T)`、
  `offsetof(T, 字段)`、`va_arg(ap, T)` 都替换成具体类型，生成物里不留 `T`；`_Generic` 的选择体
  是原样透传，因此模板体内写 `_Generic(..., T: ...)` 会硬报错，而不是发射未声明的名字。

细节与诊断见 [language-spec §4.48](language-spec.md)。

### 10.6 `foreach`：遍历数组，不用起下标

遍历一维数组时，不用自己维护下标。`foreach (数组) { … item … }` 在块内直接给你当前元素 `item`：

```ct
#include <stdio.h>

struct Point {
    int x;
    int y;
};

int main(void)
{
    int nums[] = {3, 1, 4, 1, 5};
    struct Point pts[2] = {{1, 2}, {3, 4}};
    int total = 0;
    int sx = 0;

    foreach (nums) {
        if (item == 1) continue;
        total = total + item;
    }
    foreach (pts) {
        sx = sx + item.x;
    }
    printf("%d %d\n", total, sx);
    return 0;
}
```

```sh
ct build walk.ct -o walk && ./walk
# 12 4
```

- **展开就是一个普通 `for`**：长度 `sizeof(x) / sizeof((x)[0])` 在循环前只读一次，
  `item` 是元素的值拷贝；生成物没有运行时对象，`break` / `continue` / `return` 与手写循环一致。
- **只收一维数组变量**：裸指针、多维数组、数组形参、数组成员都硬报错（长度不可知就不猜），
  接口值元素也不拷贝。
- **`item` 只在块内可见**，块外引用是未声明标识符；嵌套 `foreach` 遮蔽外层 `item` 时编译模式给
  warning，`ct check` 下是错误。
- **`foreach` 是上下文关键字**：`int foreach = 3;`、`foreach:` 标签、`goto foreach;` 都照常。

容器协议（`len()` + `get(int)`）与显式绑定名不在本相；细节与诊断见
[language-spec §4.49](language-spec.md)。

### 10.7 约束泛型：让泛型知道该调用谁

泛型函数对 `T` 一无所知时，连 `a.cmp(&b)` 都调不了。给类型参数加一个 trait 约束，
模板体就能调用该 trait 的方法；每个具体 struct 各得一份实例，落成裸 C 调用：

```ct
#include <stdio.h>

trait Compare {
    int cmp(void *other);
}

struct Num {
    int v;
} use Compare;

impl Compare for Num {
    int cmp(void *other)
    {
        struct Num *o = (struct Num *)other;
        return self->v - o->v;
    }
}

T max2<T: Compare>(T a, T b)
{
    if (a.cmp(&b) > 0) {
        return a;
    }
    return b;
}

int main(void)
{
    struct Num p;
    struct Num q;

    p.v = 3;
    q.v = 7;
    printf("%d\n", max2<struct Num>(p, q).v);
    return 0;
}
```

```sh
ct build max2.ct -o max2 && ./max2
# 7
```

- **语法**：`T name<T: Trait>(…)`，单类型参数、单约束、显式实例化；`T: A + B` 直接报错。
- **约束能回答什么**：模板体内的 `x.m(…)` / `p->m(…)` / `arr[i].m(…)`（含 trait 默认方法）
  按约束的方法表解析，实参按该签名检查；约束里没有的方法在解析期报错，不会漏到 C。
- **实例化要满足约束**：类型实参必须是 struct（或指向 struct 的指针），并且 `use Trait`
  或 `impl Trait for S`；否则在调用点报 L28-5 / L28-6。`impl` 写在调用点之后也算数。
- **落码是裸调用**：`Num_Compare_vtable.cmp(&a, (&b))`，不读 `__compare_vptr`、不装箱、
  不改结构体布局；跨单元时依赖单元的生成头只多一行 `extern struct Compare_vtbl …`。
- **`char *` 不能直接满足约束**（`impl` 只对 struct 生效）：需要字符串比较时用一个 struct
  包住指针，完整例子见 `examples/21_generic_bound`。

细节见 [language-spec §4.50](language-spec.md)。

### 10.8 泛型 struct、`Vec` / `Map` 与容器 `foreach`

`struct Name<T, U>` 定义模板：每个类型实参组合得到一份独立的 C 结构体，字段里的 `T`
就地替换。`impl<T> Name<Args>` 给这些实例加方法，调用点静态派发，没有 vtable。
`Vec` / `Map` 是内置层，不需要 `import`：

```ct
#include <stdio.h>

struct Stack<T> {
    T items[8];
    int n;
}

impl<T> Stack<T> {
    int push(T v)
    {
        if (self->n >= 8) return 0;
        self->items[self->n] = v;
        self->n = self->n + 1;
        return 1;
    }
}

int main(void)
{
    Vec<int> v;
    Map<String, int> ages;
    Stack<int> st;

    v.h = 0;
    v.data = 0;
    v.push(10);
    v.push(20);
    foreach (v) {
        printf("[%d] %d\n", i, item);
    }

    ages.h = 0;
    ages.entries = 0;
    Str bo = "bo";
    Str amy = "amy";
    ages.put(bo, 31);
    ages.put(amy, 24);
    foreach (ages) {
        item.key.print();
        printf("=%d\n", item.value);
    }

    st.n = 0;
    st.push(7);
    printf("%d\n", st.items[0]);

    v.release();
    ages.release();
    return 0;
}
```

- **`foreach` 的绑定**：数组和 `Vec` 同时给 `item`（值拷贝）与只读 `i`；`Map` 只给 `item`，
  它是条目，读 `item.key` / `item.value`。写 `i`、重声明 `item`/`i`、在 `Map` 体内用 `i`
  都是硬错。
- **`Map` 的次序**：插入序；重复键原位改值；`remove` 让后面的条目左移。
- **引用计数**：`Vec` / `Map` 是共享 `ct_buf` 的句柄，`retain` 加一、`release` 减一并返回
  剩余数，归零时释放；`release` 之后该句柄即失效，对同一句柄再 `release` 会 `abort`
  （即使 `retain` 出的兄弟句柄还持有共享缓冲）。
- **range 初值构造 `Vec`**：`Vec<int> v = 4..8 { $ * $ };` 与数组的 `0..3($)` 同一套写法，
  `$` 仍是元素下标。产物是复合字面量交给 `Vec<T>::from`，所以语义等价于
  `Vec<int> v = Vec<int>::from((int[4]){ 16, 25, 36, 49 }, 4);`——静态入口可以自己调，
  `impl` 里的 `static Ret name(params)` 就是这种无 `self` 的方法。
- **类型位**：`>>` 自动拆开（`Box<Box<int>>` 合法），实例最多两层参数、嵌套最多四层。
- 已知限制：固有方法只检查元数、不检查实参类型；`v[i]` / `m["k"]` 与 `Map` 的 `{ "k": 1 }`
  字面量尚不支持（但都会在编译期报错：`a Vec is not subscriptable: use get(i) / set(i, v)`、
  `a Map is not subscriptable: use get(key)`、`a Map cannot be initialized from a brace list`）。
  内置层在 `ct compile` 与 `ct build` 两条路径都自动加载，不需要 `import` / `-I`；旧项目若还
  `import std::vec`，会与内置名冲突（`'Vec' is a built-in type and cannot be redeclared`），
  须升级 `std` 包或删掉该 import。
- `Map` 的键只接受 `int` / `long` / `char *` / `Str`；其余类型在类型实参处硬错（L29-8 / L47-1）。
  `Str` 键按 `len` + 字节比较、在 `put` 时深拷贝，内嵌 `\0` 安全；`foreach` 暴露的 `Str` 键是借用，
  不得 `release` 键。
- 完整样例：[22_foreach_map](../examples/22_foreach_map/foreach_map.ct)、
  [23_generic_stack](../examples/23_generic_stack/generic_stack.ct)、
  [24_vec_ops](../examples/24_vec_ops/vec_ops.ct)、
  [25_wordcount](../examples/25_wordcount/wordcount.ct)、
  [26_range_vec](../examples/26_range_vec/range_vec.ct)、
  [27_map_keys](../examples/27_map_keys/map_keys.ct)。

细节见 [language-spec §4.51](language-spec.md)。

### 10.9 容器表达力：接口值、嵌套、字面量与借用（Phase 31）

Phase 31 让容器成为普通的元素/值类型，并定义了围绕句柄的所有权协议：

```ct
Vec<Vec<int>> rows = {};
Vec<int> row = {1, 2};
rows.push(row);

/* 字面量键的常量表用 C 字符串键：不复制、零分配（普通词表用 Map<String, V>） */
Map<char *, int> counts = {"a": 1, "b": 2};
counts.put("c", 3);
int n = rows[0].len();      /* v[i] / m[k] 只读，等价于 get */
int first = counts["a"];
```

- **元素**：接口值（`Vec<Show>`）与容器（`Vec<Vec<int>>`）都能作元素；接口元素是**非拥有**
  拷贝，容器不会替对象收尾；接口指针（`Vec<Show *>`）硬错 L31-1。
- **句柄布局（H-A）**：句柄只有一个 `h` 指针，`ct_buf` 持有 `refs` / `len` / `cap` / `data`，
  所以 `retain` 出的兄弟句柄不会因对方扩容而指到旧存储。
- **借用视图**：`get` / `entry` / `foreach item` 都是借用，不拥有；对借用 `release` 会报
  `cannot release a borrowed container view; call retain() first`。借用经拷贝初始化/赋值
  传播；`pop` 交出所有权，释放它的结果合法。
- **失效**：同一 block 内对容器做 `put` / `remove` / `clear` / `release` 之后再用旧视图，
  报 `a borrowed view is invalidated by a later mutation…`；在 `foreach` 体内改正在遍历的
  容器报 `cannot mutate the container being iterated…`。
- **下标糖**：`v[i]` / `m[k]` 只读；赋值、复合赋值、自增、取址、成员赋值都是 L31-3/4/5，
  写请用 `set` / `put`。
- **花括号初值**：`Vec<T> v = {…}`、`Map<K, V> m = {k: v, …}` 只在局部声明可用，空 `{}`
  给出非空 header；编译期重复键 `duplicate key` 硬错（L31-16），运行期重复键原位覆盖。
- **分配顺序**：header 失败一律 `abort`（不可释放的句柄绝不外流）；扩容失败在 retain 之前
  `return 0` / 返回部分表；`from` 失败路径不 `free`。
- 完整样例：[33_vec_brace_init](../examples/33_vec_brace_init)、
  [34_map_literal](../examples/34_map_literal)。

细节见 [language-spec §4.53](language-spec.md)。

### 10.10 有界泛型 struct 与嵌套 impl pattern（Phase 33）

`struct` 的类型参数可以带一个 trait 约束，模板实例在创建它的单元里接受校验；`impl` 的方法体
按位置继承这个约束，模板体内可以直接调用约束方法，派发仍是编译期静态的：

```ct
trait Show { int show(); }
struct Circle { int r; } use Show;

struct Box<T: Show> { T value; }

impl<T> Box<T> {
    int reveal() { return self->value.show(); }
}

int main(void)
{
    Box<Circle> b;
    b.value.r = 7;
    printf("%d\n", b.reveal());   /* Box_Circle_reveal → Circle_Show_vtable.show */
    return 0;
}
```

- **约束不是装箱**：`Box<Circle>` 内联存 `Circle`，`show()` 落成 `Circle_Show_vtable.show(&b.value)`，
  不加 vptr、不改布局；实例化时若实参没有 `use Show` 也没有 `impl Show for <实参>`，在实例处报
  `instance argument '…' does not satisfy the bound 'Show'`。
- **一个参数一个约束**：`T: A + B` 与在 impl 上重复写约束都是硬错（L33-3 / L33-2）。
- **约束可见性**：消费方单元看不到约束 trait 时报 L33-6，不会拖到链接期；只声明不实例化仍可编译。
- **嵌套 pattern**：`impl<T> Box<Box<T>>`、`impl<T> Pair<int, Box<T>>` 按结构匹配，`Box<Box<Circle>>`
  会派发到外层方法；pattern 里的裸 `T` 不登记成伪实例。depth 超过 4（即 6 个 `Box`）报 L33-4，
  `_` / `T[2]` / `T *` / 函数指针等形态报 L33-5。
- **跨单元**：元素与容器模板不在同一单元时，消费方单元自行发射私有的 `static` 元素 helper 与实例
  方法副本，`.h` 只有类型——`Vec<Point>` / `Vec<Show>` 无需把元素挪进同一单元。
- 泛型 trait 与 supertrait 由 Phase 35 提供。完整样例：
  [36_bounded_struct](../examples/36_bounded_struct)、[37_nested_pattern](../examples/37_nested_pattern)。

细节见 [language-spec §4.54](language-spec.md)。

### 10.11 生态复用：`pub` 泛型、跨单元固有方法与 `Option`/`Result`（Phase 34）

库单元的 `pub` 泛型函数把模板体留在 `.h.ct` 里，消费方按需在本单元发 `static` 实例；非泛型
struct 也可以用 `impl Name { … }` 加固有方法，属主发一次定义，消费方只取原型：

```ct
/* eco.h.ct */
pub struct Counter { int n; }

impl Counter {
    static Counter make(int n) { Counter c; c.n = n; return c; }
    void bump() { self.n = self.n + 1; }
    int get() { return self.n; }
}

pub T twice<T>(T x) { return x + x; }
```

```ct
/* main.ct */
#include <stdio.h>
import eco;

int main(void)
{
    Counter c = Counter::make(3);
    c.bump();
    Option<int> some = { 1, c.get() };
    Result<int, char *> ok = { 1, twice<int>(2), 0 };
    printf("%d %d\n", some.unwrap(), ok.unwrap());
    some.release();
    ok.release();
    return 0;
}
```

- **静态调用统一写 `::`**（v1.5.0）：`Counter::make(3)` 是非泛型形态，泛型写
  `Vec<int>::from(...)`，带命名空间写 `ns::Type::name(...)`。旧点形态（`Counter.make` /
  `Vec<int>.from` / `ns::Type.name`，均以 `.name(` 结尾）都是硬错，并给出对应的迁移文案。
- **`Option` / `Result` 是库代码**：`lib/core/Option.h.ct` 与 `Result.h.ct` 都是普通泛型 struct，
  不需要 `import`；`{ 1, v }` 表示有值、`{ 0 }` 表示空，`Result` 是 `{ 1, v, 0 }` / `{ 0, 0, e }`。
- **取值**：`unwrap_or` 给默认值，`unwrap` 在空 / 错误一侧 `abort`；`set` / `clear`（`Result` 是
  `set_ok` / `set_err`）就地改标签。
- **实例归属**：`Point` 在消费方单元时，`Option<Point>` 的布局与方法都在消费方发射，库的头文件
  只留前向声明。
- **边界**：payload 按值拷贝、`release` 是 no-op；`?`、pattern matching 与 payload 自动释放属于
  后续阶段。

完整样例：[38_ecosystem_reuse](../examples/38_ecosystem_reuse)。细节见
[language-spec §4.51](language-spec.md)。

### 10.12 泛型 trait：`trait Iter<T>` 与 `Iter<int>`（Phase 35）

trait 也能带类型参数：声明 `trait Iter<T>` 后，`Iter<int>` 是一个独立的 trait 实例，有自己的
vtable 与 iface 结构；`impl Iter<int> for Range` 填它的方法槽，接口值照常派发：

```ct
trait Iter<T> {
    T next(void);
}

struct Range {
    int cur;
} use Iter<int>;

impl Iter<int> for Range {
    int next(void) { return self->cur; }
}

int main(void)
{
    Range r = { .cur = 3 };
    Iter<int> it = r;
    printf("%d %d\n", r.next(), it.next());   /* 3 3 */
    return 0;
}
```

- **命名**：实例名是 `Iter_int`，产物跟着走——`Iter_int_vtbl` / `Iter_int_iface` /
  `__iter_int_vptr` / `Range_Iter_int_next`；`Iter<char *>` 是 `Iter_char_p_*`，嵌套实参按转义
  （`Iter<Vec<int>>` → `Iter_Vec_lint_r_*`）。非泛型 trait 的产物命名不变。
- **约束**：`trait Seq<T: Show>` 在实例创建单元校验实参，`int` 没有 `Show` 时报
  `'int' does not satisfy the bound 'Show' of 'Seq'`；`T: Iter<int>` 作泛型函数的约束时同样按实例行派发。
- **泛型 trait × 泛型 struct**：只支持一一对应的 `impl<T> MyVec<T> use Iter<T>`，其它形态报
  `unsupported generic trait implementation shape`。
- **跨单元边界**：实例只能在模板属主单元创建；消费方可以命名 `Iter<int>`，但一经创建就报
  `a generic trait instance must be created in its owner unit`。
- **不做的**：默认方法体（报 `a generic trait cannot carry a default method body`）、supertrait
  与接口组合、多 bound。

完整样例：[39_generic_trait](../examples/39_generic_trait)。细节见
[language-spec §4.55](language-spec.md)。

### 10.13 泛型 `Drop` 与长度前缀字符串 `Str`（Phase 36）

`Drop` 也能像 trait 一样写泛型实现：`impl<T> Drop for Box<T>` 会按每个实参单态化出一个
`Box_int_Drop_drop` / `Box_Str_Drop_drop`，不会留下模板态的 `Box_Drop_drop`。注意两点：

- **声明顺序、自负全责**：没有显式 `impl Drop` 时，编译器按字段声明顺序为每个带 `use Drop`
  的字段递归生成释放胶水；`Vec` / `Map` 值字段也进入这条胶水（容器级联释放元素，空句柄
  判空跳过）。一旦写了 `impl Drop`（含泛型形态），就**不再**生成字段胶水，释放资源是你自己的事。
- **`drop()` 里不能重复释放同一字段**：`self->buf.release()` 写两次会报
  `field 'buf' is released more than once in drop()`。

字符串用内建的 `String` / `Str`（`lib/core/String.h.ct` 与 `lib/core/Str.h.ct`；UTF-16 对在
`lib/core/utf16/`，规范名 `core::utf16::U16String` / `core::utf16::U16Str`）。`Str` 的布局是
`{ const char *ptr; int len; }`（LANG-47 起 `ptr` 为 `const char *`；布局不变），`len` 是契约
（内嵌 `\0` 也保留，不靠结尾 NUL）：

```ct
Str s = str_from("hello");
Str t = s.retain();          /* 深拷贝，t 有独立 buffer */
s.release();                 /* 释放 s，t 不受影响 */

own Str *p = malloc(sizeof(struct Str));
*p = str_from("heap");
delete p;                    /* Drop 释放 buffer，再 free 结构体并置空 */
```

`Str` 按值传递只浅拷贝指针，要独立副本必须显式 `retain()`。`Option<T>` / `Result<T,E>` 已带
`use Drop`，它们的 `none()` / `ok()` / `err()` 会零初始化未用的 payload，使胶水安全释放。

完整样例：[40_str_ownership](../examples/40_str_ownership)。细节见
[language-spec §4.56](language-spec.md)。

### 10.14 `errdefer` 与显式错误出口（Phase 40）

`defer` 无条件清理；`errdefer` 只在**显式错误出口**执行。错误由语法标记，不由返回类型猜：

```ct
static int load(void)
{
    int fd = open_db();
    int n = read_all(fd) errdefer { if ($ < 0) rollback(fd); };
    defer { if (fd) close_db(fd); }
    if (n < 0) {
        return err: -1;
    }
    return n;
}
```

`return err: …` / `break err:` / `continue err:` 是三种错误出口；普通 `return` / `break` / `continue` 只跑 `defer`，丢弃 `errdefer`。尾随声明里的 `$` 是左侧变量名的只读别名；`errdefer` 块必须自己 guard 可能失败的值。

完整样例：[43_errdefer](../examples/43_errdefer)。细节见 [language-spec §4.58](language-spec.md)。

### 10.15 原子并发：`atomic T` 与 `ct_atomic_*`（Phase 41）

```ct
atomic int hits = 0;
atomic bool stop = 0;
int expected = 0;

ct_atomic_store(&hits, 1);
if (!ct_atomic_cas(&hits, &expected, 2))
    return 1;
while (!ct_atomic_load(&stop))
    ;
```

- 四种基类型：`atomic int` / `atomic long` / `atomic bool` / `atomic void *`；映射 C11 `_Atomic(T)`。
- 操作：`ct_atomic_load` / `ct_atomic_store` / `ct_atomic_cas`，全部 seq_cst；CAS 的 `expected`
  必须传地址。
- `atomic int *` 是“指向原子 int 的指针”，`atomic void *` 才是“原子空指针”。
- `atomic` 是上下文修饰：`int atomic = 1;` 仍是普通变量；`<stdatomic.h>` 的 `atomic_load/store`
  也仍是普通调用。
- 原子单元用 C11：`ct build` 自动用 `-std=c11`；`ct compile` 的生成 C 请自行 `-std=c11`。
- 完整样例：[examples/44_atomic_counter](../examples/44_atomic_counter)；并发夹具在
  `test/ast/p41_cancel_flag` / `p41_refcount`，TSan 见 `selfhost/check-tsan.sh`。

### 10.16 方法级 `pub`：默认私有（Phase 42）

`impl` 的固有方法默认私有，只有写 `pub` 才跨单元公开：

```ct
pub struct Counter { int n; }
impl Counter {
    pub int get() { return self.n; }
    int secret() { return self.n; }
}
```

同单元可以调用 `secret`；其它单元调用会报 `method is private to its unit`。私有方法不进 `.h`，
定义发 `static`。`pub` 只能写在 `.h.ct` 的 `pub struct` 固有 impl 上；trait impl 方法、块级
`pub impl` 都硬错。完整规则见 [language-spec §4.60](language-spec.md)。

### 10.17 `return err:` 的载荷类型（Phase 43）

`return err: expr;` 的载荷必须能赋给函数返回类型。返回 `Result<int, char *>` 时：

```ct
Result<int, char *> f(int n)
{
    if (n < 0) return err: (Result<int, char *>){ 0, 0, "bad" };
    return (Result<int, char *>){ 1, n, 0 };
}
```

写 `return err: 1;` 会报 `return: expected 'struct Result_int_char_p', got 'int'`，
`ct compile` 不会写出坏 C。`break err:` / `continue err:` 无载荷，不受影响。

### 10.18 用 `?` 传播错误（Phase 44）

```ct
Result<int, char *> parse(int n)
{
    if (n < 0) return err: (Result<int, char *>){ 0, 0, "negative" };
    return (Result<int, char *>){ 1, n * 2, 0 };
}

Result<long, char *> twice(int n)
{
    long v = parse(n)?;                    // 失败时直接返回外层 Result
    return (Result<long, char *>){ 1, v + 1, 0 };
}
```

`?` 只用于返回 `Result` 的函数；外层 `void` 时失败直接 `return;`。
`a ? b : c` 仍是三目；后缀 `?` 只在后面不能开始表达式时成立。

### 10.19 指针与闭包的类型契约（Phase 45）

`ct check --types` 现在会比较指针的基类型与星数：`struct A *` 不能直接赋给 `char *` 或
`struct B *`；`void *`、裸 `0`、typedef、数组、闭包和函数指针仍跳过。闭包块体内的
`return` 不再按外层函数返回类型检查，避免 `examples/18_generic_string_table` 的假阳性。

> **兼容期**：旧 v1 工程仍可能由 `ct install` 打印 `-I vendor/std ...`，并按 vendor 读取；那是 S7
> 之前保留的兼容路径，新工程请用 `ct migrate` 升级（见 [package-guide §8](package-guide.md#8-v1-迁移ct-migrate)）。

### 10.20 函子签名糖 `(A, B) => R`（v1.2 起可用）

`(A, B) => R` 是 C 函数指针类型 `R (*)(A, B)` 的另一种拼写：同 ABI、同调用、零运行期成本。
它只是**类型**，不是闭包值——与手写 `int (*)(int, int)` 双向可直接赋值。闭包规则不变：
非捕获闭包只能在声明处直接绑定为该类型；捕获闭包仍是绑定，不能存储、返回或传递
（[spec §4.77](language-spec.md)）。

```ct
typedef (int, int) => int Bin;

static int add(int a, int b) { return a + b; }
static int apply(Bin f, int a, int b) { return f(a, b); }

int main(void) { printf("%d\n", apply(add, 2, 3)); return 0; }
```

```sh
ct build bin.ct -o bin && ./bin
# 5
```

- typedef、struct 字段、数组表与形参都能用这个拼写；表元素取出后可直接调用。
- 完整样例：[examples/66_functor](../examples/66_functor)（样例运行输出 `5 9 42`）。
- 规范：[spec §4.77](language-spec.md)。

### 10.21 `import ... as` 与静态 type class（v1.6.0）

v1.6.0 把两件相关的事一起交付：`import ... as` 能绑定静态 map trait（namespace host），
静态 mapping trait 也能按 **type class** 在局部声明处物化。

```ct
import std::io::Stdout as out;
import core::CharStr;

int main(void)
{
    out.puts("hi");             /* = 主机 std::io::Stdout 上的 puts("hi") */
    CharStr cs = "some char";   /* 推断宿主 char * */
    printf("%d\n", cs.len());     /* = ct_str_len(cs) */
    return 0;
}
```

要点：

- `out.puts` 展开成主机 `std::io::Stdout` 上的既有 `puts` recipe，生成 C 就是 `puts("hi")`；
  别名不产生 iface / vtable，`std::io::Stdout` 的限定写法不受影响（§4.10）。
- `CharStr cs = "...";` 生成 `char * cs = "...";`，方法仍走 `map trait CharStr for type char *`；
  不生成 struct、不装箱，C ABI 只看到 `char *`。
- 只有**局部变量 + 初始化式**会物化：`CharStr cs;`、参数/返回值/字段、`Vec<CharStr>` 都是固定
  诊断（首版不做泛型物化）。
- import 路径支持两种布局：整条路径是 unit（`std::io::Stdout` → `std/io/Stdout.m.ct`）或父路径
  是 unit（`app::model::Point` → `app/model.h.ct`）；两条都在时报歧义。
- 别名目标必须是导入单元导出的类型 / trait / 静态 trait；函数目标有单独固定文案。

权威定义见 [spec §4.42.1](language-spec.md) 与 [spec §4.84](language-spec.md)。

## 11. 命令行速查

| 命令 | 作用 |
| --- | --- |
| `ct <in.ct>` / `ct compile <in.ct>` | 单文件编译：普通 `.ct` 只写 `.c`，`.h.ct` 才额外写同名 `.h`；只接受**单文件单元**，`import` 需改用 `ct build`（`-I` 同理只对 build 生效） |
| `ct <in.ct> -o <out.c>` | 指定输出路径 |
| `ct check <in.ct>` | 只跑受限语义检查、不写 `.c`（仅单文件单元，`import` 不被接受）：调用点 arity / 实参类型 / trait 方法歧义 / impl 签名漂移（及既有 leak / 借用类发现）以 `error:` 报告，有任何发现退出 `1`，干净退出 `0` |
| `ct build <in.ct>… [-o <exe>]` | 多文件构建：默认把生成的 `.c` 放进 `.ctbuild/`，再调用 C 编译器产出可执行文件（`-o` 是文件名，默认 `a.out`） |
| `ct build --emit-c … -o <dir>` | 只发 C：用户 TU + 一份 `ct_runtime.c/.h`，`-o` 是输出目录，并打印建议的 `cc` 行；带增量缓存 |
| `ct build --emit-c=single … -o <dir>` | 只发一个 `.c`：用户代码在前，`lib/core` 运行时段后置，每个用户函数带 `/* file.ct:NN */` 标记 |
| `ct build … --runtime-checks` | 在接口派发前检查空 vtable，空则带 `文件:行` abort；默认关闭，关闭时产物不变 |
| `ct build … --outdir <dir>` | 默认形态下改中间产物目录（默认 `.ctbuild/`） |
| `ct build … --cc <path>` / `--cflags <s>` / `--ldflags <s>` | 透传 C 编译器与编译/链接参数（可重复，也可空格分隔）；标志值按 shell 片段原样拼进命令，**不要传入不可信内容** |
| `ct build … -I <dir>` | 追加导入搜索根（可重复） |
| `ct build … --ns-root <dir>` | 目录 = namespace 的校验树根 |
| `ct … --emit-map <file\|->` | 写出反向映射表 JSON（trait/struct/函数/impl/map → 生成的 C 符号） |
| `ct … --diagnostics=json\|text` | 告警格式（默认 `text` 写 stderr）；`ct check` 下同一批记录按错误报告（`file:line:col:`），JSON 对象带 `"severity":"error"` 与 `"col"` |
| `ct … --line` / `--no-line` | 覆盖 `#line` 默认（`build` 默认开、`compile` 默认关） |
| `ct … --std=c99\|gnu99` | 写进 C 编译器的命令行，产物暂无异 |
| `ct get [--force] <spec>[@<range>]` | 拉包进共享 store（`$CT_HOME/pkg/<publisher>/<name>/<version>/`）并写 v2 `ct.lock`（唯一会用系统 `git` 的子命令）；**无内置 pin 表**，裸名一律诊断，命名包写 `<publisher>/<name>` 并配 `--index <file>` / `CT_INDEX`，或直接用 git URL / 本地目录；`requires` 不满足则失败且不改动既有 `ct.lock`（`--force` 继续并告警） |
| `ct update` | 离线：v2 校验 store 并保留已钉住的版本；v1 沿用旧 vendor 路径重解 |
| `ct install` | 离线校验 `ct.lock` 与 store，把各包的 `cflags` / `ldflags` 与 store 的 `-I` 拼成**一条**构建命令 |
| `ct verify [--strict]` | 离线校验 store 与 v2 `ct.lock`；`--strict` 拒绝 `dir` 行与 v1 lock |
| `ct migrate` | 离线把 v1 `vendor/` 树写进 store 并重写 v2 `ct.lock` |
| `ct pkg check <dir>` | 只读 preflight：校验 `ct.pkg` 的 `name` / `publisher` / `version` / `ns-root` 四项；不是发布 API |
| `ct index verify [<file>] [--json]` | 本地只读审计索引：逐行结构校验，不联网、不写 store/lock；退出码 `0` / `1` / `2` |
| `ct -v` / `ct -h` | 版本 / 用法 |

退出码：成功 `0`，语法或 I/O 错误 `1`；`ct index verify` 另有 `2`（索引不可读或用法错误）。**源码诊断**（解析期与语义期）格式为 `文件:行:列: error: 描述`；
语义类记录（调用点 arity / 实参类型 / trait 方法歧义 / impl 签名漂移）中，`ct build` 只把
**impl 签名漂移**当硬错（退出 `1`、不写 `.c`），其余仍是 `warning:`；`ct compile` 全部保持 warning；
`ct check` 把同一批记录升为 `error:` 并退出 `1`；
**驱动层**错误（输入打不开、参数不对、超过上限）以 `ctc: ` 开头，不假装指向某一行。

## 12. 会踩的坑

按「最常遇到」排序。第 2–4 条是**冻结的 L2 行重写管线**的限制，ct-ast（主线）是 AST 管线，
「跨行 / 单行函数体 / 注释续行」都不适用（对照见 [language-spec §6.2](language-spec.md)）：

1. **顺序敏感**：编译器单趟顺序扫描，定义必须在使用之前；签名表里还没有的函数不会被特判。
2. **跨行的语句不重写（仅 L2）**：L2 按行处理，`p.greet()` 跨行书写，或构造与语句写在同一行
   （`int main(){ … p.greet(); }`），都不会被改写；一行一句是 **L2** 的硬要求。ct-ast 没有这个限制，
   两种写法都照常派发。
3. **块注释只保护第一行（仅 L2）**：L2 里 `/* … */` 的续行会被当普通代码行处理，其中的 `self`、
   方法调用照常改写；多行注释里别写看似代码的东西。ct-ast 则**整段丢弃注释**（生成物不保留源码注释），
   注释里的代码既不改写也不留下痕迹。
4. **单行函数体不处理（仅 L2）**：`int f() { return 1; }` 与函数头同处一行时，L2 不重写体内的派发；
   ct-ast 照常派发。
5. **`switch` / `do-while` / `goto` 均已支持**（第 7 批起，见 §4.13 / §4.16 与 README 的变换表）；
   早期「在 `{` 处报 `unexpected token`」的说法已过时，也不必再手工构建 L0 种子绕过。
6. **块式 namespace 与跨命名空间裸调用**会被 ct-ast 拒绝；用分号式声明 + 限定调用。
7. **struct 类型的数组字段**：L0 / L2 不支持，ct-ast 已支持（逐元素写 vptr，见 §6 与
   [language-spec §6](language-spec.md)）；其余组合先查 [language-spec §4.8](language-spec.md)。
8. **容量按需增长**：计数表从初始值（如 `MAX_FUNCS` 512、`MAX_TRAITS` 64）倍增到形式上限
   `CAP_LIMIT`=65536，文本到 `TEXT_LIMIT`=65536 字节；只有深度 / 错误恢复保留固定值。
   超限报错、绝不静默截断（[§7](language-spec.md) 有策略表；旧的 `too many …` 上限表已退役）。

## 13. 链中物化 `$name`（Phase 76，v0.76.0 起可用）

> **状态：Phase 76 规划中，当前 `ct` 不接受 `$name`，本节不是可运行语法。**
> 现在请用 §13.4 的两行拆链或 `into`；本节只用于评审/预览，避免把规划当成现状。
> 依据：[Phase 76 卡](phases/v0-PH-76/card.md)、[battle inline-materialize-2](../battle/inline-materialize-2/verdict.md)。

### 13.1 目标

Ct 鼓励方法链；有些链需要在中间把返回值留下来复用/调试：

```ct
M x;
N y;

a.m()$x.n()$y;
```

规划语义是普通赋值：

```ct
x = a.m();
y = x.n();
```

- 多个 `$name`；
- 允许链尾 `$name`；
- `name` 必须已声明，**不要求初始化**；
- `name` 类型必须等于该跳返回类型；
- 不接管所有权，不改 vptr/装箱/AutoDrop。

### 13.2 允许的形态

```ct
/* trait 接口：只能声明，不能 {} 默认值 */
Trait t;
a.m()$t.n();

/* 具体 struct：声明或 {} 均可 */
S s;
S z = {};
a.m()$s.n();

/* 普通 struct：声明本身不保证字段零；{} 显式零 */
P p;
P q = {};
a.m()$p.n();

/* 标量：int i; 不是 0；$i 赋值后才安全 */
int i;
a.m()$i.n();

/* 指针：空值用 0 */
M *ptr = 0;
a.m()$ptr.n();
```

### 13.3 拒绝的形态

```ct
Trait t = {};          /* trait 没有具体类型，不能构造 */
N x;
a.m()$x.n();           /* 类型不匹配 */
a.void_method()$x.n(); /* 返回 void，无可赋值结果 */
a?.m()$x.n();          /* ?.m 未实现 */
own M x = ...;
a.m()$x.n();           /* own/borrow/const 目标拒绝 */
a.m()$M x.n();         /* $ 不是声明 */
if (a.m()$x.n()) { }   /* 条件位置 */
f(a.m()$x.n());        /* 实参位置 */
arr[a.m()$x.n()];      /* 下标位置 */
"url".method()$x.n();  /* type-host/recipe 不在 v1 */
```

### 13.4 现在怎么写

```ct
/* 链中物化：v0.76.0 起可用（语句表达式内） */
M x;
a.m()$x.n();

/* 等价的显式拆链 */
M y = a.m();
y.n();

/* 同一对象的兄弟方法：当前可用 */
a into {
    .m();
    .n();
}
```

### 13.5 可选链交互（当前未实现）

```ct
a.m()$x?.n().l()       /* 设计目标：x 先物化，再走可选链 */
a.m()$x?.n()$y.l()     /* 拒绝：$y 在可选链之后，可能未赋值 */
```

- **当前状态**：`$x` 已在 v0.76.0 实现（见 §13.1–13.4）；`?.n()` 是可选方法调用，L53-7 仍未支持。
- **L53-7 落地后**：允许 `$x` 后接可选链；`$x` 先赋值再判空。
- **永久拒绝**：`$y` 不得出现在 `?.` 之后或可选分支内；可选链可能跳过赋值，`$y.l()` 没有可证明的初始值。
- **v1 范围**：Phase 76 不实现 L53-7；`$x?.field` / `$x?[i]` 可接已实现的字段/下标可选链，`$x?.n()` 仍报 L53-7。

### 13.6 与 SH-73 的边界（已由 SH-110 解除）

自 SH-110 起，动态派发的方法结果可作下一跳接收者：

```ct
a.m().n();      /* 编译，按 hop 物化；每跳只求值一次 */
```

`$name` 仍是可用的显式物化写法，但不再是链式调用的必要条件。

## 14. 可选链 `?.` / `?[`（Phase 53，v0.53.0 起可用）

`p?.f` / `p?[i]` 只在**指针接收者**上生效：接收者为 `0` 时整条表达式得 `0`，非空时等于
`p->f` / `p[i]`。struct 值、含 `Drop` 的值与可选方法调用都不在范围内。

```ct
#include <stdio.h>

struct Node { int value; struct Node *next; }

int main(void)
{
    struct Node n = { 3, 0 };
    struct Node *p = &n;
    struct Node *missing = 0;
    printf("%d %d %d\n", p?.value, p?.next?.value, missing?.value);
    return 0;
}
```

```sh
ct build opt.ct -o opt && ./opt
# 3 0 0
```

- `p?.value` 在 `p` 非空时取字段；`p?.next?.value` 任一跳为空就短路成 `0`。
- `?[` 同形：`m?[k]` 对 `Map` 指针先 `get` 再判空，单次求值。
- **明确不做**：`T?` / `Maybe<T>`、可选方法调用 `p?.m()`、`p?.b = 1`、`&p?.b`；这些属
  L53-7 及后续范围。`$name` 与 `?.` 的交互见 §13.5。
- 依据：[spec §4.65](language-spec.md#465-可选链---phase-53仅-ct-ast)。

## 15. `ref` / `out` 参数（Phase 78，v0.78.0 起可用）

> 完整可跑样例：[examples/50_ref_out](../examples/50_ref_out/prog.ct)；本节代码是教学片段。

源码里不再写 `&` / `*`：`ref` 表示可读写的借用参数，`out` 表示由被调方写出的参数。
两者只在**形参表**里是关键字，`int out;`、`time_t *ref;` 仍然是普通声明。

```ct
void inc(ref int x)
{
    x = x + 1;          /* 发射 (*x) = ((*x) + 1); */
}

bool parse_length(Str s, out int len)
{
    len = s.len;        /* out 必须在每条退出路径赋值 */
    return len != 0;
}

int main(void)
{
    int v = 1;
    int n;
    inc(v);             /* 发射 inc(&v); */
    if (parse_length("ab", n)) {
        return (v == 2 && n == 2) ? 0 : 1;
    }
    return 1;
}
```

签名发射成普通 C 指针（`void inc(int *);`），函数体读写发射 `(*name)`，调用点自动取 `&`：

**C 对照**（`ref` / `out` 发射）：

```c
void inc(int * x) {
    (*x) = ((*x) + 1);
}
int main(void) {
    int v = 1;
    inc(&v);
    ...
}
```

### 15.1 能传什么

`ref` / `out` 的实参必须是**可赋值 place**：变量、字段、`*p`、数组元素、`Vec` 元素
（`v[i]`，发射为 `at()`）；`Map` 元素在语言里是 `V *`，可写位置写成 `*m[k]`。
字面量、表达式、调用结果、cast 与自定义下标一律硬错
（`ref/out argument must be an assignable place`）。

### 15.2 `out` 的两条约束

- **调用方初始化**：标量、无 `Drop` 的 struct、指针可以未初始化；owning 类型
  （`String` / `Str`、`Box<T>`、`Vec<T>`、`Map<K,V>`、`use Drop` 的 struct）必须已有值，
  否则报 `out owning argument must be initialized`。
- **每条退出路径赋值**：`ct build` 与 `ct check` 默认硬错。顺序与 `if/else` 是精确的；
  循环、`switch`、`goto` 保守（循环/`switch` 内的赋值不算循环之后有值；`goto` 跳转时
  必须已赋值）。函数体里每条 `return` 和函数末尾都会检查。

### 15.3 方法、trait 与边界

trait 方法、trait 默认体、`impl` 方法、固有方法与泛型 impl 使用同一规则；vtable 槽与
实现定义都发射 `T *`，impl 的 `ref`/`out` 注解必须与 trait 一致。数组/函数指针形态的
ref/out 参数、`ref` 的借用检查、跨过程定值不在本阶段；`ref` 被存储的透传风险仍由契约与
直接 lint 承担（J-4b，契约见 [§4.68](language-spec.md)）。

## 16. 可选的类型检查：`ct check --types`（Phase 32）

默认的 `ct check` 只做语法与既有语义检查；想让它顺手拦下明显的类型错，加 `--types`：

```sh
ct check --types app.ct
```

它只盯三处：声明初值与赋值（含 `into` 块里的 `.field = expr`）、`return`、以及
`Vec` / `Map` 和用户泛型的固有方法实参。

```ct
int x = "s";            // initializer: expected 'int', got 'char *'
x = "s";                // assignment: expected 'int', got 'char *'
int f() { return "s"; } // return: expected 'int', got 'char *'
int g() { return; }     // return: missing a value (function returns 'int')
Vec<int> v = {1};
v.push("s");            // argument 1: expected 'int', got 'char *'
```

判定是粗粒度的：两侧都是指针时不比较基类型与层数，算术类之间一律放行，裸 `0` 可填任何指针；
数组、闭包、函数指针、`void` 实际值等判不出的位置保持沉默。`ct build` / `ct compile` 从
v1.2 起默认执行这三类判定（默认 `error`，`--check-level=warn|off` 降级/关闭）；`ct check`
仍需显式 `--types`，其输出与从前一致。

## 17. `Box<T>` 与 `new`（Phase 81，v0.81.0 起可用）

> 完整可跑样例：[examples/52_box_new](../examples/52_box_new/prog.ct)；本节代码是教学片段。

单个堆对象现在有 owning 句柄，不再手写 `malloc` / `free` / `T *`：

```ct
struct Record { int id; String tag; }

int main(void) {
    Box<Record> r = new Record { 7, "x" };
    r.id = 8;                            // b.f / b.f = 自动解引用
    char tagbuf[8];
    r.tag.to_char_str(tagbuf, 8);
    printf("%d %s\n", r.id, tagbuf);
    r.release();                         // 显式释放（同 Vec 的协议）
    return 0;
}
```

`Box<T>` 是 16 字节句柄（`BoxHdr *h` + `T *ptr`），8 字节 `{refs, aux}` 头在 payload
前；`release()` 归零时按静态类型释放 payload 的 owning 字段，`retain()` 共享。`at()` 返回
`T *` 借用视图，`release()` 后失效（ASan 可抓，编译器不做运行期检查）。

`new` 是上下文关键字：只有 `new T { ... }` 才是构造；`int new;`、`r.new` 仍是标识符。
它只接受具名、非泛型 struct，`new String` / 数组 / 容器 / 内建句柄硬错；全局/`static`
初始化器也不能用 `new`（运行时分配）。

复制已有值用工厂，而不是 `new`：

```ct
struct Point { int x; int y; }
Point p = { 1, 2 };
Box<Point> b = Box<Point>::of(p);       // 复制构造；owning 叶 retain
```

`Box<String>` 只走 `Box<String>::of(s)`；`new String` 仍是硬错。`Box<Str>` 与
`struct Bad { Str tag; }` 在类型/声明层硬错。引用环是作者责任：互持 `retain()` 后释放
句柄仍泄漏，编译器不报环；`--debug-leaks` 若实现也只报未配对 alloc/release 计数。
`ct build` 跨单元 `Box<T>` 在 v0.81.0 仍不支持；单文件 / 单单元 build 自 SH-116 起可用
（compile 模式一直可用）。

## 18. 最小 ADT 与 `match`（Phase 84，v0.84.0 起可用）

一个成员的负载列表把 `enum` 变成**名义和类型**；`match` 用穷尽分支把它拆开。
v0.84 先落最小集合（名义和类型、负载、穷尽检查、变量绑定）；v1-PH-2 的 S4–S6
补上字面量 / 嵌套 / 结构体模式、or / 守卫与泛型 ADT。完整可跑样例见
[examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct)、
[examples/68_adt_guards](../examples/68_adt_guards/prog.ct) 与
[examples/69_generic_adt](../examples/69_generic_adt/prog.ct)。一个覆盖 S4/S5/S6 的可执行片段见
[examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct)。

ADT 声明与 `match` 的 normative 形态见
[language-spec §4.73](language-spec.md#473-最小-adt-与-matchphase-84仅-ct-ast)；这里只讲用法，不再重复一份代码。
空分支照常写成 `Shape.Empty() => { return 0; }`，`match` 必须覆盖每个 variant。

**两形态判据**：成员带括号负载 = ADT；所有成员都不带负载 = 现行 C `enum`
（成员仍是文件作用域整型常量）。两种形态不能混用：有负载后，显式 `= 1` 或无负载
成员都是硬错。

**构造**：`Shape.Circle(2)`；零负载变体写 `Shape.Empty()`（括号不能省）。裸变体名
（`Circle(2)`）不引入。实参个数/类型与负载字段不符是编译错：

```ct
Shape bad = Shape.Circle(1, 2);   // error: 'Shape.Circle' takes 1 argument, but 2 given
Shape also = Shape.Circle("x");   // error: argument 1 of 'Shape.Circle': expected 'int', got 'char *'
```

**穷尽**：必须写全变体，或显式写一个 `_` 兜底；漏一个就编译错并给位置：

```ct
match (s) {
    Shape.Circle(r) => { return r; }
}                                  // error: match does not cover variant 'Shape.Rect'

match (s) {
    Shape.Circle(r) => { return r; }
    _ => { return 0; }             // 显式兜底；不写就是漏分支
}
```

`ct check --types` 会提示“全部变体已覆盖却仍写 `_`”（wildcard 会掩盖以后新增的变体）。
`match` 仍是普通标识符：`match(x);`、`int match(int)`、`n.match(...)` 都不变。

**绑定是副本**：每支绑定的是负载值的一份拷贝，改它不会改被 match 的值；分支体没有
fallthrough，一支结束就离开 `match`。所以“先算再落出”的写法是自然的：

```ct
int n = 0;
match (s) {
    Shape.Circle(r) => { n = r; }
    Shape.Rect(w, h) => { n = w * h; }
    Shape.Empty() => { n = 0; }
}
// 这里 n 已被赋值
```

**主语可以是指针**：`match (node) { Node.Num(v) => …, Node.Add(l, r) => … }`
（`node` 为 `Node *`）与值主语同形；`break` 在分支里仍表示外层循环的 break。

**布局**：ADT 是值类型；`struct Shape { int tag; union { … } u; }` 的 normative 布局见
[language-spec §布局与 ABI](language-spec.md#布局与-abi冻结)，此处不再重复代码块。

`int tag` 在偏移 0，payload union 紧随其后；`pub` ADT 的这一定义连四条
`_Static_assert` 一起进生成头。ADT 没有 vtable、没有分配、不是 trait 接口值。
`pub enum` 放进 `.h.ct` 后，其他单元可直接 `import` 并构造/匹配。

**表达式形式（LANG-29 S4 / B5 起）**：同一个 `match (s) { … }` 也能当值用：

```ct
int area2(Shape s)
{
    return match (s) {
        Shape.Circle(r) => { yield 3 * r * r; }
        Shape.Rect(w, h) => w * h,
        _ => 0,
    };
}
```

臂写 `Pattern => expr`，或写块并用 `yield expr;` 作为唯一正常出口；所有产值臂的类型
必须一致；臂以 `return` / `break` / `continue` 结尾时按发散处理。主语仍只求值一次。

**模式扩展（v1-PH-2 S4 / S5）**：除变体模式外，`match` 还接受三种模式，并可组合：

- **字面量**：整数 / 字符字面量按值比较（`bool` 写 `0` / `1`；字符串字面量不支持）；
- **嵌套 / 结构体**：负载位置可再写任意模式（`Shape.At(Point { x: 0, y })`），
  `x: 0` 是显式子模式、`y` 是字段简写绑定、`..` 收掉剩余字段；
- **or / 守卫**：`Circle(r) | Square(r)` 在任意模式位置可选其一，`pattern if expr`
  在匹配后求值、为假就落到下一臂；**守卫不计穷尽**，仍要一条无守卫臂覆盖该变体。

```ct
match (s) {
    Shape.Circle(r) | Shape.Square(r) => { return r * r; }
    Shape.Rect(w, h) if w > h => { return w; }
    Shape.Rect(w, h) => { return h; }
}
```

**泛型 ADT（S6）**：`enum Opt<T> { Some(T v), None() }` 的负载可写类型参数；实例化
`Opt<int>` 是独立布局，构造与模式可写全名 `Opt<int>.Some(7)`，也可由主语类型推断成
`Opt.Some(v)`；泛型实例可再作类型实参（`Opt<Opt<int>>`）。完整用法见
[examples/69_generic_adt](../examples/69_generic_adt/prog.ct)。一个覆盖 S4/S5/S6 的可执行片段见
[examples/67_adt_patterns](../examples/67_adt_patterns/prog.ct)。

**边界**：`match` 的主语是 ADT、结构体或整数族值（普通 `int` 必须带字面量臂与 `_`；
ADT 主语之外仍保留 `match needs an ADT value` 的旧诊断文案）；
owning payload 按 retain 副本绑定，ADT 值按 retain/release 浅共享，作用域出口自动释放
（LANG-29 S2 / B3）。计数：ADT / 变体 / 负载字段按需增长到形式上限 65536，旧 64 / 16 / 8 语义上限已退役。
C enum 与 `switch` 的行为完全不变。

把 `node->kind` 判别机械改写成穷尽 `match` 的做法见
[patterns §6](patterns.md#6-kind-判别改写成穷尽-match)。

## 19. 词法边界：长名字、长字符串与相邻字面量（v0-PH-86；v1-PH-2 S1a-0 C2o 起按需）

> **§20–§21 属编译器内部实现**（解析器判别式、发射器不动点），普通使用者可跳过；§19 讲的是
> 用户可见的标识符 / 字面量长度上限，写超长名字或字面量时才需要。维护说明见
> [selfhost/README](../selfhost/README.md)。

词法器把 token 存成源缓冲的视图；单个标识符 / 字符串字面量按需容纳到形式文本上限
`TEXT_LIMIT` = 65536 字节。旧的 159 字符标识符与 158 字节单字面量上限已退役：
2000 字节的名字与字面量都能直接用。只有超过 65536 字节（资源保护上限）才报
`identifier is too long (over the 65536-byte formal text limit)` 或
`string literal exceeds 65536 bytes; split it`，绝不静默截断。相邻字面量仍会在编译期拼接：

```ct
#include <stdio.h>

int main(void)
{
    const char *s = "hello, " "world";   /* 相邻字面量拼接 */
    printf("%s\n", s);
    return 0;
}
```

真实程序不应触到形式上限；需要更长的静态文本时优先拆成相邻字面量或写入初始化器。
实现细节（`{ptr,len}` 视图、不保证 NUL、只在 C 边界转换）见
[language-spec §2](language-spec.md#2-词法与书写要求ct-ast)；用户代码不需要关心它。

## 20. 解析器/检查器的判别式：先切片，再换 `match`（v0-PH-87，v0.87.0）

> 属编译器内部实现，正文已迁至
> [selfhost/README](../selfhost/README.md#实现注记判别式切片与发射器不动点20--21)。
> 一句话小结：把每种 kind 的分支体搬进具名函数、判别式只读一次 kind，漏一支就是编译错，
> 不会静默兜底。

## 21. 发射器切片与自举不动点：日常 2 轮，tag 前 3 轮（v0-PH-88，v0.88.0）

> 属编译器内部实现，正文已迁至
> [selfhost/README](../selfhost/README.md#实现注记判别式切片与发射器不动点20--21)。
> 一句话小结：发射器同样「读一次 kind、调一个切片函数」；自举不动点日常 2 轮、tag 前 3 轮。

## 22. `String` / `Str`：拥有还是借用（Phase 80，v0.80.0 起可用）

> 完整可跑样例：[examples/40_str_ownership](../examples/40_str_ownership/str_ownership.ct)；本节代码是教学片段。

**判据只有一条**（与 [idioms §3](idioms.md) 同源）：这份数据过了这行还要活着 → `String`；只看一眼 → `Str`。

```ct
String greet(Str name)
{
    Str prefix = "hello, ";
    return prefix.concat(name);
}

int main(void)
{
    String who = "ct";
    String msg = greet(who.as_str());
    msg.println();
    msg.release();
    return 0;
}
```

```sh
ct build greet.ct -o greet && ./greet
# hello, ct
```

- `who` 是 owner，`who.as_str()` 借出视图；`msg` 是函数里新造的 owner，连所有权一起返回。
- 字面量 / 空串是只读区 immortal，`release()` 是 no-op；要独立副本用 `to_string()`。
- `Str` 是 `{ptr,len}` 视图：**不能作 struct 字段或 `Map` 键**（硬错）；`Vec<Str>`、`Option<Str>`、
  ADT 负载、全局 `Str` 可编译，但存的是视图，owner 必须先死（[spec §4.70](language-spec.md)）。
  非 immortal 来源存入这些位置在 v1.1 起报 warning（`ct check` 为 error）；literal / 参数 /
  全局 / `self` 的视图不报（LANG-22）。
- 释放分层：局部/参数自动；`String` 字段在宿主 `use Drop` 且无显式 impl 时有胶水；
  `Vec`/`Map` 字段、全局、ADT payload 由作者处理（[idioms §2](idioms.md)）。
- `char *` 方法来自内置层 `core::CharStr`，零 import 可用（LANG-33 / D-036；std 0.20.0 的
  `std::str::CharStr` 在 0.21.0 删除，迁移期 core 胜出并给一条 warning）；`.data` 不保证 NUL。

### 22.1 把字符串写到 stdout：`print()` / `println()`（LANG-35，v1.2 起可用）

`Str` / `String` / `char *` 三个类型都有同一套**变参**出口：receiver 就是 C 格式串，额外实参
原样交给 C 的 `printf` 规则。所以 C 风格的写法可以直接用，不需要先 `to_char_str(buf, cap)` 写入栈缓冲、也不用手工拼
`String`。

```ct
int main(void)
{
    Str tag = "net";
    tag.print();                       // 数据通道：输出自身 "net"，无换行
    printf("\n");

    Str msg = "Hello %s, I am %s, and %d years old\n";
    msg.printf("Tom", "Jason", 31);    // 格式通道；\n 写在格式串里

    String owned = "%s:%d\n".to_string();
    owned.printf("port", 8080);        // port:8080 + 换行
    owned.release();

    "raw %s / %d / %ld\n".printf("x", 7, 1234567890L);
    "100%%\n".printf();                // 100%（printf 里百分号写 %%）
    "100%\n".println();                // 数据通道：100% 原样输出
    return 0;
}
```

- `print` / `println` 是**数据通道**：只写 receiver 的字节，`%` 不解释，内嵌 `\0` 也是数据；
  `println` 只比 `print` 多一个 `'\n'`，两者都不接受额外实参。
- `printf` 是**格式通道**：receiver 是 C 格式串，尾段透传，`%` 按 C 解释；它**不**自动换行。
  要换行就把 `\n` 写进格式串。
- `Str` / `String` 的数据通道用 `fwrite`，保留内嵌 `\0`；`char *` 的数据通道用 `fputs`，
  首个 `\0` 截断。格式通道（`Str`/`String.printf`）会构造 NUL 视图，所以也在首个 `\0` 截断。
- **32 KB 阈值只属于格式通道**：`Str` / `String.printf` 的 receiver 长度 ≥ 32768 字节时，
  不再做格式解释，整串按原始字节写出；数据通道没有阈值，总是写全部字节。
- 可变段不检查类型与个数，错误在运行期才出现，责任在调用方；`printf` 第一次收到尾部时
  stderr 有一条 warning（`.m.ct` 的 `char *` recipe 静默）。
- 实现：数据通道是 `fwrite` / `fputc`（`char *` 是 `fputs` / `fprintf`），不经过 `va_list`；
  `char *printf` 直接是 C `printf`；`Str` / `String.printf` 才走 `ct_str_emit`。
  `ct_str_emit_cstr` 已删除。
- 完整规范见 [spec §4.78](language-spec.md)，裁定见 [D-039](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-039.md)；
  花括号模板写法见 §22.2。

### 22.2 模板字面量：唯一入口 `.format()`（LANG-32 / LANG-37，v1.2 起可用）

字符串字面量接收者上的 `.format()` 把 `{name}` / `{a.b.c}` 展开成一个**新的 owning `String`**；
`print` / `println` / `printf` 都不解析花括号；前两者是数据通道，`printf` 是 §22.1 的 C 格式通道。

```ct
struct User { int age; String name; }

int main(void)
{
    char *who = "Ct";
    int n = 3;
    struct User u;
    u.name = "ann";
    u.age = 30;
    String s = "hi {who}, {u.name} is {u.age}, n={n}.".format();
    s.println_to(ct_str_stdout());       // hi Ct, ann is 30, n=3.
    s.release();
    "hi {who}".println();                // 透传：hi {who}
    return 0;
}
```

- 占位白名单：`Str` / `String` / `char *` / `int` / `long` / `bool`；其它类型先 `.as_str()`，
  否则编译期报 D035-2。字段路径只写 `.`（指针接收者先绑局部变量）。
- **`.format()` 不做 printf 解析**：字面段与 `Str` / `String` 占位按字节追加，模板文本或占位值
  里的 `%` / `%s` / `%n` 都是数据（`%n` 不会写内存）。和 §22.1 的 C 格式透传是两条路径：
  只有 `.format()` 解析花括号；`print` / `println` 打印字面花括号。
- `{{` / `}}` 是字面花括号（仅 `.format()` 内）；`\{` / `\}` **不是**转义。`.format()`
  是值表达式，可赋值 / 返回 / 作为实参；实参必须为 0（D035-3 的旧“模板 + 多余实参”错误改为
  `format() takes no arguments`）。D035-3b（模板语句不产值）随之废止。
- 写出流用 `Str` / `String` 的 `print_to(out)` / `println_to(out)`：参数是 `void *`，
  不解析 `%` / 花括号；`ct_str_stdout()` / `ct_str_stderr()` 给标准流句柄（strict 边界可用）。
  不要用 `println()` 打印格式化结果——它只写字节；格式化请用 `printf(...)`。
- 字面量接收者调非模板方法时，若可见的 `char *` 宿主没有该方法，按**编译期定长 `Str`** 物化；
  `char *` 候选优先。`char *` 的 `.print()` 走 `fputs`，在首个 `\0` 截断；物化成 `Str` 后
  走 `fwrite`，保留全部字节。`"a\0b".print()` 在 `char *` 路径是 1 字节，在 `Str` 路径是 3 字节。
- 方法也可以变参（`int println(...)` / `int add(int a, ...)`）：实例方法的 `self` 就是 C 要求的
  具名参数，vtable 槽是 `ret (*)(void *, <具名...>, ...)`。可变段**不检查**类型与个数，第一次
  进尾时 stderr 有一条 `ctc: warning: … passed through unchecked …`；错误在运行期才暴露，责任
  在调用方。trait 与 impl 的 `...` 必须一致（D035-7），闭包不能进尾（D035-8）。
- 规范：[spec §4.82](language-spec.md)（`.format()` / `print_to`）、[§4.83](language-spec.md)
  （方法变参）；裁定 [D-035](https://github.com/samxxu/ct-governance/blob/main/docs/decisions/D-035.md)。

### 22.3 UTF-16 类型对：`U16String` / `U16Str`（Phase 80，v0.80.0 起可用）

UTF-8 的 `String` / `Str` 之外，内置层还有一对 UTF-16 句柄：`U16String` 拥有、`U16Str` 借用；
规范名（v1.2 起）是 `core::utf16::U16String` / `core::utf16::U16Str`。UTF-16 值只从**显式工厂**
产生，字面量不会隐式变成 UTF-16；跨编码只走工厂，例如 `U16String::from_utf8(Str)`。

```ct
int main(void)
{
    String s = "hi";
    Str v = s.as_str();
    U16String u = U16String::from_utf8(v);   // 显式跨编码
    U16Str w = u.as_str();

    printf("%d %d %d %d\n", s.len, v.len, u.len, w.len);
    u.release();
    s.release();
    return 0;
}
```

工厂的 `Str` 形参是绑定点：字面量可以直接传入（物化为零拷贝的 immortal `Str` 视图），
`U16String u = U16String::from_utf8("abc")` 与先绑 `Str` 再传等价；`U16String x = "abc"`
仍是硬错。

```sh
ct build u16.ct -o u16 && ./u16
# 2 2 2 2
```

- `U16String` / `U16Str` 共享 8 字节 `ct_str_hdr` 头、按 `uint16_t` 计载荷；code-unit 判定与视图由
  `ct_u16_*` 提供，UTF-8 解码复用 `ct_str_seq_len` / `ct_str_decode`。
- 完整样例：[examples/72_u16_strings](../examples/72_u16_strings)；API 见
  [lib/core/README](../lib/core/README.md)。
- 规范：[spec §4.70 的 UTF-16 段](language-spec.md)。

## 23. 切片 `T[]`：长度跟着指针走（Phase 79，v0.79.0 起可用）

> 完整可跑样例：[examples/51_slice](../examples/51_slice/prog.ct)；本节代码是教学片段。

```ct
int sum(int[] xs)
{
    int total = 0;
    for (int i = 0; i < xs.len; i++) total += xs[i];
    return total;
}

int main(void)
{
    int a[] = { 3, 1, 4, 1, 5 };
    int[] s = a;
    printf("%d %d\n", sum(s), sum(s[1..3]));
    return 0;
}
```

```sh
ct build sum.ct -o sum && ./sum
# 14 5
```

- `int[] s = a;` 从定长数组自动补长度；`s[1..3]` 是半开区间（元素 1、2 → `1 + 4 = 5`）。
- 传参写 `sum(int[] xs)`，不要 `sum(int *xs, int n)`；`xs.len` 是元素个数。
- `T a[] = { … }` 仍保留（推断长度的 C 数组）；`T a[]` 作形参/字段/无初值声明已弃用，
  v0.79 警告、v1 硬错（[spec §4.69](language-spec.md)）。
- 位置白名单：参数/局部/返回；字段、全局、接口值、`Box<T>`、`Option`/`Result`、容器、
  数组元素、泛型实参、闭包捕获一律硬错。
- `s[i]` 带边界 trap；`s.get(i)` 软访问；`const T[]` 写元素硬错。

## 24. 下一步

- [language-spec.md](language-spec.md) —— 每一条展开规则的权威定义
- [polymorphism.md](polymorphism.md) —— 为什么用 vtable 而不是别的写法
- [architecture.md](architecture.md) —— 编译器内部怎么按行改写
- [roadmap.md](roadmap.md) —— 已落地与后续阶段
- 新特性专章：§14 可选链、§15 `ref` / `out`、§16 `ct check --types`、§17 `Box`、§18 ADT/`match`、
  §22 `String` / `Str`、§23 切片 `T[]`、§10.21 `import ... as` 与静态 type class
  （先看顶层「入门路径」/「按层阅读」选层）
- `examples/**` —— 71 个示例目录（`find examples -mindepth 1 -maxdepth 1 -type d | wc -l` 实测；
  其中 `49_socket` 为文档型；完整索引见 [examples/README.md](../examples/README.md)）；
  `test/cases/**` —— 每个语法点的最小快照
- 编辑器支持：独立仓 [ct-vscode](https://github.com/samxxu/ct-vscode)（纯声明式高亮、snippets、跳转索引，零运行时依赖）
- 方言：`examples/07_dialect/` 演示「注释里的 DSL → 纯 Ct」，编译器对此零感知
- 包管理：`ct get` / `ct update` / `ct install` / `ct verify`，清单格式见
  [phases/v0-PH-8/card.md](phases/v0-PH-8/card.md)，17.5 的增量（比较器范围、离线重解、显式索引、
  构建元数据）见 [phases/v0-PH-17/card.md](phases/v0-PH-17/card.md)
