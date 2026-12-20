# Ct idiom priorities (idioms)

> English · [中文](idioms.md)

> Chinese is normative. This English mirror is informative only; where the two differ, the
> Chinese text wins.
>
> **Positioning**: what to choose and what to prefer, not a syntax manual. Grammar and semantics
> are governed by [language-spec](language-spec.en.md); the migration mental model for C
> programmers is in [guide-for-c-programmers](guide-for-c-programmers.en.md).
>
> **Applies to**: the current mainline **ct-ast** (for the actual version run `ct -v`).
>
> **v1.2 new-feature entry points**: constant-key folding I1 (§7), interface-value subscript I2
> (§7), `print` / `println` (§1); the quick-reference rows are in §11, briefing items 11–12.
>
> **Sync gate**: every numbered claim in the briefing appendix carries a `§N`, and `check-docs`
> verifies that the section number exists in the specification. The briefing is the compressed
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
4. **String output prefers `print()` / `println()`** (LANG-52: the data channel, zero shim, zero
   heap allocation): they write bytes only, so `%` and an embedded `\0` are data and untrusted
   text is safe. Use `printf(...)` explicitly when C formatting is needed (the receiver is the
   format string, no automatic newline, `%n` can write memory, so use it only with a constant
   format string); `write()` / `puts()` are aliases of the data channel
   ([§4.78](language-spec.en.md)). Use `to_char_str(buf, cap)` only when handing a string to C's `%s` or a C
   parameter — it allocates and the caller owns the `free`, and `.data` has no NUL-termination
   guarantee ([§4.70](language-spec.en.md)).

## 2. Ownership: first ask "who frees it"

| Position | Rule | Basis |
| --- | --- | --- |
| Local / parameter | `String` retains / releases automatically; `Box<T>` goes through explicit `retain` / `release` | §4.70, D-016 |
| `String` / `Box` field | Host has `use Drop` and **no explicit `impl Drop`** → the compiler generates field glue; write an explicit impl and the glue disappears, leaving the author responsible | §4.70, D-016 |
| `Vec<T>` / `Map<K,V>` value field | Host has `use Drop` and no explicit `impl Drop` → container cascade glue (per-field `h != 0` guard, elements go through `__ct_elem_release`); an explicit impl, or a host without `use Drop`, needs an explicit `release()` from the author | §4.56, §4.70 |
| Global | No scope exit, so an explicit `release()` | §4.70 |
| ADT payload | An owning payload is shallow-shared through retain/release: construction, copy, by-value arguments, `match` binding and `return` each take one reference, and scope exit plus the last value release it; a bare `Str` cannot be a payload (declaring one is a hard error) | §4.73 |
| Reference cycle | The author's responsibility; a direct cycle gets a compile-time warning, not detection | §4.72 |

## 3. Strings: `String` owns, `Str` borrows

**There is only one rule**: does this data still need to be alive after this line → `String`;
just looking at it → `Str`.

- Literals / the empty string live in an immortal read-only block; `String s = "x";` binds the
  immortal block directly and `release()` is a no-op.
- `Str` is a `{ptr,len}` view: it **cannot be a struct field, a `Map` key or an ADT payload**
  (hard error); `Vec<Str>`, `Option<Str>` and a global `Str` compile, but they store a view, so
  the owner must die before the container ([§4.70](language-spec.en.md)). Storing a non-immortal
  source in those positions warns from v1.1 on (`ct check` makes it an error); immortal literals
  and views of parameters / globals / `self` do not warn (LANG-22). An ADT payload accepts only
  owning types (such as `String`); take a view with `as_str()`.
- For an independent copy use `s.to_string()`; `char *` has no `to_string`, so turn it into a
  `String` / `Str` first.
- `char *` methods (`length` / `len` / `to_int` / `starts_with`) come from the built-in layer
  `core::CharStr` and need **no import** (LANG-33 / D-036). std 0.20.0 still carries
  `std::str::CharStr`; during migration core wins a name clash and prints one warning, and
  std 0.21.0 deletes the package unit.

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
- `out` has definite-assignment analysis; owning arguments (`String` / `Str` / `Box` / `Vec` /
  `Map`) must be initialised first ([§4.68](language-spec.en.md)).
- `ref` / `out` **carry no lifetime guarantee**: the reference may be stored or passed to a
  longer-lived position, relying on the contract and a direct lint ([§4.68](language-spec.en.md)
  escape contract, J-4b).

## 6. Errors: `Result<T,E>` + `?` + `errdefer`

- A fallible operation uses `Result<T, E>` plus the postfix `?`; the error exit uses
  `return err:`; cleanup uses `errdefer` ([§4.62](language-spec.en.md),
  [§4.58](language-spec.en.md)).
- Do not use "error code + `goto` cleanup"; do not fake errors with sentinel values.
- `?` is available only when the enclosing function returns a `Result`; `?:` and the ternary
  disambiguation follow §4.62.

## 7. Polymorphic data: `enum` payload + `match`

- A member with a parenthesised payload makes the `enum` an ADT; `match` has statement and
  expression forms, branch bodies need braces, and there is no fallthrough
  ([§4.73](language-spec.en.md)).
- You must cover every variant, or write a final `_`; a `_` after full coverage is only flagged
  as "redundant" by the `--types` check (`ct check --types`), not by a default build.
- **An ADT payload has glue**: owning handles are shallow-shared through retain/release;
  construction, copy, by-value arguments, `match` binding and `return` each take one reference,
  and scope exit plus the last value release it (LANG-29 S2 / B3).
- An expression-form arm writes `=> expr` or `yield expr;` inside a block, and the value arms
  must share one type; `yield` is valid only inside an arm block (LANG-29 S4 / B5).
- Counts grow on demand: the fixed caps on ADTs / variants / payloads are retired, and counts
  double from the initial value up to `CAP_LIMIT` = 65536; generic ADTs are supported from
  `v1-PH-2` S6 on; literal / nested / struct / or / guard patterns are supported from S4–S5 on,
  and guards do not count towards exhaustiveness. Samples are `examples/67`–`69`.
- **Constant-key folding (I1)**: on a non-pointer user-struct value, `p["x"]` folds to `p.x` at
  compile time when the key names a field; a field and a `get` living side by side is an
  ambiguity hard error, and an unknown field lists only field candidates. Only the read form
  folds; the write form still goes through `set` ([§4.79](language-spec.en.md)).
- **Interface subscript (I2)**: after a trait's `get` / `set` methods are marked `index`, the
  interface value's `s[k]` / `s[k] = v` reuses the existing get / set vtable slots, adding none;
  concrete types still only accept inherent `impl` ([§4.80](language-spec.en.md)).

## 8. Iteration: the implicit bindings of `foreach`

- Bound implicitly inside the block, **not a header list**: the correct form is
  `foreach (v) { … i … item … }`; `{ i, item; }` is just a comma expression.
- Arrays and `Vec`: both `item` (a value copy) and the read-only `i` are bound; `i` never writes
  back to the container.
- `Map`: **only `item` is bound**, accessed as `item.key` / `item.value`; there is no `i`
  ([§4.49](language-spec.en.md)).

## 9. Heap and pointers

- A single heap object uses `Box<T> p = new T { … };`: a 16-byte handle plus an 8-byte
  `{refs,aux}` header; `p.f` dereferences automatically; `at()` is a borrow view that dies with
  `release()` ([§4.71](language-spec.en.md)).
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
| String output | `print` / `println` (constant format string) | passing untrusted text or `%`-bearing data as a format string (use `write()` / `puts()`) | §4.78 |
| Array parameter | `T[]` | `T *a, int n`; a `T a[]` parameter | §4.69 |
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
You are a coding assistant for Ct (a source-to-source compiler to C). Ct conventions:

1. Ct is a language built on top of C; C's expressions, statements and type core work as written. Since v1.0 it no longer calls itself a C superset. Four deviations: new is a context keyword (int new; is still legal); T a[] is deprecated only in parameters/fields/uninitialised declarations; the bare type of a string literal is still char *; String/Str need to_char_str(buf, cap) when passed to printf. §1.2
2. Ownership layers: locals/parameters retain/release automatically (String); String/Box/Vec/Map fields get automatic glue when the host has use Drop and no explicit impl (containers cascade to elements); container fields with an explicit impl, and globals, are the author's responsibility; an ADT owning payload is shallow-shared via retain/release — construction, copy, by-value arguments, return and match binding each retain, and scope exit plus the last value release; reference cycles still leak. §4.56 §4.70 §4.72 §4.73
3. Str is a borrow view: it cannot be a struct field, a Map key or an ADT payload; Vec<Str>/Option<Str>/globals compile but store a view; an ADT payload accepts only owning types (a bare Str is a hard error at declaration); literal constant tables are safe, non-immortal sources are risky. §4.70 §4.73
4. Initialise String directly from a literal; char * methods come from the built-in layer core::CharStr and need no import (LANG-33 / D-036). §4.81
5. Pass arrays as T[], not int *a, int n; a T a[] parameter/field is deprecated. §4.69
6. Use Result<T,E> + ? + errdefer for fallible operations, not error codes + goto. §4.62 §4.58
7. Use enum + match (exhaustive) for polymorphic data, not int kind + switch; the ADT payload is shallow-shared via retain/release and released automatically at scope exit. §4.73
8. Iterate with foreach(item); arrays/Vec also bind a block-local read-only i, and Map exposes only item.key / item.value (no i). §4.49
9. Use Box<T> = new T { ... } for a single heap object; pointers mainly live in shims/hardware/the escape layer, but they are legal. §4.71
10. Leaks warn by default; only ct.pkg's leaks=error upgrades them; the one-line dynamic-dispatch chain has worked since SH-110 (each hop is passed on when the method result can be materialised), and static host chains work too. §4.72
11. Constant-key folding (I1): on a non-pointer user-struct value with a literal key, p["x"] folds to p.x at compile time; a field and get coexisting is ambiguous, and the write form does not fold. §4.79
12. Interface subscript (I2): after a trait's get / set are marked index, the interface value's s[k] / s[k] = v reuses the existing slots; concrete types still only accept inherent impl. §4.80
```
