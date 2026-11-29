# LANG-35 · 三种字符串类型的 `print()` / `println()` 统一为变参透传

| 项 | 值 |
| --- | --- |
| 模块 | lib/core（`Str` / `String` / `CharStr`） |
| 定性 | 能力增量（打印签名统一）+ 行为对齐 |
| 严重度 | **High**（决定 C 风格格式化能否写；影响三个核心类型的打印契约） |
| 锚点 | 2026-11-29（所有者两次更正后的最终口径） |
| 依据 | 所有者 2026-11-29：`String` / `Str` / `CharStr` **都要有** `print()` / `println()`，**行为完全一致**，**同样都是可变参数**，是**系统 IO 默认 print 的透传** |
| 状态 | open |
| 负责人 | DEV（实施）；REVIEW（复核）；REQ（验收） |
| 交付窗口 | **v1.2.0（tag 前）**——所有者 2026-11-29 明确纳入本窗口 |

## 1 最终口径（所有者原话，不得改写）

1. `String`、`Str`、`CharStr` 三者的 `print()` / `println()` **全部存在**；
2. 三者签名**都是可变参数**：`void print(...)` / `void println(...)`；
3. 三者**行为完全一致**：同一格式串 + 同一组实参 → 输出逐字节相同；
4. 实现是**系统 IO 默认 print 的透传**：不在三种类型里各写一套输出逻辑，统一落到
   `vfprintf(stdout, …)` / `vprintf(…)`，`printf` 语义原样透传；
5. 实参数量与类型的检查责任在调用方（与 `V` 的变参段一致，只保留一条 warn）。

## 2 现状（实测，2026-11-29）

| 类型 | 声明 | 实参 | 结果 |
| --- | --- | --- | --- |
| `CharStr`（`char *`） | `lib/core/CharStr.m.ct:56-57` `void print(); void println();` | 零参 | `"…%s…".println("Tom", 31)` → `arity mismatch: 'println' takes 0 argument(s), 3 given` |
| `Str` | `lib/core/Str.h.ct:140/146` `pub void print() / println()` | 零参 | 同上 |
| `String` | `lib/core/String.h.ct:131/136` 同上 | 零参 | 同上 |

即：三种类型**都不接受额外实参**，`%s` / `%d` 写法全部不可用。

## 3 实施要求

### S1 · 统一底层（一份实现）

在 `lib/core/Str.shim.h` 增加**唯一一个**输出内核，三者都走它：

```c
static inline void ct_str_emit(const char *fmt, int n, va_list ap, int newline);
```

- `fmt` / `n` 是**格式串**（长度前缀类型直接给指针 + 长度；`char *` 走 `strlen`）；
- 内部先构造以 `\0` 终止的格式串视图（长度前缀类型需要，`char *` 不需要），再 `vfprintf(stdout, fmt, ap)`；
- `newline` 只决定是否追加 `'\n'`；**缓冲、`stdout`、错误处理只有这一处**。

**硬规则（所有者 2026-11-29）**：三类型行为完全一致，因此**底层只有这一套实现**。

- 允许存在 `ct_str_vprint` / `ct_str_vprintln` 这样的**薄转发**（函数体 ≤ 1 行，只调 `ct_str_emit`），也可以不要；
- **禁止**为某个类型另起实现：不得有 `*_cstr_*`、`*_str_*`、`*_string_*` 之类的分类型写函数；
- **删除**旧的四个 plain 变体 `ct_str_print` / `ct_str_println` / `ct_str_print_cstr` / `ct_str_println_cstr`，
  不保留兼容壳（它们就是"第二套实现"）；
- 三个类型的 Ct 方法体里**不得出现任何直接写 stdout 的调用**，只能转进 `ct_str_emit`。

### S2 · 三个类型改为变参

| 类型 | 改法 |
| --- | --- |
| `CharStr` | `void print(...)` / `void println(...)`；recipe 原样转发到 `ct_str_emit`（`strlen` 取长度，`newline` 取 0/1） |
| `Str` | `pub void print(...)` / `pub void println(...)`；方法体内 `va_start(ap, self)`，转 `ct_str_emit(self.ptr, self.len, ap, 0/1)` |
| `String` | 同上，转发到 `self.as_str()` 的 `ptr` / `len` |

- 零实参调用必须仍然输出自身（等价 `printf("%s\n", self)`）；
- 不得新增 vtable 槽，不得改 `Str` / `String` 的布局或 `ct_str_*` 既有签名。

### S3 · 一致性与错误面

- 三个类型对同一输入逐字节相同：`%s`、`%d`、`%ld`、`%%`、零实参、含 UTF-8 的串；
- 字符串里的 `%` 会被解释：`"100%".println()` 需写 `"100%%".println()`，三者一致，**必须写进文档**；
- 长度前缀类型含 `\0` 时，作为格式串在 `\0` 处截断（与 `char *` 一致）——这是"行为完全一致"的必然结果，文档要写明。

### S4 · 测试与文档

- 夹具：三类型 × {零参, `%s`, `%d`, `%%`, 多个混合}，逐行比对输出；再加一条"三者输出相同"的对照断言；
- `docs/language-spec.md`：`print` / `println` 章节改写为变参 + 透传语义；`CharStr` 章节同步；
- `docs/glossary.md` 视需要加「格式透传」条目；`docs/tutorial.md` 给一段 C 风格示例；
- `stable-subset.md` 记录该契约；`docs/diagnostics/codes.md` 若新增诊断码需同批登记。

## 4 不做

- 不改 `print` / `println` 以外的方法；
- 不在三种类型里各写一套输出/缓冲逻辑；
- 不做编译期格式串类型检查（这是 C 透传语义的一部分，检查责任在调用方）；
- 不新增 ABI、不改命名契约、不改 `Str` / `String` 的既有布局。

## 5 判据

| # | 判据 |
| --- | --- |
| J1 | `"Hello %s, I am %s, and %d years old".println("Tom", "Jason", 31);` 在 `char *` 上编译并输出 `Hello Tom, I am Jason, and 31 years old` |
| J2 | 同样的格式串与实参，`Str` / `String` 变量调用输出**逐字节相同** |
| J3 | 零实参 `"abc".println()` 三类型均输出 `abc` + 换行 |
| J4 | `"100%%".println()` 输出 `100%`；`"100%".println()` 的行为与 C `printf` 一致（文档写明需转义） |
| J5 | 变参段不检查，只保留一条 warn（每方法一次） |
| J6 | **单一实现**：`grep -c 'vfprintf' lib/core/Str.shim.h` == 1；`grep -nE 'ct_str_print(_cstr)?\b\|ct_str_println(_cstr)?\b' lib/core/*.h.ct lib/core/*.m.ct` 为 0（旧 plain 变体已删）；三类型方法体内无直接 `fwrite`/`fputs`/`putchar`/`printf` 调用 |
| J7 | `check-goldens-ast`（`CT_C_BOUNDARY=allow`）25/25、`check-ast` fixpoint 两轮、`check-seed` 两轮、`check-warnings` 0、`check-docs` + `--selftest` |

## 6 关联

- 前置：[LANG-33](lang-33-charstr-into-core.md)（`CharStr` 已在 `lib/core`，零 import 可用）；
- 前置：[LANG-32](lang-32-variadic-methods-and-print-template.md)（方法变参 `V` 已 `verified`，`self` 可作 `va_start` 锚点）；
- ADR：[`D-035`](../../docs/decisions/D-035.md)、[`D-036`](../../docs/decisions/D-036.md)；
- 收口表：C16 / 队列 Q-23（v1.2.0 tag 前）。
