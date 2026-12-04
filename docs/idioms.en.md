# Ct idiom priorities (idioms)

> English · [中文](idioms.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Positioning**: how to choose and what to prefer, not a syntax manual. Grammar and
> semantics are governed by [language-spec](language-spec.en.md); the migration mental
> model for C programmers is in [guide-for-c-programmers](guide-for-c-programmers.en.md).
>
> **Applies to**: the current mainline **ct-ast** (for the actual version run `ct -v`).
>
> **v1.2 new-feature entry points**: constant-key folding I1 (§7), interface subscript I2
> (§7), `print` / `println` (§1); the quick-reference rows are §11 and briefing items 11–12.
>
> **Sync gate**: every numbered claim in the briefing appendix carries a `§N`; `check-docs`
> checks that the section number exists in the specification. The briefing is the compressed
> fact set for coding assistants; the body is the complete version for human readers.

## Contents

- [1. Ct is built on top of C, not a C superset](#1-ct-is-built-on-top-of-c-not-a-c-superset)
- [2. Ownership: first ask "who frees it"](#2-ownership-first-ask-who-frees-it)
- [3. Strings: `String` owns, `Str` borrows](#3-strings-string-owns-str-borrows)
- [4. Slices: `T[]` instead of "pointer + length"](#4-slices-t-instead-of-pointer--length)
- [5. Parameter sugar: `ref` / `out`](#5-parameter-sugar-ref--out)
- [6. Errors: `Result<T,E>` + `?` + `errdefer`](#6-errors-result----errdefer)
- [7. Polymorphic data: `enum` payload + `match`](#7-polymorphic-data-enum-payload--match)
- [8. Iteration: the implicit bindings of `foreach`](#8-iteration-the-implicit-bindings-of-foreach)
- [9. Heap and pointers](#9-heap-and-pointers)
- [10. Leaks](#10-leaks)
- [11. Prefer / avoid quick reference](#11-prefer--avoid-quick-reference)
- [Appendix: briefing](#appendix-briefing)

## 1. Ct is built on top of C, not a C superset

C's expressions, statements and type core work as written; **since v1.0 the language no longer
calls itself a C superset** ([spec §1.2](language-spec.en.md)). Four deviations show up most
often:

1. **`new` is a context keyword**: `int new;` and `r.new` are still identifiers; only
   `new T { … }` is a construction ([§4.71](language-spec.en.md)).
2. **`T a[]` is deprecated only in parameters / fields / uninitialised declarations**: write
   `T[]` or `T a[N]`; a warning in v0.x, a hard error since v1.0 ([§4.69](language-spec.en.md)).
3. **The bare type of a string literal is still `char *`**: for owning write `String s = "x";`,
   for borrowing write `Str v = "x";` ([§4.70](language-spec.en.md)).
4. **String output prefers `print()` / `println()`** (LANG-52 data channel, zero shim,
   zero allocation): they write bytes, so `%` and an embedded `\0` are data and
   untrusted text is safe. Use `printf(...)` explicitly for C formatting (the receiver
   is the format string; no automatic newline). `write()` / `puts()` are data aliases.
   Use `cstr()` only when handing a string to C's `%s` / a parameter — it allocates,
   the caller owns the `free`, and `.data` is not guaranteed to be NUL-terminated
   ([§4.70](language-spec.en.md)).

## 2. Ownership: first ask "who frees it"

| Position | Rule | Basis |
| --- | --- | --- |
| Local / parameter | `String` retains / releases automatically; `Box<T>` uses explicit `retain` / `release` | §4.70, D-016 |
| `String` / `Box` field | Host has `use Drop` and **no explicit `impl Drop`** → the compiler generates field glue; write an explicit impl and the glue disappears, leaving the author responsible | §4.70, D-016 |
| `Vec<T>` / `Map<K,V>` value field | Host has `use Drop` and no explicit `impl Drop` → container cascade glue (per-field `h != 0` guard, elements go through `__ct_elem_release`); an explicit impl, or a host without `use Drop`, needs an explicit `release()` from the author | §4.56, §4.70 |
| Global | No scope exit, so an explicit `release()` | §4.70 |
| ADT payload | This round generates no drop glue; move semantics release exactly once | §4.73 |
| Reference cycle | The author's responsibility; a direct cycle gets a compile-time warning, not detection | §4.72 |

## 3. Strings: `String` owns, `Str` borrows

**There is only one rule**: does this data still need to be alive after this line → `String`;
just looking at it → `Str`.

- Literals / the empty string are immortal read-only data; `String s = "x";` binds the immortal
  block directly and `release()` is a no-op.
- `Str` is a `{ptr,len}` view: it **cannot be a struct field or a `Map` key** (hard error);
  `Vec<Str>`, `Option<Str>`, ADT payloads and global `Str` compile, but they store a view, so
  the owner must die before the container ([§4.70](language-spec.en.md)).
  Storing a non-immortal source in those positions warns from v1.1 on (`ct check` makes it an
  error); immortal literals and views of parameters / globals / `self` do not warn (LANG-22).
- For an independent copy use `s.to_string()`; `char *` has no `to_string`, convert it to
  `String` / `Str` first.
- `char *` methods (`length` / `to_int` / `starts_with`) come from a std package mapping, so
  you must `import std::str::CharStr;` (since std 0.20.0; 0.19.0 and earlier called it
  `std::str::String`, and the old name is deleted).

## 4. Slices: `T[]` instead of "pointer + length"

- Write `sum(int[] a)` for a parameter, not `sum(int *a, int n)`; the length travels with the
  pointer and a sub-slice is zero-copy.
- Position whitelist: parameter / local / return; fields, globals, interface values, `Box<T>`,
  `Option`/`Result`, containers, array elements, generic arguments and closure captures are all
  hard errors ([§4.69](language-spec.en.md)).
- `s[i]` traps on out-of-bounds; `s.get(i)` is a soft access returning a null pointer; writing
  an element of `const T[]` is a hard error.

## 5. Parameter sugar: `ref` / `out`

- Need to write back to the caller → `out T`; need read-write → `ref T`; no bare out-parameter
  pointers.
- `out` has definite-assignment analysis; owning arguments (`String` / `Box` / `Vec` / `Map`)
  must be initialised first ([§4.68](language-spec.en.md)).
- `ref` / `out` **carry no lifetime guarantee**: the reference may be stored or passed to a
  longer-lived position, relying on the contract and a direct lint ([§4.68](language-spec.en.md)
  escape contract, J-4b).

## 6. Errors: `Result<T,E>` + `?` + `errdefer`

- A fallible operation uses `Result<T, E>` plus the postfix `?`; the error exit uses
  `return err:`; cleanup uses `errdefer` ([§4.62](language-spec.en.md), [§4.58](language-spec.en.md)).
- Do not use "error code + `goto` cleanup"; do not fake errors with sentinel values.
- `?` is only available when the enclosing function returns a `Result`; `?:` and the
  ternary disambiguation follow §4.62.

## 7. Polymorphic data: `enum` payload + `match`

- A member with a parenthesised payload makes the `enum` an ADT; `match` has statement and
  expression forms, branch bodies need braces, and there is no fallthrough
  ([§4.73](language-spec.en.md)).
- You must cover every variant, or write a final `_`; a `_` after full coverage is reported as
  "redundant".
- **ADT payloads have glue**: owning handles are shallow-shared by compiler-generated
  retain/release; construction, copy, by-value argument and `match` binding each take one
  reference, released once at scope exit (LANG-29 S2 / B3).
- An expression-form arm writes `=> expr` or `yield expr;` inside a block, and the value arms
  must share one type; `yield` is valid only inside an arm block (LANG-29 S4 / B5).
- Counts grow on demand: the fixed caps on ADT / variants / payloads are retired, doubling from
  the initial value up to `CAP_LIMIT`=65536; generic ADTs are supported from `v1-PH-2` S6 on;
  literal / nested / struct / or / guard patterns are supported from S4–S5 on, and guards do
  not count towards exhaustiveness. Samples are `examples/67`–`69`.
- **Constant-key folding (I1)**: on a non-pointer user-struct value, `p["x"]` folds to `p.x` at
  compile time when the key names a field; a field and a `get` living side by side is an
  ambiguity hard error, and an unknown field lists only field candidates. Only the read form
  folds; the write form still goes through `set` ([§4.79](language-spec.en.md)).
- **Interface subscript (I2)**: after a trait's `get` / `set` methods are marked `index`, the
  interface value's `s[k]` / `s[k] = v` reuses the existing get / set vtable slots, adding
  none; concrete types still only accept inherent `impl` ([§4.80](language-spec.en.md)).

## 8. Iteration: the implicit bindings of `foreach`

- Bound implicitly inside the block, **not a header list**: the correct form is
  `foreach (v) { … i … item … }`; `{ i, item; }` is just a comma expression.
- Arrays and `Vec`: both `item` (a value copy) and the read-only `i` are bound; `i` never
  writes back to the container.
- `Map`: **only `item` is bound**, accessed as `item.key` / `item.value`; there is no `i`
  ([§4.49](language-spec.en.md)).

## 9. Heap and pointers

- A single heap object uses `Box<T> p = new T { … };`: a 16-byte handle plus an 8-byte
  `{refs,aux}` header; `p.f` dereferences automatically; `at()` is a borrow view that dies
  with `release()` ([§4.71](language-spec.en.md)).
- `new` only accepts named, non-generic structs; cross-unit `Box<T>` still has boundaries
  (usable within a single file / single unit).
- Pointers are **still legal**, but mainly in shims / MMIO / extern and the escape layer;
  application code should reach for `Str` / slices / `Box` first.

## 10. Leaks

- `warning` by default; only `leaks = error` in `ct.pkg` makes build / compile fail
  ([§4.72](language-spec.en.md)).
- `c-boundary = strict` is a different boundary and has nothing to do with leaks.
- Reference cycles still leak; direct cycles get a compile-time warning, and `--debug-leaks`
  reports only unpaired counts — it is not cycle detection.

## 11. Prefer / avoid quick reference

| Scenario | Prefer | Avoid | Basis |
| --- | --- | --- | --- |
| String parameter | `Str` | `String` (unless ownership is needed) | §4.70 |
| String field | `String` | `Str` (hard error) | §4.70 |
| Array parameter | `T[]` | `T *a, int n`; `T a[]` parameter | §4.69 |
| Out parameter | `out T` | a bare `T *out` | §4.68 |
| Polymorphic data | `enum` + `match` | `int kind` + `switch` | §4.73 |
| Single heap object | `Box<T>` + `new` | `own T*` + `malloc` (unless there is transfer semantics) | §4.71 |
| Iterating a Map | `foreach` + `item.key` / `item.value` | hand-written parallel arrays | §4.49 |
| Error handling | `Result` + `?` + `errdefer` | error code + `goto` | §4.62 |
| Reading a literal field of a user struct | `p["x"]` (I1 folds it to `p.x` at compile time) | hand-written `get("x")` or a string map table | §4.79 |
| Keyed access on an interface value | `s[k]` / `s[k] = v` (I2, the trait method is marked `index`) | converting to the concrete type and using its inherent subscript | §4.80 |

### 11.1 C interop spellings (boundary only)

The table above is the everyday Ct path; fall back to pointer spellings only when touching C.
**`char *` / `->` / `malloc` / `free` are not everyday Ct spellings**; they are allowed only in
`.m.ct`, shims, `#ct-raw`, MMIO/extern and C interop cases:

| Scenario | C interop (boundary only) | Everyday Ct |
| --- | --- | --- |
| Strings | `char *s = strdup(...)` + `free` | `String s = "x";` / a `Str` borrow |
| Array parameter | `int *a, int n` | `int[] a` |
| Out parameter | `int *out` + a caller-side convention | `out int x` / `ref int x` |
| Single object | `malloc` + `->` + `free` | `Box<T>` + `new` + `.` |
| Polymorphic data | `enum kind` + `switch` | ADT + `match` |

For the side-by-side code comparison of each group see
[guide §1.1](guide-for-c-programmers.en.md#11-the-same-thing-written-in-ct-c-comparison); the C
side only illustrates the interop boundary and should not be copied as Ct samples.

## Appendix: briefing

```text
你是 CT 语言（source-to-source 编译到 C）的编码助手。CT 的约定：

1. CT 是构建在 C 之上的语言；C 的表达式、语句与类型核心按原语法可用。v1.0 起不再自称 C 超集；四类偏离：new 是上下文关键字（int new; 仍合法）、T a[] 只在形参/字段/无初始化声明中弃用、字符串字面量裸类型仍是 char *、String/Str 传给 printf 需 cstr()。§1.2
2. 所有权分层：局部/参数自动 retain/release（String）；String/Box/Vec/Map 字段在宿主 use Drop 且无显式 impl 时有自动胶水（容器级联到元素）；显式 impl 的容器字段、全局、ADT payload 需作者处理；引用环仍泄漏。§4.56 §4.70 §4.72
3. Str 是借用视图：不能作 struct 字段或 Map 键；Vec<Str>/Option<Str>/ADT 负载/全局可编译但存的是视图；字面量常量表安全，非 immortal 来源有风险。§4.70
4. String 用字面量直接初始化；char * 方法需 import std::str::CharStr（std 0.20.0 起；0.19.0 及以前叫 std::str::String）。§5.1
5. 数组传参用 T[]，不要 int *a, int n；T a[] 形参/字段已弃用。§4.69
6. 可失败操作用 Result<T,E> + ? + errdefer，不要错误码 + goto。§4.62 §4.58
7. 多形态数据用 enum + match（穷尽），不要 int kind + switch；ADT payload 由 retain/release 浅共享，作用域出口自动释放。§4.73
8. 遍历用 foreach(item)；数组/Vec 有块内只读 i，Map 只给 item.key / item.value（没有 i）。§4.49
9. 堆单对象用 Box<T> = new T { ... }；指针主要在 shim/硬件/逃生层，但合法。§4.71
10. 泄漏默认 warning；ct.pkg 的 leaks=error 才升级；动态派发的一行链当前被拒（SH-110 修复中），静态宿主链可用。§4.72
11. 常量键折叠（I1）：非指针用户 struct 值 + 字面量键，p["x"] 编译期折成 p.x；字段与 get 并存是歧义，写形态不折叠。§4.79
12. 接口值下标（I2）：trait 的 get / set 标 index 后，接口值 s[k] / s[k] = v 复用既有槽；具体类型仍只认固有 impl。§4.80
```
