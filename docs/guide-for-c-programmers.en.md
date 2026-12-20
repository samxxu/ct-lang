# A Ct Memory Guide for C Programmers

> English · [中文](guide-for-c-programmers.md)

> Chinese is normative. This English mirror is informative only; where the two disagree, the
> Chinese text wins.
>
> **Applies to**: the current mainline **ct-ast** (for the version, run `ct -v`).
>
> **Verified baseline: v1.2.0** (v0-PH-78 `ref`/`out`, v0-PH-79 slices, v0-PH-80 String/Str,
> v0-PH-81 `Box`/`new` and v0-PH-84 ADT/`match` have all landed; for the v1.2 I1 / I2 /
> `println` features see "v1.3 new-feature entry points" above; since SH-116, `Box<T>` works in
> a single-file `ct build`). Where older versions behave differently,
> [language-spec](language-spec.en.md) is authoritative.
>
> **Reader assumptions**: you know C's `malloc`/`free`, pointers and array decay. No background
> in any other language is required.
>
> **The thesis in one sentence**: Ct turns what you managed by discipline into something managed
> by types; pointers are demoted from an everyday tool to an escape hatch.
>
> **How this relates to [memory-guide](memory-guide.en.md)**: this document explains the mental
> model of the v0.88 handle layer (`String` / `Str` / `Box<T>` / `Vec<T>` / `Map<K,V>` / ADT);
> memory-guide covers the pointer layer of `own` / `borrow` / `Drop` (the escape layer and the
> older model). New code should choose its types from this document first, and consult
> memory-guide only when it drops to the escape layer.
>
> **v1.3 new-feature entry points**: `print()` / `println()` on `Str` / `String` / `char *` are
> the data channel ([§4.78](language-spec.en.md): no shim, no heap allocation; `%` and an
> embedded `\0` are data), while `printf(...)` is the explicit format channel (it does not add a
> newline). Also constant-key folding `p["x"]` → `p.x` (I1,
> [§4.79](language-spec.en.md)) and interface-value subscript `s[k]` / `s[k] = v` (I2,
> [§4.80](language-spec.en.md)). None of this changes the document's C-first positioning: new
> code should still start with [idioms](idioms.en.md) and [tutorial](tutorial.en.md), and use
> this document's pointer discipline only when it reaches the C boundary.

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

| What you hand-write in C | The Ct counterpart | What you no longer do |
| --- | --- | --- |
| `T *p = malloc(...)` plus a repo-wide note of "who frees this" | `Box<T> p = new T { ... }` | Pair `malloc`/`free` and compute `sizeof`; **not** reference cycles or unpaired-handle leaks |
| `char *s = strdup(...)` with `strlen` calls everywhere | `String s = "x";` | Track lengths, enforce the NUL convention, negotiate deep copies (at the cost of retain/release) |
| Pass an array as `int *a, int n` | An `int[] a` slice | Pointer/length mismatch and unprotected out-of-bounds access |
| `int f(..., int *out)` where the caller guesses whether it is written back | `out int x` / `ref int x` | Intent hidden in comments, forgotten initialisation |
| `void (*cb)(void *env, ...)` with env threaded through | A closure `(…) => expr` | Declaration noise and env packing |
| `enum tag` + `union` + `switch` | `enum` payloads + `match` (landed in v0.84) | Hand-written tags, missed branches, fallthrough |
| `q = p; free(p); q[0]=1` (dangling alias) | The range blocked by the handle protocol, see §7 | —— (the remaining exposure is in §7, the honest list) |

**The key insight: none of these rows is merely "syntax sugar" — the ownership semantics underneath
are enforced by the compiler.**

### 1.1 The same thing written in Ct (C comparison)

In every pair below the left side is the **C interop / comparison spelling**, not the recommended
Ct style; the right side is how the same job is written in everyday Ct. Complete runnable samples:
[examples/50_ref_out](../examples/50_ref_out/prog.ct),
[51_slice](../examples/51_slice/prog.ct), [52_box_new](../examples/52_box_new/prog.ct),
[53_match_adt](../examples/53_match_adt/prog.ct) and [66_functor](../examples/66_functor/prog.ct).

**Strings: who owns**

```c
/* C comparison: the caller allocates, the caller frees */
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
/* C comparison: length passed separately, pointer and length by caller convention */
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

**Out-parameters: intent written into the signature**

```c
/* C comparison: a bare out-pointer, the caller guesses whether it is written back */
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

**Single-object heap allocation: handles instead of raw pointers**

```c
/* C comparison: malloc + free in pairs */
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
/* C comparison: hand-written kind discriminant + switch */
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
        body.puts();             /* data exit: % is literal, embedded \0 is not truncated */
        body.release();
    }
    Msg.Empty() => {
        printf("empty\n");
    }
}
```

The payload of `Text` is a `String`, and a literal can bind directly at the constructor argument:
`Msg.Text("100% done")`. Output through `puts()` / `write()`, or simply `println()` (the data
channel, which never interprets `%`); use `printf(...)` only with a constant format string — never
pass runtime text as a format string (`%n` writes memory).

Why the C side still shows `char *` / `malloc` / `->`: it is demonstrating the C interop boundary;
the Ct side does not require any of it. The original C pointer section stays for comparison; the
equivalent Ct style is this section plus §3–§7.

## 2. The world after pointers leave: three layers

```text
┌─ Everyday layer (default, no pointers) ──────────────────┐
│  Values: struct, int, arrays T a[N]                      │
│  Borrow views: Str, slices T[] ({ptr,len}, no Drop)      │
│  Owning handles: String, Box<T>, Vec<T>, Map (refcount)  │
│  Parameter sugar: ref / out                              │
├─ Escape layer (legal, discouraged) ──────────────────────┤
│  Pointers, own, malloc/free, defer/errdefer              │
│  For: FFI internals, MMIO, custom allocators,            │
│       resources not yet wrapped in a handle              │
├─ C boundary (v0-PH-65 strict) ───────────────────────────┤
│  Banned: #include / #ct-raw / extern / function-like     │
│  macros (except this unit's own .shim.h include)         │
│  Pointers are not banned — a pointer is legal in any .ct │
└──────────────────────────────────────────────────────────┘
```

The escape layer exists on purpose: **Ct does not ban pointers; it gives you better defaults. It
does ban certain ownership shapes** (writing to an immutable `String`, a `Str` struct field,
`Map<Str,V>` and the like are hard errors). The outcome is the same as with `goto`: the feature
stays in the language, is documented at the edges, and most people never reach for it.

Keep the two ways "standard capabilities" load separate as well: the `lib/core` built-in layer
(`Vec` / `Map` / `Option` / `Result` / `String` / `Str` / `Box` / `CharStr`) is **pre-resolved
automatically** by the compiler; methods on `char *` such as `length()` / `len()` / `to_int()` /
`starts_with()` come from the built-in host mapping `core::CharStr` (a `map trait` bound to
`char *`) and need **no import** (LANG-33 / D-036). The external std 0.20.0's
`std::str::CharStr` clashes by name; core wins and prints one warning, and std 0.21.0 removes the
package unit. This build does not resolve the external std; even when it is installed explicitly,
the `char *` methods come from core.

## 3. String / Str in depth: the most important section

### 3.1 One rule governs everything

> **"Will this data still need to be alive after this line?"**
> No → `Str` (a borrow, no allocation)　Yes → `String` (ownership, pay reference counting)

### 3.2 The essential difference (forget "heap vs stack", remember "who frees")

| | `String` | `Str` |
| --- | --- | --- |
| Role | The owner of the data | A visitor to the data (a note with an address on it) |
| Where the data lives | A literal or the empty string is an immortal read-only block; everything else is an own heap block | Wherever the source is: a literal block / some `String`'s heap / a stack array |
| Copying | retain/release (costly); automatic for locals, parameters and field assignment, not for globals | Copies two fields `{ptr,len}` (two machine words, no allocation) |
| Release | Refcount zero triggers automatic Drop (locals/parameters); **fields follow the layering below, globals need an explicit `release()`** | **There is no release** — it owns not a single byte |
| Stored in a field/container | A `String` field is legal; release follows the layering below; a container element is legal | A `Str` as a struct field, `Map` key or bare ADT payload is a **hard error** (store a `String` in the payload and call `as_str()` when needed); `Vec<Str>` and `Option<Str>` compile, but they store a borrowed view |
| Dangling risk | Within one thread an owner does not dangle; a refcount shared across threads is non-atomic, so you synchronise it yourself | Present (the view points at freed memory) — **returning a local view or taking a view of a direct `String` temporary warns** (since v0.88.2, see §3.4 and §7); **storing a non-immortal view in `Vec` / `Option` / a global warns** (LANG-22, v1.2; a bare `Str` in an ADT payload is a hard error) |

Two common misreadings:

- **`String` does not mean "the data always lives on the heap"**: `String s = "x"` binds the
  immortal block in the read-only area, and `release` returns immediately. Retain on field
  assignment and field release follow the layering below.
- **`Str` is not "forbidden in every container"**: a `Map<Str,V>` key, a `Str` struct field and a
  bare `Str` ADT payload are hard errors, but `Vec<Str>` and `Option<Str>` compile. Compiling is
  not the same as being safe: the container stores a view, and the owner must die before the
  container does.

**The C-side `const` contract (LANG-47, v1.2.6)**: `Str` is a read-only borrow view, so in the
generated C the `ptr` of `struct Str` is `const char *`; `String` is an owner, so its `ptr` stays
`char *`. Every `String -> Str` view (`as_str()` / `get()` / `byte_slice()` / slicing) is built
inside the built-in layer and narrowed to the read-only view, so the resulting `Str` cannot write
back into the original buffer. From a `char *`, the consumer entries into `Str` are
`Str.from_char_str` / `Str.from_bytes` / `char *.to_str()` (borrow only, no copy); the caller
guarantees the lifetime. `str.ptr[i] = ...` was already a hard error in Ct, and the C side has no
writable alias to bypass it. To write bytes at the C boundary, use an explicit owner or output
parameter: a `String` append, the stack buffer written by `to_char_str(buf, cap)`, or a shim entry that
explicitly takes `char *out` plus a capacity. Do not try to turn a `Str` into a `char *`. The
layout and calling convention are unchanged (16 bytes on LP64), but the `const` in function
prototypes is a **source/header-level incompatibility**: translation units built against an old
header must all be rebuilt, and old `.o` files must not be reused as-is.

**Field release layering (measured on v0.88)**:

- `String` / `Box<T>` fields: when the host struct has `use Drop` and **no explicit
  `impl Drop`**, the compiler generates field glue (`String_Drop_drop` / `Box_*_Drop_drop`); once
  an explicit `impl Drop` is written, the glue is no longer generated and the author releases the
  fields.
- `Vec<T>` / `Map<K,V>` value fields: likewise included in the glue when the host has `use Drop`
  and **no explicit `impl Drop`**, generating
  `if (_self->f.h != 0) (void)<Inst>_release(&_self->f);`, with elements cascaded through the
  container protocol `__ct_elem_release` (an empty handle does not abort); after an explicit
  `impl Drop` the author still calls `release()` explicitly.
- Globals: no scope exit, so an explicit `release()` is required.
- ADT owning payloads: the compiler generates `T_retain` / `T_release`, and scope exit releases one
  reference automatically (LANG-29 S2 / B3); construction, copy, by-value arguments and `match`
  binding each retain one reference.
- Reference cycles: still leak.

Constant tables are the safe exception: an immortal literal (typically bound to a `Str` local
first, then placed in a `Vec<Str>`) involves no owner at all. Only a non-immortal source (such as
`v.push(local_string.as_str())`) has dangling risk; such sources report
`warning: storing a non-immortal 'Str' view; the owner must outlive the container`
(an error under `ct check`) in `Vec` / `Option` / a global, without changing compilability
(LANG-22, measured on v1.2). ADT payloads do not go through this warning: a bare `Str` payload is
a hard error, so store a `String` and call `as_str()` when needed (see §4).

### 3.3 Three typical migration scenarios from C code

**Scenario one: string parameters and parsing (the most common)**

```c
/* C comparison */
int parse_int(const char *s, int *out);
parse_int("42", &v);           /* strlen computed inside; s may dangle and nobody checks */
```

```ct
/* CT: the built-in layer attaches string methods to char *, with no import */
int n = "42".to_int();         /* atoi semantics: skip leading blanks, stop at a non-digit; 0 if empty/no digits */
int m = "  -7".to_int();
```

`length()` / `len()` / `find()` / `slice()` / `to_int()` are host mappings from the built-in
`core::CharStr` and are visible with **no import** (LANG-33 / D-036), but only in `ct build` mode;
the single-file entry points `ct compile` / `ct check` do not load that layer, so `"42".to_int()`
reports `no method 'to_int'`. The examples in this section run under `ct build`. The external std
0.20.0's `std::str::CharStr` clashes by name; core wins and prints one warning, and std 0.21.0
removes the package unit. Other modules such as `std::test` come from the external `ct/std` and
must be installed from an explicit source (`ct get --index <file> ct/std@0.20.0`, a git URL or a
local directory); `ct build` takes the include roots from `ct.lock`, and a bare `ct get std` no
longer resolves.

When you write your own API, keep the parameter a `Str` (no allocation, length included):

```ct
int parse_int(Str s, out int v);
int v = 0;                     /* trivial values may stay uninitialised; owning values must be initialised */
parse_int("42", v);
```

An owning `out` argument (`String` / `Box<T>` / `Vec<T>` / `Map<K,V>`) must be initialised first:
`String s; take(s);` is a hard error (`out owning argument must be initialized`).

**Scenario two: return values (where you are most likely to trip)**

```c
/* C: the responsibility of strdup lives in the documentation */
char *get_name(void);   /* does the caller free it? read the comment */
```

```ct
/* CT: data made inside the function has to get out → String (send ownership with it) */
String get_name(void) { return g_cache.name.to_string(); }

/* A Str return value has only one safe source: the data comes from outside the function
   (a parameter, the receiver, or a long-lived handle) */
Str trim(Str s)
{
    if (s.len < 2) return s;        /* len is a byte count, so short strings are excluded first */
    return s.slice(1, s.len - 2);   /* slice(start, n): n is a length, not an end */
}
```

Note that the second argument of `slice` is a **length**. First bind `Str s = "abc";`, then
`s.slice(1, 2)` yields `"bc"`; to drop one byte at each end, write `slice(1, len - 2)`. `len` is a
byte count; for non-ASCII text use the code-point API.

Copying a `String` is explicit: `String s = "x";` binds the immortal block directly; for an
independent copy use `String copy = s.to_string();`; `Str v = "x"; String own = v.to_string();`
also produces an independent copy. `to_string()` is a method of the built-in `String` / `Str`; a
string literal materialises as a `Str` first, which is why `"x".to_string()` is legal and yields
an independent copy (also recommended in §5). The std package's `char *` method layer (in 0.19.0
the mapping trait was `CStrOps`; from 0.20.0 the unit and the trait are both `CharStr`) does not
provide `to_string` on `char *`, but a literal / `Str` never goes through that layer.

**Scenario three: storing it**

```ct
struct Config {
    String name;    /* legal: fields must be owning */
    /* Str name;    // hard error: a borrowed type cannot be a field */
}
```

A `String` field is legal; `Config` has no `use Drop`, so leaving scope does not release `name` —
either call `c.name.release()` explicitly or handle it through a clear protocol/destructor path.

If `Config` declares `use Drop` and **writes no explicit `impl Drop`**, the compiler generates
`String` field glue; once an explicit `impl Drop` is written, the glue is no longer generated and
the author owns field release. `Vec` / `Map` value fields enter the glue under the same condition
(the container cascades to its elements); with an explicit impl, or when the host has no
`use Drop`, an explicit `release()` is still required (see the field release layering in §3.2).

Note: **the glue runs only when the host is `drop`ped / `delete`d**; a local `Config c` leaving
scope does not call `Config_Drop_drop` automatically (the live count does not drop when measured),
so the fields still need explicit release (`c.name.release()`); only after the `Config` is placed
on the heap does `delete p` call `Config_Drop_drop`.

### 3.4 Lifetime discipline (all of Str's requirements are these three)

1. **Bind the owner first, then take the view**:

   ```ct
   Person p = load(id);          /* the owner lands in a named variable first */
   Str n = p.name.as_str();      /* then take the view */
   use(n);                        /* use it; p and n leave scope together, safe by construction */
   ```

2. **The owner must not die before the view is done** — returning a view of a local `String`, and
   taking a view of a **direct `String` temporary** such as `make().as_str()`, produce a
   compile-time **warning** since v0.88.2 (`borrowed 'Str' view escapes`; under `ct check` the
   existing strict rule makes it an error). **Field temporaries
   (`make_person().name.as_str()`) are not covered yet**: `ct build` / `ct check` both report zero
   warnings when measured; shapes handed through a field or a function still rely on this
   discipline.

3. **Once the owner dies, the view is waste paper** — the compiler cannot see shapes handed
   through a function; the contract plus ASan are the backstop.


## 4. ADT and match (new in v0.84): C's tagged union, but you still close the ownership

In C you hand-write:

```c
/* C comparison: a hand-written tagged union; missing branches are prevented by people */
struct Shape {
    enum { CIRCLE, RECT, EMPTY } tag;
    union { struct { int r; } circle; struct { int w, h; } rect; } u;
};
```

Ct turns it into a nominal sum type plus exhaustive matching; the normative declaration form is
[language-spec §4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only); only the
usage points are listed here.

- **Two shapes**: any `enum` member with a parenthesised payload makes an ADT; when no member has
  a payload it is still a plain C `enum`. The two shapes cannot be mixed.
- **A value type**: an ADT is `{ int tag; union { … } u; }` in memory, with no vtable and no hidden
  allocation. It does not own heap objects — unless you put an owning handle in the payload.
- **`match` is a statement and can be an expression**: statement branches must cover every variant,
  or end with a `_`; branch bodies need braces and there is no fallthrough. The expression form
  writes `Pattern => expr` or `yield expr;` inside a block (LANG-29 S4 / B5).
- **Bindings are copies**: `r` in `Shape.Circle(r)` is an ordinary local inside that arm's block;
  changing it does not affect the matched value.
- **Counting**: ADTs / variants / payload fields all grow from an initial value to the shape limit
  `CAP_LIMIT` = 65536 (the old fixed semantic limit is retired); generic ADTs are supported from
  `v1-PH-2` S6 (`enum Opt<T>`); or-patterns / guards and nested / struct patterns are supported
  from S4–S5.

**One important point: an ADT's owning payload is retained and released.** If the payload is a
`String` / `Box<T>` / `Vec<T>`, the compiler retains on construction, copy, by-value arguments and
`match` binding, and releases once at scope exit; an explicit `release()` followed by leaving scope
is also safe (the handle is already cleared, and a second release is a no-op):

```ct
enum Msg { Text(String body), Ping() }

void handle(Msg m)
{
    match (m) {
        Msg.Text(body) => { body.release(); }   /* release exactly once */
        Msg.Ping() => { }
    }
}
```

- Constructing `Msg.Text(x)` retains `x`; binding `body` in `match` retains one more; calling
  `body.release()` releases only that binding, so the original `x` is still valid (the underlying
  object reaches zero only after both are released).
- Treat an ADT as **shallow sharing**: each binding holds its own reference, so there is no "who
  was moved from" to guess; an explicit `release()` releases only the current handle, and leaving
  scope after that release is a no-op (the handle is already cleared).
- If the payload is a literal `String` (immortal), `release` is a no-op — the simplest case.

## 5. Optimisation guide: where performance comes from

A list of optimisation decisions, ordered by payoff:

**① Use `Str` / slices for parameters, not `String` / pointers (no allocation, constant size; do
this immediately)**

```ct
/* Counter-example: paying for ownership you do not need */
int count_vowels(String s);        /* every call: heap data + retain + release */
/* Good */
int count_vowels(Str s);           /* zero allocation, zero counting; literals/Strings/slices all pass */
```

C-experience comparison: this is cheaper than C's `const char *` — length is O(1), and comparison
does not call `strlen`.

**② Data made inside a function that must get out should be `String`, not "Str + a global / static"**

The old C habit of "return a static buffer to avoid allocation" is an **anti-pattern** in Ct: a
static buffer is shared mutable state (threads and reentrancy are full of traps). A `String`'s
refcount pays the tax of exactly one copy; **within one thread**, read-only sharing has no side
effects, but sharing a handle across threads keeps the refcount non-atomic, so you still
synchronise it yourself.

**③ Pass bulk data as slices, not pointer + length**

`sum(int[] a)` instead of `sum(int *a, int n)`: length and pointer are welded together, the
compiler fills in `len`, and the sub-slice `a[2..]` is zero-copy. This is the direct fix for C's
array-decay trap.

**④ Build strings with `Str.concat` (LANG-38); do not look for `String +` or `std::arena`**

```ct
String joined = a.as_str().concat(b.as_str());   /* a new owning String */
```

The receiver is a `Str` (a borrow view) or a `String` (converted automatically through `as_str()`);
the result is a new owning `String` from a single malloc, with empty-string / `\0` / refs
semantics byte-identical to the old `str_concat`. When both operands are **literals**, write
`.as_str()` on each first (`"a".as_str().concat("b".as_str())`), because the `char *` host also has
a three-argument `concat` recipe; an easier option is `"ab".to_string()`. The built-in layer has no
`String +` operator and no `Arena`; the external `ct/std` package (not the built-in layer) provides
`std::arena::Arena`, which needs an explicit source install first (`ct get --index <file>
ct/std@0.20.0`, a git URL or a local directory) followed by `import std::arena::Arena`. When a hot
path needs bulk allocation, use a project-local allocator or drop to the escape layer.

**⑤ Choose containers by shape**

| Need | Choose | Avoid |
| --- | --- | --- |
| Dynamic length, held across functions | `Vec<T>` | Forcing a fixed-size array |
| Key/value lookup | `Map<K,V>` (use `Map<String,V>` for string keys) | A hand-written hash table; `Map<Str,V>` is a hard error |
| Single-object heap allocation | `Box<T>` | `own T*` + `malloc` (unless you have a clear move-semantics need) |

A `Box<T>` handle is 16 bytes on LP64 (two machine words), with an 8-byte `{refs, aux}` header
before the payload; `b.f` dereferences to the payload automatically, and `b.at()` returns a
borrowed `T *` (invalid after `release()`).

**⑥ When to go back to the escape layer for a pointer**

There is only one rule: **an FFI boundary or hardware.** C libraries inside a shim, MMIO registers,
custom allocators — that is C's territory, and pointers are always legal there. If a pointer
appears in application code, first ask whether a slice / `Str` / `Box` is the right type.

## 6. Feature-by-feature pointer cheat sheet

| Feature | Relation to pointers |
| --- | --- |
| `Box<T>` / `new` | Eliminates "a pointer to a single heap object"; the handle obviously contains a pointer internally, but the protocol wraps it |
| `String` | As above; literals / the empty string are immortal read-only blocks and the rest are own heap blocks; `.data` is a `const char *` with no NUL-termination guarantee |
| `Str` / `T[]` | Contain pointers internally; `Str` cannot be a struct field / `Map` key; `T[]` has an even narrower position whitelist (field / global / container / `Box` and so on are all hard errors). Both are allowed only in borrow positions such as locals / parameters / return values; see §6.2 for each position |
| `ref` / `out` | Emitted as pointers, with no pointer in the source; **there is no lifetime guarantee** — they can be stored or passed to a longer-lived position, so rely on the contract plus direct lints |
| Closures | Capture by value; the fn pointer + env pair is an emission detail |
| trait interface values | A fat pointer `{self, vt}`; boxing and dispatch are fully automatic |
| `own` / `defer` / `errdefer` | The manual resource-management trio from the pointer era, mostly unnecessary in handle code |
| Raw pointer `T*` | The escape layer: FFI, MMIO, algorithmic hot spots; legal, discouraged; if one appears in application code, first ask whether a handle is the right type |

### 6.1 Migration surface: three tiers, not "unusable"

The premise is unchanged: public headers, the ABI and existing `char *` fields stay put. The new
features fall into three tiers by whether they may appear on an export surface visible to C
consumers:

| Tier | Where usable | Minimal shape | Normative anchor |
| --- | --- | --- | --- |
| Direct | Ct-internal implementation, C-boundary parameters and syntactic sugar | `pub int f(ref int x, out int n)` emits `int f(int *x, int *n)`; method-level `pub` decides whether it enters `.h` | [§4.68](language-spec.en.md#468-ref--out-parameters-phase-78-ct-ast-only), [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only) |
| Internal only | `String` / `Vec` / `Map` / `Option` / `Result` / `Box<T>` / ADT live only inside `ct-ast` units | Internal fields, container elements and locals are all fine; do not put them in a public `.h.ct` `pub` signature or a C-visible struct field | [§4.70](language-spec.en.md#470-string--str-utf-8-owning-and-borrowing-phase-80-ct-ast-only), [§4.71](language-spec.en.md#471-box--new-single-object-handles-phase-81-ct-ast-only), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only) |
| Must convert to C form at the boundary | Hand-off points of exported functions / structs | `String` → `to_char_str(buf, cap)`; slice → `(const T *, size_t)`; handle → `T *` or an opaque `struct`; ADT → an explicit `tag` + union / accessor functions | [§4.57](language-spec.en.md#457-c-abi-static-libraries-ct-build---lib-phase-39-ct-ast-only), [§4.69](language-spec.en.md#469-slices-t-phase-79-ct-ast-only), [§4.73](language-spec.en.md#473-minimal-adt-and-match-phase-84-ct-ast-only) |

**"Not C ABI" means precisely**: these types **cannot enter an export surface promised to C
consumers** (a `ct build --lib` `.abi.h`, `pub` signatures, public struct fields); it does not mean
"unusable in Ct". `ct-ast` itself writes its internal implementation with `String` / `Vec` / `Map`;
reading "internal only" as "forbidden" over-constrains it. The real hard boundary is position:
`T[]` may not enter a field / global / container element / `Box` / `Option` / `Result` / ADT payload
/ generic argument; a `Str` struct field and a `Map` key are hard errors too (the remaining borrow
positions are in §6.2).

**What "all green" means**: `165 passed, 0 failed` from `test/pkg/run.sh` is the **compile-mode**
package test; `test/run.sh` is a different gate (currently `4 passed, 0 failed`: seed build +
version + `test/cases` + examples). Do not mix the two counts. `ct build` is yet another path.
[SH-116（中文）](../issues/selfhost/sh116-build-mode-box-unit.md) has fixed build-mode built-in
unit emission for `Box<T>`; `examples/50…53` and `docs/snippets/README/*.ct` are actually built and
run by the build part of `check-warnings.sh`. When you quote "all green", state the mode; do not
treat compile all green as build all green.

### 6.2 Forbidden-position table: `Str` and `T[]` are borrow views only

| Position | `Str` | `T[]` | Basis |
| --- | --- | --- | --- |
| Function parameter / return value / local variable | Allowed | Allowed | §4.70 / §4.69 |
| struct field | Hard error | Hard error | §4.70 / §4.69 |
| Global / `static` | Compiles, but it is only a view (the owner must outlive it) | Hard error | §7.1 / §4.69 |
| Container element (`Vec` / `Map`) | `Vec<Str>` compiles (stores a view); a `Map<Str,V>` key is a hard error | Hard error | §7.1 / §4.69 |
| `Box<T>` | Hard error (`Box<Str>`) | Hard error | §4.71 / §4.69 |
| `Option` / `Result` / generic argument | Compiles but stores a view; warns for non-immortal sources (v1.2) | Hard error | §7.1, LANG-22 / §4.69 |
| ADT payload | Hard error (a bare `Str`; store a `String` and call `as_str()` when needed) | Hard error | §4.73 / §4.69 |
| `?` and the C boundary | Only an explicit exit through `to_char_str(buf, cap)`; passing `.data` directly is a hard error | Only `(const T *, size_t)` or a shim | §4.70 / §4.69 |

For the per-category pass-through paths (returning a local, a direct `String` temporary, a field
temporary, a hand-off through a function, handing to the C boundary) see
[§7.1](#71-borrow-view-pass-through-matrix); this table does not repeat that matrix.

## 7. Honest residual-risk list (what Ct does not stop)

Ct's guardrail level is "much stricter than C, looser than Rust". The following residuals
**exist, have contract clauses and runtime backstops, but the compiler does not stop them**:

| Residual | Consequence | Defence |
| --- | --- | --- |
| Reference cycles (A holds B, B holds A) | Silent leak, no warning | Documentation contract "cycles are the author's responsibility"; direct cycles get a lint; `--debug-leaks` is **not implemented yet**, and even in future it would only report unpaired counts |
| A `Str` view outliving its owner (returning a local view, a direct `String` temporary, a field temporary, a hand-off through a function) | Dangling read, UB | Returning a local view and a direct `String` temporary get a **warning** (since v0.88.2, `borrowed 'Str' view escapes`; `ct check` raises it to an error, see [SH-106（中文）](../issues/selfhost/sh106-str-view-escape-no-lint.md)); **field temporaries are not covered yet (zero warnings)**; hand-offs through a function still rely on the contract plus ASan; `T[]` slices get a `slice escape` warning |
| Sharing a handle across threads | Data race (non-atomic refcount) | Contract "handles are not atomic" + TSan (nightly / Linux, a separate gate); synchronise with atomics yourself when needed |
| ADT owning payloads (`String` / `Box` / `Vec` / nested ADT) | A missed retain on construction/copy/binding causes a dangling pointer or double free | The compiler generates shallow-shared `T_retain`/`T_release`; released once at scope exit (LANG-29 S2 / B3); a bare `Str` payload is a hard error |
| `String` / `Box<T>` / `Vec<T>` / `Map<K,V>` fields (host has no `use Drop`, or has an explicit `impl Drop`) | Leak | Host `use Drop` with no explicit impl → field glue (containers cascade to elements); otherwise an explicit `release()` |
| `Vec<T>` / `Map<K,V>` in global position, container pointer/array fields | No scope exit or no single handle → leak | An explicit `release()`, or handling by a protocol / destructor path |
| Passing runtime text to `printf` as a format string | `%n` can write memory, format directives get interpreted | Use it only with a constant format string; for untrusted text use `print()` / `println()` / `write()` / `puts()` ([§4.78](language-spec.en.md)) |
| Public unsafe constructors (`Str.from_char_str`, `Str.from_bytes`, `char *.to_str()`, `Vec::from`) | Can bypass borrow/ownership checks and produce a dangling view or a mismatched length | Use only when you know the lifetime of `ptr` / `len` relative to the owner; prefer safe entries such as `as_str()` / `push` |
| All the classic bugs of own pointers in the escape layer | Leak / dangling / double free | Leak warnings (conservative, not guaranteed); ASan |

### 7.1 Borrow-view pass-through matrix

`Str` / `U16Str` / `T[]` are borrow views; the table lists, for **every pass-through path**,
whether Ct warns, hard-errors or does not analyse, so that "no warning" is not misread as "safe".
The probes and the contract share one source; a new shape must add a row here.

| Pass-through path | Ct behaviour | Basis / probe |
| --- | --- | --- |
| Returning a `Str` view of a local owner | warning (`ct check` raises it to an error) | `test/ast/p106_str_escape.sh` |
| Taking a view from a direct `String` temporary, then returning / storing it | warning (same lint) | `test/ast/p106_str_escape.sh` |
| Taking a view from a field temporary (`make().name.as_str()`) | not analysed (`ct build` / `ct check` both report zero warnings); rely on the §3.4 discipline | not covered yet |
| Binding a local `Str`, then returning it | warning (propagated by the same lint) | `test/ast/p106_str_escape.sh` |
| Borrowing as a function parameter | allowed (ownership unchanged) | positive case in `test/ast/p106_str_escape.sh` |
| Storing into an ordinary field | hard error (a borrow view cannot enter a non-view position) | `test/ast/p81_box/neg_field_str.ct` |
| Storing into a global / `static` | compiles, but it is only a view (the owner must outlive it); warns for non-immortal sources | `test/ast/lang22_str_store.sh` |
| `Vec<Str>` / `Option<Str>` | allowed to store a view; non-immortal sources already warn (v1.2; `ct check` raises it to an error) | `test/ast/lang22_str_store.sh` |
| ADT payload | hard error (a bare `Str`; store a `String` and call `as_str()` when needed) | `test/ast/lang22_str_store.sh` |
| `Map` key | hard error (keys must be immortal) | `test/ast/241_map_str_key` |
| Hand-off through a function (parameter in, returned from another function) | not analysed; contract + ASan | this section, §7, `SH-106` |
| Handing to the C boundary | only an explicit exit through `to_char_str(buf, cap)`; passing `.data` directly is a hard error | `test/ast/p80_cstr` |

**Remember that this list is not a defect disclosure but a price tag** — it is the final
instalment on the complexity saved by "no GC, no borrow checker". Every item has one more line of
defence than the corresponding C risk, but none is free.

### 7.2 How to read error strategies (for C readers)

Ct **does not unify the error model**: each layer picks a strategy based on whether execution can
continue after the failure. When reading generated C or embedding Ct, identify the layer first; do
not apply one strategy to every API, and do not read `abort` as "missing error handling".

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
Does the data need to outlive this line?  Yes → String / Box / Vec
                                          No  → Str / slice
Made in the function → send it out as String; just passing through → hand it on as Str
Bind the owner first, then take the view; the owner must not die before the view is done
Keep pointers mostly in shims and registers; in application code think Str / slice / Box first
The compiler retains/releases ADT payloads; do not release twice
Holding each other leaks — that is the one to remember
```

## 9. One-page summary

**A C programmer needs only three steps to move to Ct's mental model:**

1. **Hand the freeing responsibility upward**: `malloc`/`free`, `strlen`, deep-copy conventions
   → the handle protocol does it automatically (locals/parameters automatic; fields, globals and
   ADT owning payloads still need you to close them out).
2. **Write ownership into the type**: "who owns this" is no longer a comment or a review topic but
   `String` vs `Str`, field whitelists, `Map` key restrictions and lints — the compiler guards the
   boundary.
3. **Optimise on evidence**: the §5 list is ordered by payoff, and every item can say "what it
   saves and what it costs".

You no longer need to "stay alert at all times" — that is how C works. Ct works like this: **the
defaults are safe; to go faster you learn the rules; to understand most deeply you can always drop
to the pointer layer.** Which tier you choose is up to you; every tier has guardrails, and that is
the promise — but the positions of the guardrails are defined by this document and
[language-spec](language-spec.en.md); do not assume the compiler does something it does not do.

## 10. C interop: the shim contract and the semantics matrix

Before writing a shim (`<base>.shim.h` / `<base>.shim.c`) or working on bare metal, read the
[C Shim contract](c-shim-contract.en.md): files and naming, ownership, error codes, ISR/task
contexts, the ABI, and the five hard clauses of DMA's "commit transfers ownership, completion
returns it". It states **author obligations**, not a new language feature.

To decide "which path does this C spelling take in Ct", consult the
[C Interop Semantics Matrix](c-interop-semantics-matrix.en.md): every row has four columns giving
the Ct behaviour, the boundary (pass-through · strict forbidden · shim), and the authoritative
section plus evidence. The matrix is an appendix to this document; it only indexes
[language-spec](language-spec.en.md) and does not create a second specification.

One-line reminder: **application code has no place for `#include` / `extern` / function-like
macros; they appear only in `.m.ct`, shims and `#ct-raw`.**

If you receive compiler-generated C (rather than a shim), first tell the two surfaces apart:
`--emit-c` and the intermediate C from a default `ct build` are **self-consumption products**,
pruned to the entry point's reachable set, so their symbols change with the program; only the
`.abi.h` + archive from `--lib` is the **contract surface**, full and stable. See
[package-guide §5.1](package-guide.en.md#5-c-abi-static-libraries-ct-build---lib) for the table and
rationale.
