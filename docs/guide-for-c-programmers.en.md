# A Ct Memory Guide for C Programmers

> English · [中文](guide-for-c-programmers.md)

> Chinese is normative. This English mirror is informative only; where the two differ,
> the Chinese text wins.
>
> **Applies to**: the current mainline **ct-ast** (version via `ct -v`).
>
> **Verified baseline: v1.2.0** (v0-PH-78 `ref`/`out`, v0-PH-79 slices, v0-PH-80
> String/Str, v0-PH-81 `Box`/`new`, v0-PH-84 ADT/`match` have all landed; for the
> v1.2 I1 / I2 / `println` features see the "v1.2 new-feature entry points" above;
> after SH-116, `Box<T>` works in a single-file `ct build`). Where older versions
> behaved differently, [language-spec](language-spec.en.md) is authoritative.
>
> **Reader assumptions**: you know C's `malloc`/`free`, pointers and array decay. No
> background in any other language is required.
>
> **The thesis in one sentence**: Ct turns the things you managed by discipline into
> things managed by types; pointers go from an everyday tool to an escape hatch.
>
> **[memory-guide](memory-guide.en.md) vs this document**: this document covers the
> mental model of the new v0.88 handle layer (`String` / `Str` / `Box<T>` / `Vec<T>` /
> `Map<K,V>` / ADT); memory-guide covers the pointer layer (`own` / `borrow` / `Drop`,
> the escape layer and the old model). New code should pick its types from this
> document first; only when you drop to the escape layer do you need memory-guide.
>
> **v1.3 new-feature entry points**: `Str` / `String` / `char *` `print()` / `println()` are
> the data channel ([§4.78](language-spec.en.md): zero shim, zero allocation, `%` and an
> embedded `\0` are data); `printf(...)` is the explicit format channel (no automatic
> newline). Constant-key folding `p["x"]` → `p.x` (I1,
> [§4.79](language-spec.en.md)), and interface subscript `s[k]` / `s[k] = v`
> (I2, [§4.80](language-spec.en.md)). None of these changes this document's C-first
> positioning: for new code still read [idioms](idioms.en.md) and
> [tutorial](tutorial.en.md) first, and use this document's pointer framing only when you
> reach the C boundary.

---

## Contents

- [1. Mental model: where your C habits went](#1-mental-model-where-your-c-habits-went)
- [2. The world after pointers leave: three layers](#2-the-world-after-pointers-leave-three-layers)
- [3. String / Str in depth: the most important section](#3-string--str-in-depth-the-most-important-section)
- [4. ADT and match (new in v0.84): C's tagged union, but you still close the ownership](#4-adt-and-match-new-in-v084-cs-tagged-union-but-you-still-close-the-ownership)
- [5. Optimisation guide: where performance comes from](#5-optimisation-guide-where-performance-comes-from)
- [6. Feature-by-feature pointer cheat sheet](#6-feature-by-feature-pointer-cheat-sheet)
- [7. Honest residual-risk list (what Ct does not stop)](#7-honest-residual-risk-list-what-ct-does-not-stop)
- [8. Mnemonics (print and stick beside the monitor)](#8-mnemonics-print-and-stick-beside-the-monitor)
- [9. One-page summary](#9-one-page-summary)
- [10. C interop: the shim contract and the semantics matrix](#10-c-interop-the-shim-contract-and-the-semantics-matrix)

## 1. Mental model: where your C habits went

| What you hand-write in C | Its counterpart in Ct | What you stop doing |
| --- | --- | --- |
| `T *p = malloc(...)` plus a repo-wide note of "who frees this" | `Box<T> p = new T { ... }` | pairing `malloc`/`free`, and `sizeof`; **not** reference cycles or unpaired-handle leaks |
| `char *s = strdup(...)` plus `strlen` calls everywhere | `String s = "x";` | length bookkeeping, the NUL convention, deep-copy conventions (at the cost of retain/release) |
| Passing an array as `int *a, int n` | An `int[] a` slice | pointer/length mismatch and unchecked out-of-bounds access |
| `int f(..., int *out)` where the caller guesses whether it is written back | `out int x` / `ref int x` | intent left in comments, forgetting to initialise |
| `void (*cb)(void *env, ...)` plus manual env plumbing | The closure `(…) => expr` | declaration noise and env packaging |
| `enum tag` + `union` + `switch` | `enum` payloads + `match` (landed in v0.84) | hand-written tags, missed branches, fallthrough |
| `q = p; free(p); q[0]=1` (dangling alias) | The range the handle protocol blocks is in §7 | — (what remains is in §7, the honest list) |

**The key insight: none of these rows is merely "syntax sugar" — the ownership semantics
under the sugar are enforced by the compiler.**

### 1.1 The same thing written in Ct (C comparison)

In each pair below the left side is the **C interop / comparison spelling**, not the style
this document recommends; the right side is the everyday Ct spelling of the same thing.
Runnable samples: [examples/50_ref_out](../examples/50_ref_out/prog.ct),
[51_slice](../examples/51_slice/prog.ct), [52_box_new](../examples/52_box_new/prog.ct),
[53_match_adt](../examples/53_match_adt/prog.ct) and
[66_functor](../examples/66_functor/prog.ct).

**Strings: who owns**

```c
/* C 对照：调用方分配，调用方释放 */
char *greet(const char *name)
{
    char *r = malloc(strlen("hello, ") + strlen(name) + 1);
    strcpy(r, "hello, ");
    strcat(r, name);
    return r;
}
```

```ct
String greet(Str name)
{
    Str prefix = "hello, ";
    return prefix.concat(name);
}
```

**Arrays: the length travels with the pointer**

```c
/* C 对照：长度另传，指针与长度靠调用方约定 */
int sum(const int *a, int n)
{
    int total = 0;
    for (int i = 0; i < n; i++) total += a[i];
    return total;
}
```

```ct
int sum(int[] a)
{
    int total = 0;
    for (int i = 0; i < a.len; i++) total = total + a[i];
    return total;
}
```

**Out parameters: intent lives in the signature**

```c
/* C 对照：裸出参指针，调用方猜是否写回 */
void inc(int *x)
{
    (*x) = (*x) + 1;
}
```

```ct
void inc(ref int x)
{
    x = x + 1;
}
```

**Single-object heap allocation: a handle instead of a bare pointer**

```c
/* C 对照：malloc + free 配对 */
struct Point *p = malloc(sizeof *p);
p->x = 3;
p->y = 4;
/* ... */
free(p);
```

```ct
Box<Point> p = new Point { 3, 4 };
p.x = 3;
p.y = 4;
p.release();
```

**Multiple shapes: `match` instead of `kind + switch`**

```c
/* C 对照：手写 kind 判别 + switch */
enum Kind { KIND_TEXT, KIND_EMPTY };
struct Msg { enum Kind kind; char *text; };

switch (m.kind) {
case KIND_TEXT:  puts(m.text); break;
case KIND_EMPTY: puts("empty"); break;
}
```

```ct
enum Msg {
    Text(String body),
    Empty(),
}

match (m) {
    Msg.Text(body) => {
        body.puts();             /* data outlet: % literal, embedded \0 not truncated */
        body.release();
    }
    Msg.Empty() => {
        printf("empty\n");
    }
}
```

`char *` / `malloc` / `->` still appear on the C side because that side shows the C interop
boundary; the Ct side does not require them. The existing C pointer section is kept for
comparison; the equivalent Ct style is this section plus §3–§7.

## 2. The world after pointers leave: three layers

```text
┌─ 日常层（默认，无指针）──────────────────────────┐
│  值：struct、int、数组 T a[N]                      │
│  借用视图：Str、切片 T[]（{ptr,len}，无 Drop）      │
│  拥有句柄：String、Box<T>、Vec<T>、Map（引用计数）  │
│  参数糖：ref / out                                  │
├─ 逃生层（合法，不鼓励）──────────────────────────┤
│  指针、own、malloc/free、defer/errdefer             │
│  适用：FFI 内部、MMIO、自定义分配器、未句柄化的资源  │
├─ 圈禁边界（v0-PH-65 strict）────────────────────────┤
│  禁的是：#include / #ct-raw / extern / 函数式宏     │
│  不是禁指针——指针在任何 .ct 里都合法                │
└──────────────────────────────────────────────────┘
```

The escape layer exists on purpose: **Ct does not ban pointers, it gives you better
defaults; but it does ban certain ownership shapes** (writing to an immutable `String`,
using `Str` as a struct field, `Map<Str,V>` and similar are hard errors). This is where
`goto` ended up: still in the language, documented at the margins, and most people never
think to use it.

Also keep the two ways "standard capabilities" get loaded apart: the `lib/core` built-in
layer (`Vec` / `Map` / `Option` / `Result` / `String` / `Str` / `Box` / `CharStr`) is
**pre-resolved automatically** by the compiler; methods on `char *` such as `length()` /
`to_int()` / `starts_with()` come from the built-in host mapping `core::CharStr` (a `map
trait` bound to `char *`) and need **no import** (LANG-33 / D-036). The external std 0.20.0
still carries `std::str::CharStr`; on a name clash core wins and prints a warning, and std
0.21.0 removes the package unit. This build does not resolve the external std; even when it
is installed explicitly, the `char *` methods are core's.

## 3. String / Str in depth: the most important section

### 3.1 One rule governs everything

> **"Does this data need to stay alive past this line of code?"**
> No → `Str` (a borrow, zero cost)　Yes → `String` (ownership, pay reference counting)

### 3.2 The essential difference (forget "heap vs stack", remember "who frees")

| | `String` | `Str` |
| --- | --- | --- |
| Role | The owner of the data | A visitor of the data (a slip of paper with an address) |
| Where the data lives | Literals / the empty string are immortal read-only blocks; the rest are own heap blocks | Decided by the source: literal area / some `String`'s heap / a stack array — anywhere |
| Copying | retain/release (costs); automatic for locals / parameters / field assignments, not for globals | Copies two fields `{ptr,len}` (zero cost) |
| Freeing | Automatic Drop when the reference count hits zero (locals / parameters); **fields follow the layering below; globals need an explicit `release()`** | **There is no freeing** — not one byte of it is yours |
| Storing in fields / containers | A `String` field is legal; freeing follows the layering below; container elements are legal | A struct field or a `Map` key is a **hard error**; `Vec<Str>`, `Option<Str>` and ADT payloads **compile**, but they store a borrow view |
| Dangling risk | Single-threaded owning handles do not dangle; a refcount shared across threads is non-atomic, so you must synchronise it yourself | Yes (if the underlying storage dies it points blindly) — **returning a local view / a view from a temporary receiver warns** (since v0.88.2, see §3.4 and §7); **storing a non-immortal view in a container / ADT / global also warns** (v1.1, LANG-22) |

Two things are easy to misread:

- **`String` does not mean "the data always lives on the heap"**: `String s = "x"` binds an
  immortal block in the read-only area, and `release` returns immediately; field-assignment
  retain and field release follow the layering below.
- **`Str` is not "banned by every container"**: a `Map<Str,V>` key is a hard error and `Str`
  cannot be a struct field either; but `Vec<Str>`, `Option<Str>` and ADT payloads all
  compile. Compiling is not the same as safe — the container stores a view, and the owner
  must die after the container.

**Field release layering (measured on v0.88)**:

- `String` / `Box<T>` fields: when the host struct `use Drop` and has **no explicit
  `impl Drop`**, the compiler generates field glue (`String_Drop_drop` / `Box_*_Drop_drop`);
  once you write an explicit `impl Drop`, the glue is no longer generated and the author
  frees the field.
- `Vec<T>` / `Map<K,V>` value fields: likewise they enter the glue when the host `use Drop`
  and has **no explicit `impl Drop`**, generating
  `if (_self->f.h != 0) (void)<Inst>_release(&_self->f);`, with elements cascading through
  the container protocol `__ct_elem_release` (an empty handle does not abort); after an
  explicit `impl Drop`, the author still calls `release()` explicitly.
- Globals: there is no scope exit, so `release()` must be explicit.
- ADT payload: this round generates no Drop glue (a v0-PH-84 simplification; may change in
  v1.1).
- Reference cycles: still leak.

Constant tables are the safe exception: immortal literals (usually first bound to a local
`Str`, then placed in a `Vec<Str>`) involve no owner at all. Only non-immortal sources (such
as `v.push(local_string.as_str())`) carry dangling risk; since v1.1 such sources report
`warning: storing a non-immortal 'Str' view; the owner must outlive the container` in a
`Vec` / `Option` / ADT payload / global (`ct check` turns it into an error), without
changing compilability (LANG-22).

### 3.3 Three typical migration scenarios from C code

**Scenario one: string parameters and parsing (the most frequent)**

```c
/* C 对照 */
int parse_int(const char *s, int *out);
parse_int("42", &v);           /* strlen 内部现算；s 可能是悬垂的，没人查 */
```

```ct
/* CT：std 包把字符串方法寄生在 char * 上，先 import */
import std::str::CharStr;      /* std 0.20.0 起；0.19.0 及以前写 std::str::String */

int n = "42".to_int();         /* atoi 语义：跳过前导空白，遇到非数字停；无数字/空串返回 0 */
int m = "  -7".to_int();
```

`length()` / `find()` / `slice()` / `to_int()` are part of the built-in `core::CharStr` host
mapping and need no import under `ct build`. The remaining modules such as `std::test` come
from the external `ct/std`, which must be installed from an explicit source
(`ct get --index <file> ct/std@0.20.0`, a git URL, or a local directory); `ct build` reads the
include root from `ct.lock`. A bare `ct get std` no longer resolves.

When writing your own API, parameters still use `Str` (zero cost, length included):

```ct
int parse_int(Str s, out int v);
int v = 0;                     /* trivial 也可不初始化；owning 必须先初始化 */
parse_int("42", v);
```

An owning argument to `out` (`String` / `Box<T>` / `Vec<T>` / `Map<K,V>`) must be
initialised first: `String s; take(s);` is a hard error
(`out owning argument must be initialized`).

**Scenario two: return values (the easiest place to trip)**

```c
/* C：strdup 的责任在文档里 */
char *get_name(void);   /* 调用方 free？不 free？看注释 */
```

```ct
/* CT：函数内造的数据要出去 → String（连所有权一起送走） */
String get_name(void) { return g_cache.name.to_string(); }

/* Str 返回值只有一个安全来源：底层来自函数体外（参数/接收者/长寿命句柄） */
Str trim(Str s)
{
    if (s.len < 2) return s;        /* len 是字节数，先挡掉短串 */
    return s.slice(1, s.len - 2);   /* slice(start, n)：n 是长度，不是 end */
}
```

Note that the second argument of `slice` is a **length**. Bind `Str s = "abc";` first, then
`s.slice(1, 2)` yields `"bc"`; to drop one byte at each end, write `slice(1, len - 2)`.
`len` counts bytes; for non-ASCII text use the code-point API.

Copying a `String` is explicit: `String s = "x";` binds an immortal block directly; for an
independent copy use `String copy = s.to_string();`; `Str v = "x"; String own = v.to_string();`
likewise produces an independent copy. Note that `to_string()` is a method
of the built-in `String` / `Str`; the std package's `char *` method layer (the mapping trait
was called `CStrOps` in 0.19.0, and both the unit and the trait are called `CharStr` from
0.20.0) does not provide `to_string` for `char *`, so `"x".to_string()` is still wrong —
write `String s = "x";` or `Str v = "x";` first, then convert.

**Scenario three: storing it**

```ct
struct Config {
    String name;    /* 合法：字段必须 owning */
    /* Str name;    // 硬错：借用类型不能作字段 */
}
```

A `String` field is legal; `Config` has no `use Drop`, so `name` is not released when the
scope ends — you need an explicit `c.name.release()`, or a clear protocol / destructor path
to handle it.

If `Config` declares `use Drop` and **does not write an explicit `impl Drop`**, the compiler
generates `String` field glue; once an explicit `impl Drop` is written, the glue is no
longer generated and the author is responsible for releasing the field. `Vec` / `Map` value
fields enter the glue under the same condition (the container cascades to its elements);
with an explicit impl or without `use Drop` on the host, an explicit `release()` is still
required (see the field release layering in §3.2).

### 3.4 Lifetime discipline (all of Str's requirements are these three)

1. **Bind the owner first, then take the view**:

   ```ct
   Person p = load(id);          /* owner 先落进明确变量 */
   Str n = p.name.as_str();      /* 再取视图 */
   use(n);                        /* 用完；p 和 n 一起出作用域，天然安全 */
   ```

2. **The owner must not die before the view is done** — "taking a view from a temporary"
   such as `make_person().name.as_str()`, and returning a view of a local `String`, produce
   a compile-time **warning** since v0.88.2 (`borrowed 'Str' view escapes`; under
   `ct check` it is an error by the existing strict rule). The compiler only catches these
   two direct shapes; shapes passed through a function still rely on this discipline.

3. **Once the owner dies the view is waste paper** — the compiler cannot see shapes passed
   through a function; the contract plus ASan are the backstop.

## 4. ADT and match (new in v0.84): C's tagged union, but you still close the ownership

In C you hand-write:

```c
/* C 对照：手写 tagged union，漏分支由人保证 */
struct Shape {
    enum { CIRCLE, RECT, EMPTY } tag;
    union { struct { int r; } circle; struct { int w, h; } rect; } u;
};
```

Ct turns it into a nominal sum type plus exhaustive matching; the normative declaration is in
[language-spec §4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only), so this guide lists the usage points instead of repeating it.

- **Two shapes**: an `enum` with a parenthesised payload on any member is an ADT; when no
  member has a payload it is still an ordinary C `enum`. The two shapes cannot be mixed.
- **A value type**: an ADT is literally `{ int tag; union { … } u; }` in memory, with no
  vtable and no hidden allocation. It owns no heap object — unless you put an owning handle
  in a payload.
- **`match` is a statement and can also be an expression**: a statement arm must cover every
  variant, or end with `_`; arm bodies need braces and there is no fallthrough. The
  expression form writes `Pattern => expr` or `yield expr;` inside a block (LANG-29 S4 / B5).
- **Bindings are copies**: `r` in `Shape.Circle(r)` is an ordinary local of that arm block;
  changing it does not affect the matched value.
- **Counts**: ADTs / variants / payload fields all grow by doubling from their initial value
  to the formal cap `CAP_LIMIT` = 65536 (the old fixed semantic cap has been retired);
  generic ADTs are supported from `v1-PH-2` S6 (`enum Opt<T>`); or-patterns / guards and
  nested / struct patterns are supported from S4–S5.

**One important rule: an ADT's owning payload has retain/release.** If a payload is a
`String` / `Box<T>` / `Vec<T>`, the compiler retains on construction, copying, by-value
arguments and `match` binding, and releases once at scope exit; releasing explicitly and
then leaving the scope is also safe (the handle is already cleared, so a second release is a
no-op):

```ct
enum Msg { Text(String body), Ping() }

void handle(Msg m)
{
    match (m) {
        Msg.Text(body) => { body.release(); }   /* 只释放一次 */
        Msg.Ping() => { }
    }
}
```

- Constructing `Msg.Text(x)` retains `x`; the `match` binding `body` retains another
  reference; `body.release()` releases only the binding's reference, and the original `x`
  remains valid (the underlying value reaches zero only after both are released).
- So use ADTs as **shallow sharing**: each binding holds its own reference, and there is no
  need to guess "who was moved from"; an explicit `release()` releases only the current
  handle, and leaving scope after that is a no-op (the handle is already cleared).
- If the payload is a literal `String` (immortal), `release` is a no-op—the simplest case.

## 5. Optimisation guide: where performance comes from

A list of optimisation decisions ordered by payoff:

**① Use Str / slices for parameter types, not String / pointers (zero cost, do it now)**

```ct
/* 反例：为不需要的所有权付费 */
int count_vowels(String s);        /* 每次调用：堆数据 + retain + release */
/* 正例 */
int count_vowels(Str s);           /* 零分配零计数；字面量/String/切片都能传 */
```

Compared with C: this is cheaper than C's `const char *` — the length is O(1) and
comparisons do not call `strlen`.

**② Data created inside a function that must escape should use String, not "Str + global/static"**

The old C habit of "return a static buffer to avoid allocation" is an **anti-pattern** in
Ct: a static buffer is shared mutable state (threads and reentrancy are all traps). A
`String`'s reference count pays the copy tax only once; **single-threaded** read-only sharing
has no side effects, but when a handle is shared across threads the refcount is non-atomic,
so you must synchronise it yourself.

**③ Pass bulk data as slices, not pointer + length**

`sum(int[] a)` instead of `sum(int *a, int n)`: the length is welded to the pointer, the
compiler supplies `len`, and the sub-slice `a[2..]` is zero-copy. This is the direct fix for
C's array-decay trap.

**④ Concatenate strings with `Str.concat` (LANG-38), not `String +` or `std::arena`**

```ct
String joined = a.as_str().concat(b.as_str());   /* new owning String */
```

The receiver is `Str` (borrowed view) or `String` (automatically through `as_str()`); the result
is a new owning `String`, one malloc, with empty / `\0` / refs semantics byte-identical to the old
`str_concat`. When both operands are **literals**, write `.as_str()` on each
(`"a".as_str().concat("b".as_str())`) because the `char *` host also has a three-argument
`concat` recipe; simpler still, write `"ab".to_string()`. The built-in layer has no `String +`
operator and no `Arena`; the external `ct/std` package (not the built-in layer) provides
`std::arena::Arena`, which first needs an explicit source (`ct get --index <file>
ct/std@0.20.0`, a git URL, or a local directory) and then `import std::arena::Arena`.
When a hot path needs bulk allocation, use a project-local allocator or drop to the escape
layer.

**⑤ Pick containers by shape**

| Need | Choose | Do not choose |
| --- | --- | --- |
| Dynamic length, held across functions | `Vec<T>` | A fixed-size array stretched to fit |
| Key/value lookup | `Map<K,V>` (use `Map<String,V>` for string keys) | A hand-written hash table; `Map<Str,V>` is a hard error |
| Single-object heap allocation | `Box<T>` | `own T*` + `malloc` (unless you have a clear move-semantics need) |

A `Box<T>` handle is 16 bytes on LP64 (two machine words), and the payload is preceded by an
8-byte `{refs, aux}` header; `b.f` auto-dereferences to the payload and `b.at()` returns a
borrowed `T *` (invalid after `release()`).

**⑥ When to go back to the escape layer for a pointer**

There is only one rule: **FFI boundaries or hardware.** C libraries inside a shim, MMIO
registers, custom allocators — that is C's territory, and pointers are always legal there.
If a pointer shows up in application code, first ask yourself whether a slice / `Str` /
`Box` is the right type.

## 6. Feature-by-feature pointer cheat sheet

| Feature | Relation to pointers |
| --- | --- |
| `Box<T>` / `new` | Eliminates "a pointer to a single heap object"; the handle obviously contains a pointer internally, but the protocol wraps it |
| `String` | As above; literals / the empty string are immortal read-only blocks and the rest are own heap blocks; `.data` is a `const char *` with no guaranteed NUL terminator |
| `Str` / `T[]` | Contain pointers internally; `Str` cannot be a struct field / `Map` key; `T[]` has an even narrower position whitelist (field / global / container / `Box` and so on are all hard errors). Both are allowed only in borrow positions such as locals / parameters / return values; see §6.2 for each position |
| `ref` / `out` | Emitted as pointers with no pointer in the source; **there is no lifetime guarantee** — they can be stored or passed to a longer-lived position, so rely on the contract plus direct lints |
| Closures | Capture by value; the fn pointer + env pair is an emission detail |
| trait interface values | A fat pointer `{self, vt}`; boxing / dispatch are fully automatic |
| `own` / `defer` / `errdefer` | The manual resource-management trio from the pointer era, mostly unnecessary in handle code |
| Raw pointer `T*` | The escape layer: FFI, MMIO, algorithmic hot spots; legal, discouraged, fenced off at boundaries |

### 6.1 Migration surface: three tiers, not "unusable"

The premise is unchanged: public headers, the ABI and existing `char *` fields stay put. The
new features fall into three tiers by whether they may appear on an export surface visible
to C consumers:

| Tier | Where usable | Minimal shape | Normative anchor |
| --- | --- | --- | --- |
| Direct | Ct-internal implementation, C-boundary parameters and syntactic sugar | `pub int f(ref int x, out int n)` emits `int f(int *x, int *n)`; method-level `pub` decides whether it enters `.h` | [§4.68](language-spec.en.md#468-ref--out-parameters-phase-78-ct-ast-only), [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only) |
| Internal only | `String` / `Vec` / `Map` / `Option` / `Result` / `Box<T>` / ADT live only inside `ct-ast` units | Internal fields, container elements and locals are fine; do not put them in a public `.h.ct` `pub` signature or a C-visible struct field | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only), [§4.71](language-spec.en.md#471-box--new-single-object-handles-phase-81-ct-ast-only), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only) |
| Must convert to C form at the boundary | Hand-off points of exported functions / structs | `String` → `cstr()`; slice → `(const T *, size_t)`; handle → `T *` or an opaque `struct`; ADT → an explicit `tag` + union / accessor functions | [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only), [§4.69](language-spec.en.md#469-slices-t-phase-79-ct-ast-only), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only) |

**"Not C ABI" means precisely**: these types **cannot enter an export surface promised to C
consumers** (a `ct build --lib` `.abi.h`, `pub` signatures, public struct fields); it does
not mean "unusable in Ct". `ct-ast` itself uses `String` / `Vec` / `Map` to write its
internal implementation; reading "internal only" as "forbidden" over-constrains it. The real
hard boundary is position: `T[]` may not enter a field / global / container element / `Box` /
`Option` / `Result` / ADT payload / generic argument; a `Str` struct field and a `Map` key
are hard errors too (the remaining borrow positions are in §6.2).

**What "all green" means**: `165 passed, 0 failed` from `test/run.sh` is **compile mode**;
`ct build` is a separate path. [SH-116（中文）](../issues/selfhost/sh116-build-mode-box-unit.md)
has fixed build-mode built-in unit emission for `Box<T>`; `examples/50…53` and
`docs/snippets/README/*.ct` are actually built/run by the build part of
`check-warnings.sh`. When you quote "all green", state the mode; do not treat compile all
green as build all green.

### 6.2 Forbidden-position table: `Str` and `T[]` are borrow views only

| Position | `Str` | `T[]` | Basis |
| --- | --- | --- | --- |
| Function parameter / return value / local variable | Allowed | Allowed | §4.70 / §4.69 |
| struct field | Hard error | Hard error | §4.70 / §4.69 |
| Global / `static` | Compiles, but it is only a view (the owner must outlive it) | Hard error | §7.1 / §4.69 |
| Container element (`Vec` / `Map`) | `Vec<Str>` compiles (stores a view); a `Map<Str,V>` key is a hard error | Hard error | §7.1 / §4.69 |
| `Box<T>` | Hard error (`Box<Str>`) | Hard error | §4.71 / §4.69 |
| `Option` / `Result` / ADT payload / generic argument | Compiles but stores a view; warns for non-immortal sources since v1.1 | Hard error | §7.1, LANG-22 / §4.69 |
| `?` and the C boundary | Only an explicit exit through `cstr()`; passing `.data` directly is a hard error | Only `(const T *, size_t)` or a shim | §4.70 / §4.69 |

For the per-category pass-through paths (returning a local, a temporary receiver, a hand-off
through a function, handing to the C boundary) see [§7.1](#71-borrow-view-pass-through-matrix);
this table does not repeat that matrix.

## 7. Honest residual-risk list (what Ct does not stop)

Ct's guardrail level is "much stricter than C, looser than Rust". The following residuals
**exist, have contract clauses and runtime backstops, but the compiler does not stop them**:

| Residual | Consequence | Defence |
| --- | --- | --- |
| Reference cycles (A holds B, B holds A) | Silent leak, no warning | Documentation contract "cycles are the author's responsibility"; direct cycles get a lint; `--debug-leaks` is **not implemented yet**, and even in future it would only report unpaired counts |
| A `Str` view outliving its owner (returning a local view, a temporary receiver, a hand-off through a function) | Dangling read, UB | The first two direct shapes get a **warning** (since v0.88.2, `borrowed 'Str' view escapes`; `ct check` raises it to an error, see [SH-106（中文）](../issues/selfhost/sh106-str-view-escape-no-lint.md)); hand-offs through a function still rely on the contract plus ASan; `T[]` slices get a `slice escape` warning |
| Sharing a handle across threads | Data race (non-atomic refcount) | Contract "handles are not atomic" + TSan (nightly / Linux, a separate gate); synchronise with atomics yourself when needed |
| ADT owning payloads (`String` / `Box` / `Vec` / nested ADT) | A missed retain on construction/copy/binding causes a dangling pointer or double free | The compiler generates shallow shared `T_retain`/`T_release`; released once at scope exit (LANG-29 S2 / B3); a bare `Str` payload is a hard error |
| `String` / `Box<T>` / `Vec<T>` / `Map<K,V>` fields (host has no `use Drop`, or has an explicit `impl Drop`) | Leak | Host `use Drop` with no explicit impl → field glue (containers cascade to elements); otherwise an explicit `release()` |
| `Vec<T>` / `Map<K,V>` in global position, container pointer/array fields | No scope exit or no single handle → leak | An explicit `release()` or handling by a protocol / destructor path |
| All the classic bugs of own pointers in the escape layer | Leak / dangling / double free | Leak warnings (conservative, not guaranteed); ASan |

### 7.1 Borrow-view pass-through matrix

`Str` / `U16Str` / `T[]` are borrow views; the table lists, for **every pass-through
path**, whether Ct warns, hard-errors or does not analyse, so that "no warning" is not
misread as "safe". The probes and the contract share one source; a new shape must add a row
here.

| Pass-through path | Ct behaviour | Basis / probe |
| --- | --- | --- |
| Returning a `Str` view of a local owner | warning (`ct check` raises to error) | `test/ast/p106_str_escape.sh` |
| Taking a view from a temporary receiver, then returning / storing it | warning (same lint) | `test/ast/p106_str_escape.sh` |
| Binding a local `Str`, then returning it | warning (propagated by the same lint) | `test/ast/p106_str_escape.sh` |
| Borrowing as a function parameter | allowed (ownership unchanged) | positive case in `test/ast/p106_str_escape.sh` |
| Storing into an ordinary field / global | hard error (a borrow view cannot enter a non-view position) | `test/ast/p79_places.sh` |
| `Vec<Str>` / `Option<Str>` / ADT payload | allowed to store a view; `LANG-22` plans a warning | `test/ast/p81_box/neg_*`, `LANG-22` |
| `Map` key | hard error (keys must be immortal) | `test/ast/241_map_str_key` |
| Hand-off through a function (parameter in, returned from another function) | not analysed; contract + ASan | this section, §7, `SH-106` |
| Handing to the C boundary | only an explicit exit through `cstr()`; passing `.data` directly is a hard error | `test/ast/p80_cstr` |

**Remember that this list is not a defect disclosure but a price tag** — this is the final
instalment on the complexity saved by "no GC, no borrow checker". Every item has one more
line of defence than the corresponding C risk, but none is free.

### 7.2 How to read error strategies (for C readers)

Ct **does not unify the error model**: each layer picks a strategy based on whether execution
can continue after the failure. When reading generated C or embedding Ct, identify the layer
first; do not apply one strategy to every API, and do not read `abort` as "missing error handling".

| API layer | Strategy | Generated C / C-side shape | How to read |
| --- | --- | --- | --- |
| Runtime safety net (allocation failure, broken internal invariant) | fatal: `abort()` / `exit(non-zero)` | terminates, no return code | the process cannot continue; do not try to recover from C |
| Recoverable user API | `Result<T,E>` / `Option<T>` | returned struct; branch on `is_ok` / `match` | the failure branch is mandatory; do not read only the payload |
| Parse / check / CLI | diagnostic + non-zero exit code | stderr diagnostic, non-zero process code | trust the exit code and diagnostic, not stdout guessing |
| C-boundary shim | error code / `NULL` / sentinel | function return value; `errno` only when the contract says so | check the return value, then out-params; do not rely on undocumented `errno` |

Reading order: **return type first** (`Result` / `Option` / pointer / integer code) → **failure
branch** → **fatal sites last**. `Result` is not a global mandate; a fatal path is a layer
contract, not an omission. Shim error-code rules are in
[c-shim-contract.en.md](c-shim-contract.en.md); boundary trade-offs in
[patterns §4](patterns.en.md#4-boundaries-a-trade-off-not-a-gap).

## 8. Mnemonics (print and stick beside the monitor)

```text
数据过这行还要活吗？  要 → String / Box / Vec
                       不要 → Str / 切片
函数内造的 → String 出去；路过别人的 → Str 递出去
先绑 owner，再取视图；视图用完前，owner 别死
指针主要留在 shim 和寄存器；应用层先想 Str / 切片 / Box
ADT 的 payload 自己收尾：只释放一次，释放后别再碰原句柄
互相持有会泄漏——就记住这一条
```

## 9. One-page summary

**A C programmer needs only three steps to move to Ct's mental model:**

1. **Hand the freeing responsibility upward**: `malloc`/`free`, `strlen`, deep-copy
   conventions → the handle protocol does it automatically (locals / parameters automatic;
   fields, globals and ADT payloads still need you to close them out).
2. **Write ownership into the type**: "who owns this" is no longer a comment and a review
   topic but `String` vs `Str`, field whitelists, `Map` key restrictions and lints — the
   compiler guards the boundary.
3. **Optimise on evidence**: the §5 list is ordered by payoff, and every item can say "what
   it saves and what it costs".

You no longer need to "stay alert at all times" — that is how C works. Ct works like this:
**the defaults are safe; to go faster you learn the rules; to understand most deeply you can
always drop to the pointer layer.** Where you choose to sit is up to you; every tier has
guardrails, and that is the promise — but the positions of the guardrails are defined by
this document and [language-spec](language-spec.en.md); do not assume the compiler does
something it does not do.

## 10. C interop: the shim contract and the semantics matrix

Before writing a shim (`<base>.shim.h` / `<base>.shim.c`) or touching bare metal, read the
[C Shim contract](c-shim-contract.en.md): files and naming, ownership, error codes,
ISR/task contexts, the ABI, and the five hard clauses of DMA's "commit transfers ownership,
completion returns it". It states **author obligations**, not a new language feature.

To decide "which path does this C spelling take in Ct", consult the
[C Interop Semantics Matrix](c-interop-semantics-matrix.en.md): every row has four columns
giving the Ct behaviour, the boundary (pass-through · strict forbidden · shim), and the
authoritative section plus evidence. The matrix is an appendix to this document; it only
indexes [language-spec](language-spec.en.md) and does not create a second
specification.

One-line reminder: **there is no place for `#include` / `extern` / function-like macros in
application code; they appear only in `.m.ct`, shims and `#ct-raw`.**

If you receive compiler-generated C (rather than a shim), first tell the two surfaces apart:
`--emit-c` and the intermediate C from a default `ct build` are **self-consumption products**,
pruned to the entry-point's reachable set, so their symbols change with the program; only the
`.abi.h` + archive from `--lib` is the **contract surface**, full and stable. See
[package-guide §5.1](package-guide.en.md#5-c-abi-static-libraries-ct-build---lib) for the table
and rationale.
