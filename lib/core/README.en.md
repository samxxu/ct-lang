# lib/core — built-in container layer (shipped with the compiler)

> Former name `lib/std` (DOC-87 Stage 1, migrated 2026-11-22; the old path and `CT_STD_DIR`
> resolve only inside a one-MINOR compatibility window and print a deprecation warning when hit).

> English · [中文](README.md)

> Chinese is normative. Scope and criteria are in
> [phase29.md（中文）](../../docs/phases/v0-PH-29/card.md) §2.7 and
> [language-spec §4.51](../../docs/language-spec.en.md).

## What this is

`lib/core/` **carries only the built-in `Vec` / `Map` (including `MapEntry`), `Option` / `Result`
and `String` / `Str` (including the UTF-16 pair), together with their direct dependencies**; it is
not a new home for the whole `std`. The remaining modules such as `io` / `math` are still provided
by the ct-pkg package `std`, and this directory neither copies nor mirrors them. The `char *`
mapping layer `core::CharStr` has moved into this directory with LANG-33 / D-036 (S2); ct-pkg's
`std::str::CharStr` is removed in std 0.21.0, and during the migration core wins with one warning
per D-036 D4.

The built-in layer consists of **eight `.h.ct` units plus one `.m.ct` mapping unit** (the first
eight date from SH-120; LANG-33 adds the ninth): `Vec.h.ct` (containers, including `Map` /
`MapEntry`), `Option.h.ct` (Phase 34), `Result.h.ct` (Phase 34), `Str.h.ct` (the borrow view
`Str`), `String.h.ct` (the owning handle `String` + the auxiliary record `ct_str_hdr`),
`utf16/U16Str.h.ct` (the borrow view `U16Str`), `utf16/U16String.h.ct` (the owning handle
`U16String`), `Box.h.ct` (Phase 81: the `Box<T>` single-object owning handle + `new` / `of`), and
`CharStr.m.ct` (37 host-mapping methods for `char *`). The eight `.h.ct` units are the units that
**both compile mode** and **`ct build`** pre-resolve automatically: `ct file.ct -o file.c` splices
them before the user program, while `ct build` has them participate in emission as independent
units; neither form **needs an import** or a `ct get`. The `.m.ct` unit is loaded only through the
nine-slot table of `ct build` / `ct check` and does not participate in `ct compile` (D-036 U4);
the source-level namespace is `core` (the U16 pair is `core::utf16`), and C symbols keep their root
spelling inside the compatibility window (see the next section).

Unit dependencies are one-way (acyclic): `Str` / `U16Str` are leaves (no import, no owning return
type); `String → Str`; `U16String → String / Str / U16Str`. `Str.to_string` / `Str.concat` sit with
`String` in `String.h.ct`; `U16Str.to_string` / `U16Str.to_utf8` and the cross-encoding
`String::from_utf16` / `String.to_utf16` sit in `utf16/U16String.h.ct`. The compiler pre-resolves in
the order `Vec, Option, Result, Str, String, U16Str, U16String, Box, CharStr.m.ct` and
automatically includes each built-in unit's headers in the others; this order is the DAG's
topological order. `CharStr.m.ct` has no `.shim.h` of its own: its prologue includes `Str.shim.h`
directly and shares one C base with `Str`: `print` / `println` are the data channel (`fwrite` /
`fputc`; `char *` uses `fputs` / `fprintf`), `CharStr.printf` maps directly to C `printf`;
`Str` / `String` have no `printf` member (formatting uses template `.format()`), and templates
reach the low-level `ct_str_emit` sink through `ct_str_emit_raw` (the constant `"%.*s"`, so data
never enters the format string). The remaining shared primitives are
`ct_str_len` / `ct_str_find_n` / `ct_str_compare_n`. `ct_str_emit_cstr` / `ct_str_write_cstr` were
deleted in LANG-52 ([spec §4.78](../../docs/language-spec.en.md)). The base is header-only
`static inline`, so two shims can coexist in one TU.

## Namespaces (DOC-87 Stage 2)

The six UTF-8/container units declare `namespace core;`, and the UTF-16 pair declares
`namespace core::utf16;` (the directory `lib/core/utf16/` agrees with the namespace). The
**canonical spellings** in source are `core::Vec` / `core::Map` / `core::MapEntry` /
`core::Option` / `core::Result` / `core::String` / `core::Str` / `core::utf16::U16String` /
`core::utf16::U16Str` / `core::Box`. Root spellings remain usable inside a one-MINOR
compatibility window and do not warn at this stage.

- **Generated output**: inside the compatibility window `core::` is a source-level namespace
  alias, and the built-in layer's C symbols keep their root spelling (`Vec_int` / `String` /
  `Box_P`), so there is no ABI, `--emit-model` or golden change; the old→new symbol map is the
  identity map. Rewriting C names with a `core_` prefix is a separate issue.
- **No overlap with the std package**: the external ct-pkg `std` still owns `std::*` (`std::io` /
  `std::fs` and so on), and `core::*` does not shadow them. The one exception is
  `std::str::CharStr` during the migration window: it has the same name and host as core's
  `CharStr`, core wins per D-036 D4 and prints one warning, and after std 0.21.0 deletes that unit
  only core's copy remains.
- **Not a reserved keyword**: a user's own `namespace core` (§4.10) is unaffected.

### The string family (LANG-33 / D-036)

| Type | Shape | Length / bytes written | Ownership |
| --- | --- | --- | --- |
| `char *` | a C byte string (host mapping `core::CharStr`) | `length()` / `len()` by NUL; `print(...)` passes the format through and stops at `\0` | zero import; 37 methods, zero heap allocation |
| `Str` | a borrow view (`const char *ptr` + `int len`) | the `len` field; `print(...)` treats `ptr` + `len` as the format string and truncates at the first `\0` | `Str.h.ct`, no Drop |
| `String` | an owning handle (16 bytes, refcounted) | `as_str()` / `concat()` go through `Str` | `String.h.ct`, `release()` |
| `U16Str` / `U16String` | the UTF-16 borrow / owning pair | no `ct_str_*` base (`uint16_t`) | `utf16/`, explicit factories only |

`Str` / `String` / `CharStr` have **exactly the same** `print(...)` / `println(...)` semantics
(LANG-35): the receiver is a C format string, arguments go through `vfprintf`, zero arguments
outputs the receiver itself, `%` is interpreted as `printf` does, and `println` adds only one
`\n`. A length-prefixed view is first copied into a NUL-terminated format string, so an embedded
`\0` truncates at the first one exactly as with `char *` (`"a\0b"` prints only `a`, but `len` is
still 3). `compare` / `str_compare` both use unsigned byte order. Template literals are a
different path: only `.format()` on a literal receiver parses braces and returns a new owning
`String` (LANG-37; spec §4.82), and `print` / `println` no longer parse templates. Pure writes use
`print_to(void *out)` / `println_to(void *out)` (no `%` parsing; all three of `Str` / `String` /
`CharStr` have them), plus the stdout-only `write()` / `puts()` convenience methods (F20/SEC-26:
raw bytes, `%n` is never a format directive, an embedded `\0` is data). The receiver of
`print` / `println` is a format string, so **do not** hand them untrusted text. For a `Str` view use `as_str()`; for a
NUL-terminated C buffer use `to_char_str(buf, cap)` (`char *.to_str()` is the SH-150
compatibility spelling); for an independent owning copy use `to_string()` /
`concat()`.

### SH-120: the U16 public-name migration (a breaking rename with a compatibility window)

SH-120 split the former single `Str.h.ct` into four single-primary-type units, with the U16 pair
moving into `lib/core/utf16/`:

| Old | New (canonical) | Still usable in the compatibility window |
| --- | --- | --- |
| `U16String` inside `lib/core/Str.h.ct` | `core::utf16::U16String` | bare `U16String`, `core::U16String` |
| the same file's `U16Str` | `core::utf16::U16Str` | bare `U16Str`, `core::U16Str` |
| `String` / `Str` | `core::String` / `core::Str` (unchanged) | bare spellings (unchanged) |

- **Source level**: the type spellings `core::utf16::U16String u` / `core::utf16::U16Str v` are
  usable; factories are written `U16String::from_utf8(Str)`.
- **C symbols unchanged**: the `lib/core` path performs no namespace rewriting inside the
  compatibility window, and C names remain the root spellings (`U16String` /
  `U16String_from_utf8`), so there is no ABI / `--emit-model` / golden change.
- **Build output**: the four C units of `ct build` are `String.c` / `Str.c` / `U16String.c` /
  `U16Str.c`. The `String` unit's header is written `String_.h` (not `String.h`): on a
  case-insensitive file system `-I <outdir>` would let `#include <string.h>` hit `String.h`, and
  `String_.h` guarantees that libc's `string.h` is always the real one.
- **A type alias is not viable; the compatibility plan is the namespace-omission window**: the
  language has no user-level `typedef`-style type alias that could bind `core::U16String` to
  `core::utf16::U16String` (`typedef` can only give a new name to an already-resolved type; it
  does not change how a reserved name resolves). Compatibility is therefore provided by the same
  MINOR window as DOC-87: built-in units under `lib/core/**` do not rewrite namespaces at the
  source level, `U16String` / `core::U16String` / `core::utf16::U16String` resolve to the same
  root symbol, and C names and the ABI are unchanged. Closing the window and deleting the old
  aliases is a separate issue.
- **Migration action**: old source needs **no change** to keep compiling inside the compatibility
  window; to migrate to canonical spellings, write the type names as
  `core::utf16::U16String` / `core::utf16::U16Str`, or keep the bare names.

## Built-in traits (LANG-23)

The top of `Vec.h.ct` has the **visible declarations** of `Drop` / `Handback`:

```ct
pub trait Drop { void drop(); }
pub trait Handback { void handback(); }
```

They are reserved-name built-in traits: recognised by name at compile time, with no vtable /
vptr, not counted in `MAX_TRAITS`, and user units must not redeclare them. The declarations serve
only as contract and editor navigation; `use Drop` / `impl Drop` behaviour and the generated C
are unchanged. `AutoDrop` is the automatic-release mechanism of `own`, **not a trait**, and this
directory does not declare it.

## Reserved names

| Name | Meaning |
| --- | --- |
| `Vec` | `Vec<T>`, a dynamic array |
| `Map` | `Map<K, V>`, a map iterated in insertion order |
| `MapEntry` | `MapEntry<K, V>`, the type of `foreach`'s `item` (`key` / `value` fields) |
| `Option` | `Option<T>`, a `has` + `value` tagged structure (Phase 34) |
| `Result` | `Result<T, E>`, an `ok` + `value` + `err` tagged structure (Phase 34) |
| `String` / `Str` | `String`, a 16-byte owning handle (`char *ptr` + `int len`); `Str` is a borrow view with the same layout (`const char *ptr`; LANG-47) |
| `U16String` / `U16Str` | the UTF-16 owning / borrow pair (`uint16_t *ptr` + `int len`), explicit factories only (Phase 80); canonical names `core::utf16::U16String` / `core::utf16::U16Str` (SH-120) |

These spellings are compiler reserved names, and user structs must not take them; the compiler's
own module table has been renamed to `MapTable` (`frontend/module/MapTable.h.ct`). They have no
module-path aliases such as `std::vec::Vec` / `std::map::Map`: the built-in layer is a set of
pre-resolved units, not part of the `std` package.

**Upgrading from the old `std` package**: before Phase 29 `Vec` / `Map` were provided by `vec.ct` /
`map.ct` of `ct-pkg/std`, and projects usually wrote `import std::vec` / `import std::map`. After
the built-in layer takes effect these spellings became reserved names, and the old package's
declarations hit `'Vec' is a built-in type and cannot be redeclared`. The fix: upgrade the `std`
package to a version that deletes the container chapters, or delete `import std::vec` /
`import std::map` and the local copies from the project; the container API is the same as the old
package's.

## Naming

The built-in layer follows [language-spec §5.1](../../docs/language-spec.en.md): functions /
methods are `snake_case` starting with an action verb, types are `PascalCase`, and lowerCamelCase
is used nowhere; libc direct mappings (`printf`, `puts`, etc.) keep their original names.
`Vec.len` / `has` / `at`, `Map.len` / `has` and `core::CharStr.len` / `length` are existing
reserved names and are not renamed because of that clause; the reserved-name exemption waives only
"starts with a verb", not lowerCamelCase. `Str` has only the field `len` and the free function
`str_len`, **no `len` method**, so it is not on the reserved-name list; `CharStr`'s `len` is a
mapping method and differs from a field.

## Semantics

- **Move semantics + explicit `retain()`**: direct copying between variables is a hard error;
  initialising/assigning from a function call counts as a transfer; `release()` decrements the
  reference count and invalidates that handle, and **a second `release` on the same handle is a
  hard error** (`abort`) — even when a sibling handle produced by `retain` still holds the shared
  buffer, it is not a silent no-op or a second decrement.
- **No automatic destruction (of the container itself)**: the `Vec` / `Map` templates themselves
  do not `use Drop` and will not free on a single copy; when a host struct declares `use Drop`
  with no explicit `impl Drop`, the field glue calls that field's `release()` per LANG-27 and
  releases elements cascadingly. `own` / `borrow` cannot go into containers.
- **Aggregate elements (LANG-36)**: an element type may be a by-value aggregate carrying owning
  fields — `String` / `U16String` fields, by-value containers / `Box` / owning ADTs / nested
  aggregates of the same kind; ordinary generic struct instances such as `Option<String>` apply
  too. When the element type declares its own `retain` / `release` pair the container glue binds
  to it; otherwise the compiler writes `<Inst>__elem_retain` / `<Inst>__elem_release` field by
  field. `push` / `set` / `put` retain, `pop` hands the container's own reference to the caller
  (the caller releases it), `get` / `at` / `entry` / `foreach` are borrows (do not release), and
  `release()` releases every element. Copying a whole struct as an alias is still a hard error
  `E-LANG-001` (`b = a`, the declaration initialiser `N b = a`, an assignment-form `for`
  initialiser, member / deref targets, conditional / comma right-hand sides `c ? a : b` /
  `(a, b)`, and a whole-struct `return` from a parameter / global / field / deref / index place;
  the only exemption is the instance method body of a built-in `Vec` / `Map` — scoped per method
  body, not spread to the rest of the unit or to later units — never a user generic instance; a
  local `return` is a move, and an arm of a conditional / comma does not get that move).
- **`Map` insertion order**: compact entries + left-shift on removal; growth does not change the
  order, so goldens are stable.
- **`Map` keys**: the allowlist is `int` / `long` / `char *` / `Str`, enforced by the compiler at
  the type argument (L29-8 / L47-1). `int` / `long` compare the key's bytes, `char *` goes
  through `strcmp`, and `Str` compares exactly that many bytes via `len` plus `memcmp` (an
  embedded `\0` is data and does not collide); the three implementations are
  `impl<K, V> Map<K, V>`, `impl<V> Map<char *, V>` and `impl<V> Map<Str, V>`, and they do not
  judge the key kind by `sizeof` (`long` and a pointer are the same width on 64-bit).
  **`Str` keys are deep-copied on `put`** (`str_from_len`), and the entry's `release` / `remove` /
  overwrite each release once; `char *` keys still **borrow** the caller's pointer, and its
  lifetime is the caller's responsibility (D47-3′).
- **`Map`'s `foreach` keys**: the `Str` key exposed by `foreach` is a **borrow** (the entry still
  owns it); **do not release the key**, otherwise it double-frees together with the entry's release
  (D47-6). Use it read-only, or `retain()` an independent copy first.
- **Access contract (Phase 50)**: the signatures and zero-value/`0` semantics of `Vec::get(i)` /
  `Map::get(k)` are **unchanged** (D50-1). The parallel entries are `Vec::has(i)`,
  `Vec::at(i) -> T *` and `Map::has(k)` (added for all three key implementations `int` / `char *` /
  `Str`). `has` answers only "is it there", `at` returns `0` on a miss and a **borrow pointer** on
  a hit — it copies no element and adds no reference (D50-2/D50-3). The borrow pointer becomes
  invalid after the container is modified or `release`d, and the caller **must not release** it;
  the container prefers the element's own `retain`/`release` protocol and the compiler writes
  field-wise glue when the element states no such pair, and `release` frees only the container's
  own reference, with no extra recursive release.
- **`Map::entry(i)`**: returns the `i`-th entry in **insertion order** in `O(1)`; the result is a
  **borrow view** of `MapEntry<K,V>` (no retain; invalidated after the container is modified or
  `release`d, and it **must not be released**); an out-of-range index or an empty map returns a
  zero entry (`key` / `value` are zero values) instead of aborting. It differs from the keyed
  `get(k)` / `at(k)`; the `Vec` counterpart is `get(i)` (value) / `at(i)` (pointer). Minimal use:
  `Map<String,int> m = {}; Str k = "k"; m.put(k, 1); printf("%d\n", m.entry(0).value);`.
- **Construction entry**: `static Vec<T> from(T *items, int n)` in `impl<T> Vec<T>` is the only
  construction path that reads the `Vec` layout; the compiler's range-initializer sugar only
  lowers to `Vec_<enc>_from((T[n]){ … }, n)` and knows neither `ct_buf` nor the fields
  (phase29 §11). Source code may also write `Vec<int>::from(arr, n)` directly.
- **`foreach`**: `Vec` / `Map` go through `len` + `get` / `entry`; `item` is a by-value copy, `i` is
  read-only and meaningful only for `Vec` / arrays, and using `i` inside a `Map` body is a hard
  error (L29-18).
- **`Option` / `Result` (Phase 34)**: both are ordinary generic structs, not compiler branches.
  Construct with literals `{ 1, v }` / `{ 0 }` (`Result` is `{ 1, v, 0 }` / `{ 0, 0, e }`);
  queries and extraction are inherent methods (`is_some` / `is_none` / `unwrap_or` / `unwrap` /
  `set` / `clear`; `Result` is `is_ok` / `is_err` / `unwrap_or` / `unwrap_err_or` / `unwrap` /
  `unwrap_err` / `set_ok` / `set_err`). `unwrap` / `unwrap_err` `abort` on the error side rather
  than returning a zero value. Payloads are copied by value and `release` is a no-op; `?` /
  pattern matching / automatic payload release belong to later stages (D34-8). When an argument is
  a struct of the consuming unit, the layout and methods are emitted in the consumer, and this
  directory's header keeps only a forward declaration.
- **`String` / `Str` (Phase 80 / D-013)**: `String` owns `char *ptr` and the byte count `len`;
  `Str`'s `ptr` is `const char *` (LANG-47; the borrow view is read-only and the layout is also 16
  bytes), and `String -> Str` narrows to the read-only view through `as_str()` / `get()` /
  `byte_slice()`. The 8-byte
  `struct ct_str_hdr { int refs; int aux; }` sits at `ptr - 8`, and `refs = -1` means immortal
  (literals / empty string, `release` is a no-op). `String` is immutable: `s[i]` is a read-only
  single-codepoint `Str`, writing is a hard error; `.data` is a read-only raw view (`const char *`,
  not guaranteed NUL-terminated, subscript only), and `to_char_str(buf, cap)` is the only C
  boundary exit.
  Explicit protocol `copy` / `retain` / `release`; `Vec` / `Map` insertion retains automatically
  through element glue; the automatic half of D-013 §3 (SH-102, v0.80.1): retain at by-value
  parameter entry, release at the callee's exits, retain on field assignment / non-local owning
  `return`, local handles `return` as a move, reassignment retains the new value first and then
  releases the old one, and scope exit releases owning locals; borrow views (`Vec.get` /
  `Map.get` results) neither retain nor release. `U16String` / `U16Str` are isomorphic, and the
  UTF-16 payload header is computed 8 bytes back from `char *`. `Map<String,V>`'s key block
  deep-copies a borrowed key on `put`; `Map<Str,V>` is a storage location that the type checker
  rejects.
- **`Str` factories (CORE-STR / SH-150)**: `Str::from_char_str(const char *p)` (NUL-terminated; a
  NULL `p` normalises to the empty view), `Str::from_bytes(const char *p, int len)` (explicit
  length, an embedded `\0` is data; a NULL `p` or `len < 0` normalises to the empty view), and
  `char *.as_str()` (the same factory as `from_char_str`; `char *.to_str()` is the SH-150
  compatibility spelling). All three borrow only -- no copy, no
  allocation; the view must not outlive the source, so use `.to_string()` for an owning copy.
  Consumers must not spell the length view by hand.
- **The old owning `Str` is deleted (Phase 80 S5b)**: the `lib/core/StrLegacy.h.ct` and
  `namespace std::str` compatibility units were removed, the old spellings no longer resolve, and
  in-repo consumers have migrated to `String` / `Str`.

## Migration and rollback (DOC-87 Stage 1)

- New code uses `CT_CORE_DIR=<repo>/lib/core`; the old `CT_STD_DIR` is still read for one MINOR
  compatibility window and every process prints
  `warning: CT_STD_DIR is deprecated; use CT_CORE_DIR`.
- Lookup order: `CT_CORE_DIR` (authoritative) → `CT_STD_DIR` (deprecated, warning) → `./lib/core`
  → the input's sibling `../lib/core` → the old `./lib/std` / input sibling (DOC-87 migration
  fallback; warning when hit). `CT_CORE_DIR` pointing at a missing directory is a **hard error**
  (`CT_CORE_DIR points to a missing directory: <dir>`), with no silent fallback.
- The variable value points at **the directory containing `Vec.h.ct`**; `--freestanding` does not
  load the built-in layer and is unaffected.
- **Rollback**: Stage 1 is a single commit (directory `git mv`, loader lookup, scripts and active
  documentation move together). `git revert` that commit restores `lib/std` and the old lookup
  (migration rollback), and `CT_CORE_DIR` disappears with it; no tag is needed and history is not
  rewritten.
- One MINOR later, delete the old path/variable and open a separate cleanup issue (not folded into
  DOC-87 Stage 1).

## Version alignment

The version of the built-in container API = the compiler version (this entry follows `ct -v`); the
remaining modules of `ct-pkg/std` keep their own package versions. The two implementations must not
coexist: this directory is the single source.

## ct-pkg-side removal list (cross-repo, not executed this round)

After authorisation from the ct-pkg repository, complete in **one cross-repo action**:

- delete `vec.ct` and `map.ct` from `ct-pkg/std` (including the `Vec` / `Map` / `MapEntry`
  definitions and their tests and documentation pages);
- remove the container chapters from the `std` package README and publish a new package version;
- keep the `std` entry in `ct-pkg/index` as in-use, update it only to that version and **do not
  mark it superseded** (`str` / `io` / `math` are still supplied by it).

**Keep**: `str` / `io` / `math` and their tests unchanged.
