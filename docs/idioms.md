# Ct 惯用优先级（idioms）

> 中文 · [English](idioms.en.md)
>
> **定位**：选型与优先级，不是语法手册。语法与语义以 [language-spec](language-spec.md) 为准；
> 面向 C 程序员的迁移心智见 [guide-for-c-programmers](guide-for-c-programmers.md)。
>
> **适用版本**：当前主线 **ct-ast**（实际版本以 `ct -v` 为准）。
>
> **v1.2 新特性入口**：常量键折叠 I1（§7）、接口值下标 I2（§7）、`print` / `println`（§1），对应速查行在 §11，briefing 第 11–12 条。
>
> **同步门禁**：附录 briefing 的每条编号断言都带 `§N`；`check-docs` 校验节号在规范里存在。
> briefing 是给编码助手的压缩事实，正文才是给人读的完整口径。

## 目录

- [1. Ct 是构建在 C 之上的语言，不是 C 超集](#1-ct-是构建在-c-之上的语言不是-c-超集)
- [2. 所有权：先问“谁负责释放”](#2-所有权先问谁负责释放)
- [3. 字符串：`String` 拥有，`Str` 借用](#3-字符串string-拥有str-借用)
- [4. 切片：`T[]` 替代“指针 + 长度”](#4-切片t-替代指针--长度)
- [5. 参数糖：`ref` / `out`](#5-参数糖ref--out)
- [6. 错误：`Result<T,E>` + `?` + `errdefer`](#6-错误result----errdefer)
- [7. 多形态：`enum` 负载 + `match`](#7-多形态enum-负载--match)
- [8. 遍历：`foreach` 的隐式绑定](#8-遍历foreach-的隐式绑定)
- [9. 堆与指针](#9-堆与指针)
- [10. 泄漏](#10-泄漏)
- [11. 首选 / 避免速查](#11-首选--避免速查)
- [附录 briefing](#附录-briefing)

## 1. Ct 是构建在 C 之上的语言，不是 C 超集

C 的表达式、语句与类型核心按原语法可用；**v1.0 起不再自称 C 超集**（[spec §1.2](language-spec.md)）。
四类常见偏离：

1. **`new` 是上下文关键字**：`int new;`、`r.new` 仍是标识符；只有 `new T { … }` 是构造（[§4.71](language-spec.md)）。
2. **`T a[]` 只在形参 / 字段 / 无初始化声明中弃用**：改 `T[]` 或 `T a[N]`；v0.x 警告，v1.0 起硬错（[§4.69](language-spec.md)）。
3. **字符串字面量的裸类型仍是 `char *`**：要 owning 写 `String s = "x";`，要借用写 `Str v = "x";`（[§4.70](language-spec.md)）。
4. **字符串输出优先 `print()` / `println()`**（LANG-52，数据通道、零 shim、零堆分配）：
   它们只写字节，`%` 与内嵌 `\0` 都是数据，不可信文本也安全。需要 C 格式化时显式用
   `printf(...)`（receiver 是格式串，不自动换行，`%n` 可写内存，只对常量格式串使用）；
   `write()` / `puts()` 是数据通道的别名（[§4.78](language-spec.md)）。只有把字符串交给 C 的
   `%s` / 形参时才用 `to_char_str(buf, cap)` 写入栈缓冲（不分配、不 `free`），`.data` 不保证 NUL 结尾（[§4.70](language-spec.md)）。

## 2. 所有权：先问“谁负责释放”

| 位置 | 规则 | 依据 |
| --- | --- | --- |
| 局部 / 参数 | `String` 自动 retain / release；`Box<T>` 走显式 `retain` / `release` | §4.70、D-016 |
| `String` / `Box` 字段 | 宿主 `use Drop` 且**无显式 `impl Drop`** → 编译器生成字段胶水；写显式 impl 则胶水消失，作者负责 | §4.70、D-016 |
| `Vec<T>` / `Map<K,V>` 值字段 | 宿主 `use Drop` 且无显式 `impl Drop` → 容器级联胶水（逐字段 `h != 0` 守卫，元素走 `__ct_elem_release`）；显式 impl 或非 `use Drop` 宿主需作者显式 `release()` | §4.56、§4.70 |
| 全局 | 没有作用域出口，显式 `release()` | §4.70 |
| ADT payload | owning payload 按 retain/release 浅共享：构造、拷贝、按值实参、`match` 绑定与 `return` 各取一份引用，作用域出口与最后一个值释放；裸 `Str` 不能作 payload（声明即硬错） | §4.73 |
| 引用环 | 作者责任；直接环有编译期告警，不是检测 | §4.72 |
| `*p` / `h->v` 覆写 | 保留旧值 → retain（或 move）新值 → 写入 → release 旧值；自赋值先 retain 右值；零值由类型 release 吸收；目标存储须已初始化（C 层契约） | §4.72、SH-144 |
| `use Drop` 宿主的 ADT 字段 | by-value ADT 字段按 ADT 自己的 `ct_<ADT>_release` 级联；显式 `impl Drop` 自负、无 `use Drop` 不生成胶水 | §4.56、SH-145 |
| 成员共享 | `return *p` / `return h->v`（非局部 owning place）按 retain 一份交给调用方；`return 局部` 是 move；局部容器在 `return` 构造 ADT 时按 move（D-056） | §4.72、D-056、SH-146 |

## 3. 字符串：`String` 拥有，`Str` 借用

**判据只有一条**：这份数据过了这行还要活着 → `String`；只看一眼 → `Str`。

- 字面量 / 空串是只读区 immortal；`String s = "x";` 直接绑定 immortal 块，`release()` 是 no-op。
- `Str` 是 `{ptr,len}` 视图：**不能作 struct 字段、`Map` 键或 ADT payload**（硬错）；
  `Vec<Str>`、`Option<Str>`、全局 `Str` 可编译，但存的是视图，owner 必须先于容器死亡（[§4.70](language-spec.md)）。
  非 immortal 来源存入这些位置在 v1.1 起报 warning（`ct check` 为 error）；immortal 字面量与
  参数 / 全局 / `self` 的视图不报（LANG-22）。ADT payload 只收 owning 类型（如 `String`），
  取视图用 `as_str()`。
- 要独立副本用 `s.to_string()`；`char *` 没有 `to_string`，先变 `String` / `Str`。
- `char *` 的方法（`length` / `len` / `to_int` / `starts_with`）来自内置层 `core::CharStr`，
  **零 import** 可用（LANG-33 / D-036）。std 0.20.0 仍带 `std::str::CharStr`，迁移期同名时
  core 胜出并打印一条 warning；std 0.21.0 删除包内单元。

## 4. 切片：`T[]` 替代“指针 + 长度”

- 传参写 `sum(int[] a)`，不要 `sum(int *a, int n)`；长度随指针走，子切片零拷贝。
- 位置白名单：参数 / 局部 / 返回；字段、全局、接口值、`Box<T>`、`Option`/`Result`、容器、
  数组元素、泛型实参、闭包捕获一律硬错（[§4.69](language-spec.md)）。
- `s[i]` 带边界 trap；`s.get(i)` 软访问返回 0 指针；`const T[]` 写元素硬错。

## 5. 参数糖：`ref` / `out`

- 需要写回调用方 → `out T`；读写 → `ref T`；不要裸出参指针。
- `out` 有定值分析；owning 实参（`String` / `Str` / `Box` / `Vec` / `Map`）必须先初始化（[§4.68](language-spec.md)）。
- `ref` / `out` **没有生命周期保证**：可以存起来或传给更长寿命位置，靠契约与直接 lint（[§4.68](language-spec.md) 逃逸契约，J-4b）。

## 6. 错误：`Result<T,E>` + `?` + `errdefer`

- 可失败操作用 `Result<T, E>` + 后缀 `?`；错误出口用 `return err:`；清理用 `errdefer`（[§4.62](language-spec.md)、[§4.58](language-spec.md)）。
- 不要“错误码 + `goto` 清理”；不要用 sentinel 值冒充错误。
- `?` 只在外层返回 `Result` 时可用；`?:` 与三目消歧按 §4.62。

## 7. 多形态：`enum` 负载 + `match`

- 成员带括号负载即 ADT；`match` 有语句和表达式两种形态，分支体要花括号，没有 fallthrough（[§4.73](language-spec.md)）。
- 必须覆盖全部变体，或最后写一个 `_`；全部覆盖后再写 `_` 只有 `--types` 检查
  （`ct check --types`）会提示“多余”，默认构建不报。
- **ADT payload 有 glue**：owning 句柄按 retain/release 浅共享；构造、拷贝、按值实参、
  `match` 绑定与 `return` 各取一份引用，作用域出口与最后一个值释放（LANG-29 S2 / B3）。
- 表达式形态的臂写 `=> expr` 或块内 `yield expr;`，产值臂类型必须一致；`yield` 只在臂块内有效（LANG-29 S4 / B5）。
- 计数按需增长：ADT / 变体 / 负载的固定上限已退役，从初始值倍增到 `CAP_LIMIT`=65536；泛型 ADT 自 `v1-PH-2` S6 起支持；字面量 / 嵌套 / 结构体 / or / 守卫模式自 S4–S5 起支持，守卫不计穷尽。样例见 `examples/67`–`69`。
- **常量键折叠（I1）**：非指针用户 struct 值上，`p["x"]` 在字段命中时编译期折成 `p.x`；字段与 `get` 并存是歧义硬错，未知字段只列字段候选。只折叠读形态，写形态仍走 `set`（[§4.79](language-spec.md)）。
- **接口值下标（I2）**：trait 的 `get` / `set` 方法标 `index` 后，接口值 `s[k]` / `s[k] = v` 复用已有的 get / set vtable 槽，零新增槽；具体类型仍只认固有 `impl`（[§4.80](language-spec.md)）。

## 8. 遍历：`foreach` 的隐式绑定

- 块内隐式绑定，**不是头列表**：正确写法 `foreach (v) { … i … item … }`；`{ i, item; }` 只是逗号表达式。
- 数组与 `Vec`：同时绑定 `item`（值拷贝）与只读 `i`；`i` 不回写容器。
- `Map`：**只绑定 `item`**，用 `item.key` / `item.value`；没有 `i`（[§4.49](language-spec.md)）。

## 9. 堆与指针

- 单对象堆分配用 `Box<T> p = new T { … };`：16 字节句柄 + 8 字节 `{refs,aux}` 头；
  `p.f` 自动解引用；`at()` 是借用视图，`release()` 后失效（[§4.71](language-spec.md)）。
- `new` 只接受具名、非泛型 struct；跨单元 `Box<T>` 仍有边界（单文件 / 单单元可用）。
- 指针**仍然合法**，但主要在 shim / MMIO / extern 与逃生层；应用代码先想 `Str` / 切片 / `Box`。

## 10. 泄漏

- 默认 `warning`；`ct.pkg` 写 `leaks = error` 才让 build / compile 失败（[§4.72](language-spec.md)）。
- `c-boundary = strict` 是另一条边界，与泄漏无关。
- 引用环仍泄漏；直接环有编译期告警，`--debug-leaks` 只报未配对计数，不叫环检测。

## 11. 首选 / 避免速查

| 场景 | 首选 | 避免 | 依据 |
| --- | --- | --- | --- |
| 字符串参数 | `Str` | `String`（除非要所有权） | §4.70 |
| 字符串字段 | `String` | `Str`（硬错） | §4.70 |
| 字符串输出 | `print` / `println`（常量格式串） | 把不可信文本或含 `%` 的数据当格式串（改用 `write()` / `puts()`） | §4.78 |
| 数组参数 | `T[]` | `T *a, int n`；`T a[]` 形参 | §4.69 |
| 出参 | `out T` | 裸 `T *out` | §4.68 |
| 多形态数据 | `enum` + `match` | `int kind` + `switch` | §4.73 |
| 单对象堆分配 | `Box<T>` + `new` | `own T*` + `malloc`（除非有转移语义） | §4.71 |
| 遍历 Map | `foreach` + `item.key` / `item.value` | 手写并行数组 | §4.49 |
| 错误处理 | `Result` + `?` + `errdefer` | 错误码 + `goto` | §4.62 |
| 读用户 struct 的字面量字段 | `p["x"]`（I1 编译期折成 `p.x`） | 手写 `get("x")` 或字符串映射表 | §4.79 |
| 接口值按键访问 | `s[k]` / `s[k] = v`（I2，trait 方法标 `index`） | 先转成具体类型再走固有下标 | §4.80 |

### 11.1 C 互操作写法（仅边界）

上表是 Ct 日常路径；只有接 C 时才回退到指针写法。**`char *` / `->` / `malloc` / `free`
不属于 Ct 日常写法**，只允许出现在 `.m.ct`、shim、`#ct-raw`、MMIO/extern 与 C 互操作用例：

| 场景 | C 互操作（仅边界） | Ct 日常 |
| --- | --- | --- |
| 字符串 | `char *s = strdup(...)` + `free` | `String s = "x";` / `Str` 借用 |
| 数组参数 | `int *a, int n` | `int[] a` |
| 出参 | `int *out` + 调用方约定 | `out int x` / `ref int x` |
| 单对象 | `malloc` + `->` + `free` | `Box<T>` + `new` + `.` |
| 多形态 | `enum kind` + `switch` | ADT + `match` |

同一件事的逐组代码对照见 [guide §1.1](guide-for-c-programmers.md#11-同样的东西用-ct-写c-对照)；
C 侧代码只用于说明互操作边界，不应当作 Ct 样例复制。

## 附录 briefing

```text
你是 Ct 语言（source-to-source 编译到 C）的编码助手。Ct 的约定：

1. Ct 是构建在 C 之上的语言；C 的表达式、语句与类型核心按原语法可用。v1.0 起不再自称 C 超集；四类偏离：new 是上下文关键字（int new; 仍合法）、T a[] 只在形参/字段/无初始化声明中弃用、字符串字面量裸类型仍是 char *、String/Str 传给 printf 需 to_char_str(buf, cap)。§1.2
2. 所有权分层：局部/参数自动 retain/release（String）；String/Box/Vec/Map 字段在宿主 use Drop 且无显式 impl 时有自动胶水（容器级联到元素）；显式 impl 的容器字段、全局需作者处理；ADT 的 owning payload 按 retain/release 浅共享，构造、拷贝、按值实参、return 与 match 绑定各 retain，作用域出口与最后一个值释放；引用环仍泄漏。§4.56 §4.70 §4.72 §4.73
3. Str 是借用视图：不能作 struct 字段、Map 键或 ADT payload；Vec<Str>/Option<Str>/全局可编译但存的是视图；ADT payload 只收 owning 类型（裸 Str 声明即硬错）；字面量常量表安全，非 immortal 来源有风险。§4.70 §4.73
4. String 用字面量直接初始化；char * 方法来自内置层 core::CharStr，零 import 可用（LANG-33 / D-036）。§4.81
5. 数组传参用 T[]，不要 int *a, int n；T a[] 形参/字段已弃用。§4.69
6. 可失败操作用 Result<T,E> + ? + errdefer，不要错误码 + goto。§4.62 §4.58
7. 多形态数据用 enum + match（穷尽），不要 int kind + switch；ADT payload 由 retain/release 浅共享，作用域出口自动释放。§4.73
8. 遍历用 foreach(item)；数组/Vec 有块内只读 i，Map 只给 item.key / item.value（没有 i）。§4.49
9. 堆单对象用 Box<T> = new T { ... }；指针主要在 shim/硬件/逃生层，但合法。§4.71
10. 泄漏默认 warning；ct.pkg 的 leaks=error 才升级；动态派发的一行链自 SH-110 起可用（方法结果可物化时逐跳传递），静态宿主链同样可用。§4.72
11. 常量键折叠（I1）：非指针用户 struct 值 + 字面量键，p["x"] 编译期折成 p.x；字段与 get 并存是歧义，写形态不折叠。§4.79
12. 接口值下标（I2）：trait 的 get / set 标 index 后，接口值 s[k] / s[k] = v 复用既有槽；具体类型仍只认固有 impl。§4.80
```
